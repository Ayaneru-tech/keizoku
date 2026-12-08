//
//  CalenderView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import FSCalendar


struct CalendarView: UIViewRepresentable {

    // 日付選択時のコールバック
    var onDateSelected: ((Date) -> Void)?

    // Todoまたは予定が登録されている日付（時刻は比較対象にしない）
    var itemDates: Set<Date>
    
    func makeUIView(context: Context) -> FSCalendar {
        let fsCalendar = FSCalendar()
        
        // 表示
        fsCalendar.scrollDirection = .horizontal
        fsCalendar.scope = .month
        fsCalendar.locale = Locale(identifier: "en")
        
        // ヘッダー
        fsCalendar.appearance.headerTitleFont = UIFont.systemFont(ofSize: 20)
        fsCalendar.appearance.headerDateFormat = "yyyy/MM"
        fsCalendar.appearance.headerTitleColor = UIColor.black
        fsCalendar.appearance.headerMinimumDissolvedAlpha = 0
        
        // 曜日表示
        fsCalendar.appearance.weekdayFont = UIFont.systemFont(ofSize: 20)
        fsCalendar.appearance.weekdayTextColor = .darkGray
        fsCalendar.appearance.titleWeekendColor = .red
        
        // カレンダー日付表示
        fsCalendar.appearance.titleFont = UIFont.systemFont(ofSize: 16, weight: .bold)
        fsCalendar.appearance.todayColor = .clear
        fsCalendar.appearance.titleTodayColor = .orange

        // Todoまたは予定がある日を示す印
        fsCalendar.appearance.eventDefaultColor = .systemBlue
        
        // 選択時の見た目
        fsCalendar.appearance.selectionColor = UIColor.button.withAlphaComponent(0.4)
        fsCalendar.appearance.borderSelectionColor = .button
        fsCalendar.appearance.borderRadius = 1
        fsCalendar.appearance.titleSelectionColor = .black
        
        // ✅ デリゲートを設定
        fsCalendar.delegate = context.coordinator
        fsCalendar.dataSource = context.coordinator
        
        // 今日を初期選択
        fsCalendar.select(Date())
        
        return fsCalendar
    }
    
    func updateUIView(_ uiView: FSCalendar, context: Context) {
        // コールバックを最新に更新
        context.coordinator.onDateSelected = onDateSelected
        context.coordinator.updateItemDates(itemDates)
        uiView.reloadData()
    }
    
    // ✅ Coordinator を作成（delegateの処理を書く場所）
    func makeCoordinator() -> Coordinator {
        return Coordinator(onDateSelected: onDateSelected, itemDates: itemDates)
    }
    
    class Coordinator: NSObject, FSCalendarDelegate, FSCalendarDelegateAppearance, FSCalendarDataSource {
        
        private var firstDayOfMonth: Date?
        private var lastDayOfMonth: Date?
        var onDateSelected: ((Date) -> Void)?
        private var itemDates: Set<Date>
        
        /// 日本の祝日リスト（年ごとに更新が必要）
        private var holidays: Set<String> = []
        
        init(onDateSelected: ((Date) -> Void)?, itemDates: Set<Date>) {
            self.onDateSelected = onDateSelected
            self.itemDates = Self.normalizedDates(itemDates)
            super.init()
            
            // 初期値は今月にしておく
            let calendarSys = Calendar.current
            let currentMonth = Date()
            let range = calendarSys.range(of: .day, in: .month, for: currentMonth)!
            let firstDay = calendarSys.date(from: calendarSys.dateComponents([.year, .month], from: currentMonth))!
            let lastDay = calendarSys.date(byAdding: .day, value: range.count - 1, to: firstDay)!
            self.firstDayOfMonth = firstDay
            self.lastDayOfMonth = lastDay
            
            // 祝日を設定
            setupHolidays()
        }

        func updateItemDates(_ dates: Set<Date>) {
            itemDates = Self.normalizedDates(dates)
        }

