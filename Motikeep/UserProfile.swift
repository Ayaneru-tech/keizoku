//
//  UserProfile.swift
//  Motikeep
//
//  Created by Ayane  Tanigawa on 2026/02/14.
//

import Foundation
import SwiftData

@Model
final class UserProfile {
    var profileImageData: Data?
    var updatedAt: Date

    init(profileImageData: Data? = nil, updatedAt: Date = Date()) {
        self.profileImageData = profileImageData
        self.updatedAt = updatedAt
    }
}
