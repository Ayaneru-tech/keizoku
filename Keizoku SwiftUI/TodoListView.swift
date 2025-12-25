//
//  TodoListView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/10.
//

import SwiftUI
import SwiftData
import UserNotifications

@Model
class Todo{
    var id: UUID
    var title: String
    var date: Date
    var isCompleted: Bool
    var notificationEnabled: Bool
    var notificationDate: Date?
    
    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        isCompleted: Bool = false,
        notificationEnabled: Bool = false,
        notificationDate: Date? = nil
    ){
        self.id = id
        self.title = title
        self.date = date
        self.isCompleted = isCompleted
        self.notificationEnabled = notificationEnabled
        self.notificationDate = notificationDate
    }
}
struct TodoItem: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var date: Date
    var isCompleted: Bool
    var notificationEnabled: Bool // 通知ON/OFF
    var notificationDate: Date? // 通知日時（nilならdateと同じ）
    
    init(id: UUID = UUID(), title: String, date: Date, isCompleted: Bool = false, notificationEnabled: Bool = false, notificationDate: Date? = nil) {
        self.id = id
        self.title = title
        self.date = date
        self.isCompleted = isCompleted
        self.notificationEnabled = notificationEnabled
        self.notificationDate = notificationDate
    }
}

// 通知マネージャー
class NotificationManager {
    static let shared = NotificationManager()
    
    // 通知の許可をリクエスト
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("通知の許可が得られました")
            } else if let error = error {
                print("通知の許可エラー: \(error.localizedDescription)")
            }
        }
    }
    
    // 通知をスケジュール
    func scheduleNotification(for todo: TodoItem) {
        // 通知日時を取得（設定されていなければToDoの日時を使用）
        let notifyDate = todo.notificationDate ?? todo.date
        
        // 過去の日時なら通知しない
        guard notifyDate > Date() else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "ToDoリマインダー"
        content.body = todo.title
        content.sound = .default
        
        // 日時をトリガーに設定
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: notifyDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(identifier: todo.id.uuidString, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("通知スケジュールエラー: \(error.localizedDescription)")
            } else {
                print("通知をスケジュールしました: \(todo.title) - \(notifyDate)")
            }
        }
    }
    
    // 通知をキャンセル
    func cancelNotification(for todoId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [todoId.uuidString])
        print("通知をキャンセルしました: \(todoId)")
    }
}

struct TodoListView: View {
    @State private var newTitle: String = ""
    @State private var newDate: Date = Date()
    @State private var newNotificationEnabled: Bool = true // 通知デフォルトON
    @State private var newNotificationDate: Date = Date() // 通知日時
    @Environment(\.modelContext) private var modelContext
    @Query(sort:\Todo.date)private var todos:[Todo]
    
    let saveKey = "TodoList"
    
    var body: some View {
         NavigationView {
             VStack {
                 // 入力エリア
                 VStack(spacing: 10) {
                     TextField("Todoを入力", text: $newTitle)
                         .textFieldStyle(RoundedBorderTextFieldStyle())
                         .padding(.horizontal)

                     DatePicker("予定日時", selection: $newDate)
                         .padding(.horizontal)

                     Toggle("通知", isOn: $newNotificationEnabled)
                         .padding(.horizontal)

                     if newNotificationEnabled {
                         DatePicker("通知日時", selection: $newNotificationDate)
                             .padding(.horizontal)
                     }

                     Button("追加") {
                         addTodo()
                     }
                     .foregroundColor(.button)
                 }
                 .padding(.vertical)

                 Divider()

                 // Todo一覧
                 List {
                     ForEach(todos) { todo in
                         HStack {
                             Toggle("", isOn: Binding(
                                 get: { todo.isCompleted },
                                 set: { todo.isCompleted = $0 }
                             ))
                             .labelsHidden()

                             VStack(alignment: .leading) {
                                 Text(todo.title)
                                     .strikethrough(todo.isCompleted)

                                 Text(formatDate(todo.date))
                                     .font(.caption)
                                     .foregroundColor(.gray)
                             }
                         }
                     }
                     .onDelete(perform: deleteTodo)
                 }
             }
             .navigationTitle("Todoリスト")
             .onAppear {
                 requestNotificationPermission()
             }
         }
     }
    
    
    // Todo追加
    func addTodo() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        let todo = Todo(
            title: trimmed,
            date: newDate,
            notificationEnabled: newNotificationEnabled,
            notificationDate: newNotificationEnabled ? newNotificationDate : nil
        )
        
        modelContext.insert(todo)
        try? modelContext.save()
        
        newTitle = ""
        newDate = Date()
        newNotificationDate = Date()
    }
    
    // Todo削除
    func deleteTodo(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(todos[index])
        }
        try? modelContext.save()
    }
    
    func requestNotificationPermission(){
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert,.sound, .badge]) {_, _ in}
        
    }
    
    // 日付フォーマット
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter.string(from: date)
    }
}

// ✅ チェックボックス風トグル
struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: {
            configuration.isOn.toggle()
        }) {
            HStack {
                Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(configuration.isOn ? .button: .secondary)
                configuration.label
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}



#Preview {
    TodoListView()
}