        private static func normalizedDates(_ dates: Set<Date>) -> Set<Date> {
            Set(dates.map { Calendar.current.startOfDay(for: $0) })
        }
        
        /// 日本の祝日を設定（2021-2029年）
        private func setupHolidays() {
            holidays = [
                // 2021年
                "2021-01-01", "2021-01-11", "2021-02-11", "2021-02-23", "2021-03-20",
                "2021-04-29", "2021-05-03", "2021-05-04", "2021-05-05", "2021-07-22",
                "2021-07-23", "2021-08-08", "2021-08-09", "2021-09-20", "2021-09-23",
                "2021-11-03", "2021-11-23",
                // 2022年
                "2022-01-01", "2022-01-10", "2022-02-11", "2022-02-23", "2022-03-21",
                "2022-04-29", "2022-05-03", "2022-05-04", "2022-05-05", "2022-07-18",
                "2022-08-11", "2022-09-19", "2022-09-23", "2022-10-10", "2022-11-03",
                "2022-11-23",
                // 2023年
                "2023-01-01", "2023-01-02", "2023-01-09", "2023-02-11", "2023-02-23",
                "2023-03-21", "2023-04-29", "2023-05-03", "2023-05-04", "2023-05-05",
                "2023-07-17", "2023-08-11", "2023-09-18", "2023-09-23", "2023-10-09",
                "2023-11-03", "2023-11-23",
                // 2024年
                "2024-01-01", "2024-01-08", "2024-02-11", "2024-02-12", "2024-02-23",
                "2024-03-20", "2024-04-29", "2024-05-03", "2024-05-04", "2024-05-05",
                "2024-05-06", "2024-07-15", "2024-08-11", "2024-08-12", "2024-09-16",
                "2024-09-22", "2024-09-23", "2024-10-14", "2024-11-03", "2024-11-04",
                "2024-11-23", // 振替休日含む
                // 2025年
                "2025-01-01", "2025-01-13", "2025-02-11", "2025-02-23", "2025-02-24",
                "2025-03-20", "2025-04-29", "2025-05-03", "2025-05-04", "2025-05-05",
                "2025-05-06", "2025-07-21", "2025-08-11", "2025-09-15", "2025-09-23",
                "2025-10-13", "2025-11-03", "2025-11-23", "2025-11-24",
                // 2026年
                "2026-01-01", "2026-01-12", "2026-02-11", "2026-02-23", "2026-03-20",
                "2026-04-29", "2026-05-03", "2026-05-04", "2026-05-05", "2026-05-06",
                "2026-07-20", "2026-08-11", "2026-09-21", "2026-09-22", "2026-09-23",
                "2026-10-12", "2026-11-03", "2026-11-23",
                // 2027年
                "2027-01-01", "2027-01-11", "2027-02-11", "2027-02-23", "2027-03-21",
                "2027-03-22", "2027-04-29", "2027-05-03", "2027-05-04", "2027-05-05",
                "2027-07-19", "2027-08-11", "2027-09-20", "2027-09-23", "2027-10-11",
                "2027-11-03", "2027-11-23",
                // 2028年
                "2028-01-01", "2028-01-10", "2028-02-11", "2028-02-23", "2028-03-20",
                "2028-04-29", "2028-05-03", "2028-05-04", "2028-05-05", "2028-07-17",
                "2028-08-11", "2028-09-18", "2028-09-22", "2028-10-09", "2028-11-03",
                "2028-11-23",
                // 2029年
                "2029-01-01", "2029-01-08", "2029-02-11", "2029-02-12", "2029-02-23",
                "2029-03-20", "2029-04-29", "2029-04-30", "2029-05-03", "2029-05-04",
                "2029-05-05", "2029-07-16", "2029-08-11", "2029-09-17", "2029-09-23",
                "2029-09-24", "2029-10-08", "2029-11-03", "2029-11-23"
            ]
        }
        
