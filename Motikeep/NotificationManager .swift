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
        let notificationDates = item.notificationDates.isEmpty
            ? [item.notificationDate ?? item.date]
            : item.notificationDates

        for (index, notificationDate) in notificationDates.enumerated() where notificationDate > Date() {
            let content = UNMutableNotificationContent()
            content.title = "リマインダー"
            content.body = item.title
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: notificationDate
            )

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )

            let request = UNNotificationRequest(
                identifier: notificationIdentifier(for: item, index: index),
                content: content,
                trigger: trigger
            )

            UNUserNotificationCenter.current().add(request)
        }
    }

    func cancelNotification(for item: Item) {
        let count = max(item.notificationDates.count, 1)
        let identifiers = [item.id.uuidString] + (0..<count).map {
            notificationIdentifier(for: item, index: $0)
        }

        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(
                withIdentifiers: identifiers
            )
    }

    private func notificationIdentifier(for item: Item, index: Int) -> String {
        "\(item.id.uuidString)-\(index)"
    }
}

enum NotificationTimingUnit: String, CaseIterable, Identifiable {
    case minutes
    case hours
    case days
    case weeks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .minutes: "分前"
        case .hours: "時間前"
        case .days: "日前"
        case .weeks: "週間前"
        }
    }
}

struct NotificationTimingOption: Identifiable {
    let id = UUID()
    var value = 0
    var unit: NotificationTimingUnit = .minutes

    func notificationDate(before scheduledDate: Date) -> Date {
        var components = DateComponents()
        switch unit {
        case .minutes: components.minute = -value
        case .hours: components.hour = -value
        case .days: components.day = -value
        case .weeks: components.weekOfYear = -value
        }
        return Calendar.current.date(byAdding: components, to: scheduledDate) ?? scheduledDate
    }
}

struct NotificationTimingPicker: View {
    @Binding var timings: [NotificationTimingOption]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("通知のタイミング")
            } icon: {
                Image(systemName: "clock")
                    .foregroundColor(.button)
            }

            ForEach($timings) { $timing in
                HStack {
                    Picker("数値", selection: $timing.value) {
                        ForEach(0...60, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    .labelsHidden()
                    .tint(.primary)

                    Picker("単位", selection: $timing.unit) {
                        ForEach(NotificationTimingUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    .labelsHidden()
                    .tint(.primary)

                    Spacer()

                    if timings.count > 1 {
                        Button {
                            remove(timing)
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("この通知を削除")
                    }
                }
                .pickerStyle(.menu)
            }

            Button {
                timings.append(NotificationTimingOption())
            } label: {
                Label("通知を追加", systemImage: "plus")
            }
            .font(.subheadline)
        }
    }

    private func remove(_ timing: NotificationTimingOption) {
        timings.removeAll { $0.id == timing.id }
    }
}
