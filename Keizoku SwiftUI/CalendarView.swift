//
//  CalenderView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import FSCalendar

struct CalendarView: UIViewRepresentable {
    
    func makeUIView(context: Context) -> UIView {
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
        fsCalendar.appearance.titleTodayColor = .button
        
        fsCalendar.appearance.selectionColor = .button
        fsCalendar.appearance.borderSelectionColor = .button
        fsCalendar.appearance.titleSelectionColor = .black
        fsCalendar.appearance.borderRadius = 10
        
        // ✅ デリゲートを設定して、土曜日の色をカスタマイズできるようにする
        fsCalendar.delegate = context.coordinator
        return fsCalendar
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // 状態更新が必要なときにここを使います（今回は空でOK）
    }
    
    // ✅ Coordinator を作成（delegateの処理を書く場所）
    func makeCoordinator() -> Coordinator {
        return Coordinator()
    }
    
    class Coordinator: NSObject, FSCalendarDelegate, FSCalendarDelegateAppearance {
        
        private var firstDayOfMonth: Date?
        private var lastDayOfMonth: Date?
        
        override init() {
                super.init()
                
                // 初期値は今月にしておく
                let calendarSys = Calendar.current
                let currentMonth = Date()
                let range = calendarSys.range(of: .day, in: .month, for: currentMonth)!
                let firstDay = calendarSys.date(from: calendarSys.dateComponents([.year, .month], from: currentMonth))!
                let lastDay = calendarSys.date(byAdding: .day, value: range.count - 1, to: firstDay)!
                self.firstDayOfMonth = firstDay
                self.lastDayOfMonth = lastDay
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
        
        // 各セルの色設定
        func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, titleDefaultColorFor date: Date) -> UIColor? {
            
            guard let firstDay = firstDayOfMonth, let lastDay = lastDayOfMonth else {
                return nil
            }
            
            // 範囲外の日付
            if date < firstDay || date > lastDay {
                return .lightGray
            }
            
            // 範囲内の土曜・日曜
            let weekday = Calendar.current.component(.weekday, from: date)
            if weekday == 7 {
                return .blue
            } else if weekday == 1 {
                return .red
            }
            
            return nil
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


#Preview {
    
    CalendarView()
        .frame(height: 400)
    
    //カスタマイズ
}
