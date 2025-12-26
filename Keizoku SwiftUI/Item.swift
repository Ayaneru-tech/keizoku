import Foundation
import SwiftData

// ✅ 種別（Todo / Plan）
enum ItemTag: String, Codable {
    case todo
    case plan
}

// ✅ SwiftData + Codable 両対応
@Model
final class Item: Codable, Identifiable {

    var id: UUID
    var title: String
    var date: Date
    var isCompleted: Bool
    var notificationEnabled: Bool
    var notificationDate: Date?
    var tag: ItemTag

    // ✅ Designated initializer
    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        isCompleted: Bool = false,
        notificationEnabled: Bool = false,
        notificationDate: Date? = nil,
        tag: ItemTag = .todo
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.isCompleted = isCompleted
        self.notificationEnabled = notificationEnabled
        self.notificationDate = notificationDate
        self.tag = tag
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case date
        case isCompleted
        case notificationEnabled
        case notificationDate
        case tag
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        notificationEnabled = try container.decode(Bool.self, forKey: .notificationEnabled)
        notificationDate = try container.decodeIfPresent(Date.self, forKey: .notificationDate)
        tag = try container.decode(ItemTag.self, forKey: .tag)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(date, forKey: .date)
        try container.encode(isCompleted, forKey: .isCompleted)
        try container.encode(notificationEnabled, forKey: .notificationEnabled)
        try container.encode(notificationDate, forKey: .notificationDate)
        try container.encode(tag, forKey: .tag)
    }
}