        /// 指定日が祝日かどうか
        private func isHoliday(_ date: Date) -> Bool {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            let dateString = formatter.string(from: date)
            return holidays.contains(dateString)
        }
        
        /// 今日かどうか
        private func isToday(_ date: Date) -> Bool {
            return Calendar.current.isDateInToday(date)
        }
        
        // ページが切り替わったら範囲を更新
        func calendarCurrentPageDidChange(_ calendar: FSCalendar) {
            let cal = Calendar.current
            let currentMonth = calendar.currentPage
            let range = cal.range(of: .day, in: .month, for: currentMonth)!
            let firstDay = cal.date(from: cal.dateComponents([.year, .month], from: currentMonth))!
            let lastDay = cal.date(byAdding: .day, value: range.count - 1, to: firstDay)!
            
            self.firstDayOfMonth = firstDay
            self.lastDayOfMonth = lastDay
            
            // ページ切り替え時に再描画
            calendar.reloadData()
        }
        
        // 各セルの文字色設定
        func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, titleDefaultColorFor date: Date) -> UIColor? {
            
            guard let firstDay = firstDayOfMonth, let lastDay = lastDayOfMonth else {
                return nil
            }
            
            // 範囲外の日付
            if date < firstDay || date > lastDay {
                return .lightGray
            }
            
            // 今日は常にオレンジ（土日・祝日より優先）
            if isToday(date) {
                return .orange
            }
            
            // 祝日は赤
            if isHoliday(date) {
                return .red
            }
            
            // 土曜・日曜
            let weekday = Calendar.current.component(.weekday, from: date)
            if weekday == 7 {
                return .blue
            } else if weekday == 1 {
                return .red
            }
            
            return nil
        }
        
        // 選択した日付の文字色
        func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, titleSelectionColorFor date: Date) -> UIColor? {
            // 選択時も通常と同じ色を適用
            return self.calendar(calendar, appearance: appearance, titleDefaultColorFor: date)
        }
        
        // 日付が選択された時
        func calendar(_ calendar: FSCalendar, didSelect date: Date, at monthPosition: FSCalendarMonthPosition) {
            onDateSelected?(date)
        }

        // Todoまたは予定がある日だけ、日付の下に青いイベント印を一つ表示する
        func calendar(_ calendar: FSCalendar, numberOfEventsFor date: Date) -> Int {
            itemDates.contains(Calendar.current.startOfDay(for: date)) ? 1 : 0
        }
    }
    
    class NotificationRequestManager: NSObject {
        
        
        func sendsendNotificationRequest(id:UUID,str:String,dateStr:String){
            let content = UNMutableNotificationContent()
            content.title = "Remind"
            content.body = str
            
            // "yyyy-MM-dd-H-m"形式で取得した文字列を配列に変換
            let array = dateStr.split(separator: "-")
            let dateComponent = DateComponents(year: Int(array[0]),
                                               month: Int(array[1]),
                                               day: Int(array[2]),
                                               hour: Int(array[3]),
                                               minute: Int(array[4]),
                                               second: 0)
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponent, repeats: false)
            let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)
            
        }
        
        func removeNotificationRequest(id:UUID){
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
            //　通知を確認用
            //        UNUserNotificationCenter.current().getPendingNotificationRequests { array in
            //            print(array)
            //        }
        }
    }
    
}



// CalendarViewをラップして再描画を防ぐ
struct CalendarWrapper: View, Equatable {
    var onDateSelected: ((Date) -> Void)?
    var itemDates: Set<Date>

    static func == (lhs: CalendarWrapper, rhs: CalendarWrapper) -> Bool {
        lhs.itemDates == rhs.itemDates
    }

    var body: some View {
        CalendarView(onDateSelected: onDateSelected, itemDates: itemDates)
    }
}

#Preview {
    CalendarWrapper(onDateSelected: nil, itemDates: [])
        .frame(height: 400)
}
