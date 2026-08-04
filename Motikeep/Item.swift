import Foundation
import SwiftData
import SwiftUI

// ✅ 種別（Todo / Plan）
enum ItemTag: String, Codable {
    case todo
    case plan
}

enum ItemCategory: String, Codable, CaseIterable, Identifiable {
    case uncategorized
    case work
    case study
    case privateLife
    case health
    case shopping
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .uncategorized: "未分類"
        case .work: "仕事"
        case .study: "勉強"
        case .privateLife: "プライベート"
        case .health: "健康"
        case .shopping: "買い物"
        case .other: "その他"
        }
    }

    var color: Color {
        switch self {
        case .uncategorized: .gray
        case .work: .indigo
        case .study: .blue
        case .privateLife: .purple
        case .health: .green
        case .shopping: .pink
        case .other: .teal
        }
    }
}

// ✅ SwiftData + Codable 両対応
@Model
final class Item: Codable, Identifiable {

    var id: UUID
    var title: String
    var date: Date
    var isCompleted: Bool
    var completedAt: Date?
    var notificationEnabled: Bool
    var notificationDate: Date?
    var notificationDates: [Date]
    var isAllDay: Bool = false
    var tag: ItemTag
    var category: ItemCategory

    // ✅ Designated initializer
    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        notificationEnabled: Bool = false,
        notificationDate: Date? = nil,
        notificationDates: [Date] = [],
        isAllDay: Bool = false,
        tag: ItemTag = .todo,
        category: ItemCategory = .uncategorized
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.notificationEnabled = notificationEnabled
        self.notificationDate = notificationDate
        self.notificationDates = notificationDates
        self.isAllDay = isAllDay
        self.tag = tag
        self.category = category
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case date
        case isCompleted
        case completedAt
        case notificationEnabled
        case notificationDate
        case notificationDates
        case isAllDay
        case tag
        case category
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
        notificationEnabled = try container.decode(Bool.self, forKey: .notificationEnabled)
        notificationDate = try container.decodeIfPresent(Date.self, forKey: .notificationDate)
        notificationDates = try container.decodeIfPresent([Date].self, forKey: .notificationDates) ?? []
        isAllDay = try container.decodeIfPresent(Bool.self, forKey: .isAllDay) ?? false
        tag = try container.decode(ItemTag.self, forKey: .tag)
        category = try container.decodeIfPresent(ItemCategory.self, forKey: .category) ?? .uncategorized
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(date, forKey: .date)
        try container.encode(isCompleted, forKey: .isCompleted)
        try container.encode(completedAt, forKey: .completedAt)
        try container.encode(notificationEnabled, forKey: .notificationEnabled)
        try container.encode(notificationDate, forKey: .notificationDate)
        try container.encode(notificationDates, forKey: .notificationDates)
        try container.encode(isAllDay, forKey: .isAllDay)
        try container.encode(tag, forKey: .tag)
        try container.encode(category, forKey: .category)
    }
}
