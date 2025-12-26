//
//  NotificationManager .swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/12/26.
//

import SwiftUI
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    // 通知許可
    func requestPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    // 通知スケジュール（Item用）
    func scheduleNotification(for item: Item) {
        guard item.notificationEnabled else { return }
        let notifyDate = item.notificationDate ?? item.date
        guard notifyDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "リマインダー"
        content.body = item.title
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: notifyDate
        )

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: item.id.uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func cancelNotification(for item: Item) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(
                withIdentifiers: [item.id.uuidString]
            )
    }
}
