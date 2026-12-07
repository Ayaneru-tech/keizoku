import SwiftUI
import WidgetKit

private enum WidgetConstants {
    static let appGroupIdentifier = "group.app.tanigawa.ayaneru.Motikeep"
    static let snapshotKey = "MotikeepWidgetSnapshot"
    static let wordboxSnapshotKey = "MotikeepWordboxSnapshot"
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

private struct WidgetMemoSnapshot: Codable, Identifiable {
    let id: UUID
    let title: String
    let content: String
    let date: Date
}

private struct MotikeepWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let wordboxMemo: WidgetMemoSnapshot?
}

private struct MotikeepWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> MotikeepWidgetEntry {
        MotikeepWidgetEntry(
            date: .now,
            snapshot: WidgetSnapshot(
                goal: "毎日少しずつ続ける",
                items: [
                    WidgetItemSnapshot(
                        id: UUID(),
                        title: "歯医者の予定",
                        date: .now,
                        isAllDay: false,
                        tag: "plan",
                        category: "privateLife"
                    ),
                    WidgetItemSnapshot(
                        id: UUID(),
                        title: "今日のTodoを確認",
                        date: .now,
                        isAllDay: false,
                        tag: "todo",
                        category: "uncategorized"
                    )
                ]
            ),
            wordboxMemo: WidgetMemoSnapshot(
                id: UUID(),
                title: "今日の言葉",
                content: "毎日少しずつ続ける",
                date: .now
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (MotikeepWidgetEntry) -> Void) {
        completion(MotikeepWidgetEntry(
            date: .now,
            snapshot: loadSnapshot(),
            wordboxMemo: loadWordboxMemos().randomElement()
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MotikeepWidgetEntry>) -> Void) {
        let now = Date.now
        let snapshot = loadSnapshot()
        let memos = loadWordboxMemos()
        let calendar = Calendar.autoupdatingCurrent
        let currentHour = calendar.dateInterval(of: .hour, for: now)?.start ?? now
        var previousMemoID: UUID?

        let entries: [MotikeepWidgetEntry] = (0...24).compactMap { offset in
            let date: Date
            if offset == 0 {
                date = now
            } else {
                date = calendar.date(byAdding: .hour, value: offset, to: currentHour) ?? now
            }

            let candidates = memos.filter { $0.id != previousMemoID }
            let memo = (candidates.isEmpty ? memos : candidates).randomElement()
            previousMemoID = memo?.id

            return MotikeepWidgetEntry(date: date, snapshot: snapshot, wordboxMemo: memo)
        }

        let nextRefresh = calendar.date(byAdding: .hour, value: 25, to: currentHour) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> WidgetSnapshot {
        guard let defaults = UserDefaults(suiteName: WidgetConstants.appGroupIdentifier),
              let data = defaults.data(forKey: WidgetConstants.snapshotKey),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return .empty
        }
        return snapshot
    }

    private func loadWordboxMemos() -> [WidgetMemoSnapshot] {
        guard let defaults = UserDefaults(suiteName: WidgetConstants.appGroupIdentifier),
              let data = defaults.data(forKey: WidgetConstants.wordboxSnapshotKey),
              let memos = try? JSONDecoder().decode([WidgetMemoSnapshot].self, from: data) else {
            return []
        }
        return memos
    }
}

private struct MotikeepWidgetEntryView: View {
    let entry: MotikeepWidgetEntry

    private var todaysItems: [WidgetItemSnapshot] {
        entry.snapshot.items.filter { item in
            Calendar.autoupdatingCurrent.isDate(item.date, inSameDayAs: entry.date)
        }
    }

    private var schedules: [WidgetItemSnapshot] {
        todaysItems.filter { $0.tag == "plan" }
    }

    private var todos: [WidgetItemSnapshot] {
        todaysItems.filter { $0.tag == "todo" }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            goalView
            Divider()
            HStack(alignment: .top, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    itemSection(
                        title: "予定",
                        systemImage: "calendar",
                        items: schedules,
                        tint: .purple,
                        showsTime: true,
                        limit: 2
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)

                    itemSection(
                        title: "Todo",
                        systemImage: "checkmark.circle",
                        items: todos,
                        tint: .green,
                        showsTime: false,
                        limit: 2
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                wordboxView
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .containerBackground(for: .widget) {
            Color(red: 1.0, green: 0.97, blue: 0.91)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "book.closed.fill")
                .foregroundStyle(Color.orange)
            Text("Motikeep")
                .font(.headline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
    }

    private var wordboxView: some View {
        Group {
            if let memo = entry.wordboxMemo {
                VStack(alignment: .leading, spacing: 2) {
                    Label("言葉", systemImage: "book.closed.fill")
                        .font(.caption2.bold())
                        .foregroundStyle(.orange)

                    if !memo.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(memo.title)
                            .font(.caption.bold())
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !memo.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(memo.content)
                            .font(.caption)
                            .lineLimit(5)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                Label("Wordboxに言葉を追加", systemImage: "book.closed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var goalView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("目標", systemImage: "target")
                .font(.caption.bold())
                .foregroundStyle(.orange)
            Text(entry.snapshot.goal.isEmpty ? "目標を設定してください" : entry.snapshot.goal)
                .font(.subheadline.bold())
                .lineLimit(2)
        }
    }

    @ViewBuilder
    private func itemSection(
        title: String,
        systemImage: String,
        items: [WidgetItemSnapshot],
        tint: Color,
        showsTime: Bool,
        limit: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: systemImage)
                .font(.caption.bold())
                .foregroundStyle(tint)

            if items.isEmpty {
                Text("なし")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(items.prefix(limit))) { item in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(tint)
                            .frame(width: 6, height: 6)
                        Text(item.title)
                            .font(.caption)
                            .lineLimit(2)
                        Spacer(minLength: 2)
                        if showsTime {
                            Text(item.isAllDay ? "終日" : item.date.formatted(date: .omitted, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if items.count > limit {
                    Text("ほか\(items.count - limit)件")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

}

struct MotikeepTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: WidgetConstants.kind,
            provider: MotikeepWidgetProvider()
        ) { entry in
            MotikeepWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Motikeep")
        .description("目標・予定・Todo・Wordboxの言葉を確認できます。")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct MotikeepWidgetBundle: WidgetBundle {
    var body: some Widget {
        MotikeepTodayWidget()
    }
}
