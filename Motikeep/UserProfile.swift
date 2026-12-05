//
//  UserProfile.swift
//  Motikeep
//
//  Created by Ayane  Tanigawa on 2026/02/14.
//

import Foundation
import SwiftData

enum AnonymousProfileIcon {
    static let noIcon = ""
    static let defaultEmoji = noIcon
    static let storageKey = "selectedAnonymousProfileIcon"
    static let choices = [noIcon, "🙂", "😊", "🐶", "🐱", "🐰", "🐼", "🐧", "❤️", "🥰", "🫧", "🐨", "🌷", "🍀", "🌙", "⭐️"]

    static func sanitized(_ emoji: String?) -> String {
        guard let emoji, choices.contains(emoji) else {
            return defaultEmoji
        }
        return emoji
    }
}

@Model
final class UserProfile {
    var profileImageData: Data?
    var updatedAt: Date

    init(profileImageData: Data? = nil, updatedAt: Date = Date()) {
        self.profileImageData = profileImageData
        self.updatedAt = updatedAt
    }
}
