import Foundation
import WidgetKit

struct WidgetItemSnapshot: Codable {
    let id: UUID
    let title: String
    let date: Date
    let isAllDay: Bool
    let tag: String
    let category: String
}

struct WidgetSnapshot: Codable {
    var goal: String
    var items: [WidgetItemSnapshot]

    static let empty = WidgetSnapshot(goal: "", items: [])
}

struct WidgetMemoSnapshot: Codable {
    let id: UUID
    let title: String
    let content: String
    let date: Date
}

enum WidgetDataSync {
    static let appGroupIdentifier = "group.app.tanigawa.ayaneru.Motikeep"
    static let snapshotKey = "MotikeepWidgetSnapshot"
    static let wordboxSnapshotKey = "MotikeepWordboxSnapshot"
    static let widgetKind = "MotikeepTodayWidget"

    static func save(items: [Item]) {
        updateSnapshot { snapshot in
            snapshot.items = items
                .filter { !$0.isCompleted }
                .sorted { $0.date < $1.date }
                .map {
                    WidgetItemSnapshot(
                        id: $0.id,
                        title: $0.title,
                        date: $0.date,
                        isAllDay: $0.isAllDay,
                        tag: $0.tag.rawValue,
                        category: $0.category.rawValue
                    )
                }
        }
    }

    static func save(goal: String) {
        updateSnapshot { snapshot in
            snapshot.goal = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    static func save(memos: [Memo]) {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier) else { return }

        let snapshots = memos
            .filter {
                !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            .map {
                WidgetMemoSnapshot(
                    id: UUID(),
                    title: $0.title,
                    content: $0.content,
                    date: $0.date
                )
            }

        guard let data = try? JSONEncoder().encode(snapshots) else { return }
        defaults.set(data, forKey: wordboxSnapshotKey)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }

    private static func updateSnapshot(_ update: (inout WidgetSnapshot) -> Void) {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier) else { return }

        var snapshot = load(from: defaults)
        update(&snapshot)

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }

    private static func load(from defaults: UserDefaults) -> WidgetSnapshot {
        guard let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return .empty
        }
        return snapshot
    }
}
