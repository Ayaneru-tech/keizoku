import AppIntents
import SwiftUI
import WidgetKit

private enum WidgetConstants {
    static let appGroupIdentifier = "group.app.tanigawa.ayaneru.Motikeep"
    static let snapshotKey = "MotikeepWidgetSnapshot"
    static let kind = "MotikeepTodayWidget"
}

private struct WidgetItemSnapshot: Codable, Identifiable {
    let id: UUID
    let title: String
    let date: Date
    let isAllDay: Bool
    let tag: String
    let category: String
}

private struct WidgetSnapshot: Codable {
    let goal: String
    let items: [WidgetItemSnapshot]

    static let empty = WidgetSnapshot(goal: "", items: [])
}

enum WidgetDisplayMode: String, AppEnum {
    case overview
    case goal
    case todo
    case schedule

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "表示内容")
    static let caseDisplayRepresentations: [WidgetDisplayMode: DisplayRepresentation] = [
        .overview: "目標と今日のTodo",
        .goal: "目標のみ",
        .todo: "今日のTodoのみ",
        .schedule: "今日の予定・Todo"
    ]
}

struct MotikeepWidgetConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Motikeepの表示設定"
    static let description = IntentDescription("ウィジェットに表示する内容を選びます。")

    @Parameter(title: "表示内容", default: .overview)
    var displayMode: WidgetDisplayMode
}

private struct MotikeepWidgetEntry: TimelineEntry {
    let date: Date
    let configuration: MotikeepWidgetConfigurationIntent
    let snapshot: WidgetSnapshot
}

private struct MotikeepWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> MotikeepWidgetEntry {
        MotikeepWidgetEntry(
            date: .now,
            configuration: MotikeepWidgetConfigurationIntent(),
            snapshot: WidgetSnapshot(
                goal: "毎日少しずつ続ける",
                items: [
                    WidgetItemSnapshot(
                        id: UUID(),
                        title: "今日のTodoを確認",
                        date: .now,
                        isAllDay: false,
                        tag: "todo",
                        category: "uncategorized"
                    )
                ]
            )
        )
    }

    func snapshot(
        for configuration: MotikeepWidgetConfigurationIntent,
        in context: Context
    ) async -> MotikeepWidgetEntry {
        MotikeepWidgetEntry(date: .now, configuration: configuration, snapshot: loadSnapshot())
    }

    func timeline(
        for configuration: MotikeepWidgetConfigurationIntent,
        in context: Context
    ) async -> Timeline<MotikeepWidgetEntry> {
        let now = Date.now
        let entry = MotikeepWidgetEntry(date: now, configuration: configuration, snapshot: loadSnapshot())
        let nextMidnight = Calendar.autoupdatingCurrent.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(3_600)
        return Timeline(entries: [entry], policy: .after(nextMidnight))
    }

    private func loadSnapshot() -> WidgetSnapshot {
        guard let defaults = UserDefaults(suiteName: WidgetConstants.appGroupIdentifier),
              let data = defaults.data(forKey: WidgetConstants.snapshotKey),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return .empty
        }
        return snapshot
    }
}

private struct MotikeepWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: MotikeepWidgetEntry

    private var mode: WidgetDisplayMode {
        entry.configuration.displayMode
    }

    private var todaysItems: [WidgetItemSnapshot] {
        entry.snapshot.items.filter { item in
            Calendar.autoupdatingCurrent.isDate(item.date, inSameDayAs: entry.date)
        }
    }

    private var visibleItems: [WidgetItemSnapshot] {
        switch mode {
        case .todo, .overview:
            todaysItems.filter { $0.tag == "todo" }
        case .schedule:
            todaysItems
        case .goal:
            []
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header

            switch mode {
            case .goal:
                goalView
            case .overview:
                goalView
                Divider()
                itemList(limit: family == .systemSmall ? 1 : 2)
            case .todo, .schedule:
                itemList(limit: family == .systemSmall ? 2 : 4)
            }
        }
        .containerBackground(for: .widget) {
            Color(red: 1.0, green: 0.97, blue: 0.91)
        }
    }

    private var header: some View {
        HStack(spacing: family == .systemSmall ? 4 : 6) {
            Image(systemName: mode == .goal ? "target" : "checkmark.circle.fill")
                .foregroundStyle(Color.orange)
            Text(headerTitle)
                .font(family == .systemSmall ? .subheadline.bold() : .headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if mode != .goal {
                Text("\(visibleItems.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.orange, in: Capsule())
            }
        }
    }

    private var headerTitle: String {
        switch mode {
        case .goal: "目標"
        case .overview: "Motikeep"
        case .todo: "今日のTodo"
        case .schedule: "今日の予定"
        }
    }

    private var goalView: some View {
        Group {
            if entry.snapshot.goal.isEmpty {
                Label("アプリで目標を入力", systemImage: "square.and.pencil")
                    .foregroundStyle(.secondary)
            } else {
                Text(entry.snapshot.goal)
                    .font(mode == .goal ? .title3.bold() : .subheadline.bold())
                    .lineLimit(mode == .goal ? 4 : 2)
            }
        }
    }

    @ViewBuilder
    private func itemList(limit: Int) -> some View {
        if visibleItems.isEmpty {
            Spacer(minLength: 0)
            Label("今日の項目はありません", systemImage: "checkmark")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        } else {
            ForEach(Array(visibleItems.prefix(limit))) { item in
                if family == .systemSmall {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(categoryColor(item.category))
                                .frame(width: 7, height: 7)
                            Text(item.title)
                                .font(.subheadline)
                                .lineLimit(1)
                        }
                        Text(item.isAllDay ? "終日" : item.date.formatted(date: .omitted, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 13)
                    }
                } else {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(categoryColor(item.category))
                            .frame(width: 7, height: 7)
                        Text(item.title)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(item.isAllDay ? "終日" : item.date.formatted(date: .omitted, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func categoryColor(_ category: String) -> Color {
        switch category {
        case "work": .indigo
        case "study": .blue
        case "privateLife": .purple
        case "health": .green
        case "shopping": .pink
        case "other": .teal
        default: .gray
        }
    }
}

struct MotikeepTodayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: WidgetConstants.kind,
            intent: MotikeepWidgetConfigurationIntent.self,
            provider: MotikeepWidgetProvider()
        ) { entry in
            MotikeepWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Motikeep")
        .description("目標や今日のTodoを確認できます。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct MotikeepWidgetBundle: WidgetBundle {
    var body: some Widget {
        MotikeepTodayWidget()
    }
}
