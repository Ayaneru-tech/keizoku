//
//  TodoListView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/10.
//

import SwiftUI
import UserNotifications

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
    @State private var todos: [TodoItem] = []
    @State private var newTitle: String = ""
    @State private var newDate: Date = Date()
    @State private var newNotificationEnabled: Bool = true // 通知デフォルトON
    @State private var newNotificationDate: Date = Date() // 通知日時
    
    let saveKey = "TodoList"
    
    var body: some View {
        NavigationView {
            VStack {
                // 入力欄
                VStack(spacing: 10) {
                    TextField("Todoを入力", text: $newTitle)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                    
                    // ToDo日時
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.button)
                        Text("予定日時")
                        Spacer()
                        DatePicker("", selection: $newDate)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                    }
                    .padding(.horizontal)
                    
                    // 通知ON/OFFトグル
                    Toggle(isOn: $newNotificationEnabled) {
                        HStack {
                            Image(systemName: newNotificationEnabled ? "bell.fill" : "bell.slash")
                                .foregroundColor(newNotificationEnabled ? .button : .gray)
                            Text("通知  ON/OFF")
                        }
                    }
                    .padding(.horizontal)
                    .onChange(of: newNotificationEnabled) { enabled in
                        if enabled {
                            // 通知ONにしたらデフォルトで予定日時と同じにする
                            newNotificationDate = newDate
                        }
                    }
                    
                    // 通知日時（通知ONの場合のみ表示）
                    if newNotificationEnabled {
                        HStack {
                            Image(systemName: "clock")
                                .foregroundColor(.button)
                            Text("通知日時")
                            Spacer()
                            DatePicker("", selection: $newNotificationDate)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                        }
                        .padding(.horizontal)
                    }
                    
                    Button(action: addTodo) {
                        Label("追加", systemImage: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.button)
                    }
                }
                .padding(.vertical)
                
                Divider()
                
                // Todoリスト
                List {
                    ForEach($todos) { $todo in
                        HStack {
                            Toggle(isOn: $todo.isCompleted) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(todo.title)
                                            .strikethrough(todo.isCompleted, color: .gray)
                                            .foregroundColor(todo.isCompleted ? .gray : .primary)
                                        
                                        if todo.notificationEnabled && !todo.isCompleted {
                                            Image(systemName: "bell.fill")
                                                .font(.caption)
                                                .foregroundColor(.button)
                                        }
                                    }
                                    Text(formatDate(todo.date))
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                    
                                    // 通知日時を表示（通知ONで予定日時と異なる場合）
                                    if todo.notificationEnabled,
                                       let notifyDate = todo.notificationDate,
                                       !Calendar.current.isDate(notifyDate, equalTo: todo.date, toGranularity: .minute) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "clock")
                                                .font(.caption2)
                                            Text("通知: \(formatDate(notifyDate))")
                                                .font(.caption)
                                        }
                                        .foregroundColor(.button)
                                    }
                                }
                            }
                            .toggleStyle(CheckboxToggleStyle())
                            .onChange(of: todo.isCompleted) { isCompleted in
                                // 完了したら通知をキャンセル
                                if isCompleted && todo.notificationEnabled {
                                    NotificationManager.shared.cancelNotification(for: todo.id)
                                }
                            }
                        }
                    }
                    .onDelete(perform: deleteTodo)
                }
            }
            .navigationTitle("Todoリスト")
            .toolbar {
                EditButton()
            }
            .onAppear {
                // 通知許可をリクエスト
                NotificationManager.shared.requestPermission()
                loadTodos()
            }
            .onChange(of: todos) { _ in
                saveTodos()
            }
        }
    }
    
    // Todo追加
    func addTodo() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        let newItem = TodoItem(
            title: trimmed,
            date: newDate,
            isCompleted: false,
            notificationEnabled: newNotificationEnabled,
            notificationDate: newNotificationEnabled ? newNotificationDate : nil
        )
        todos.append(newItem)
        saveTodos()
        
        // 通知をスケジュール
        if newNotificationEnabled {
            NotificationManager.shared.scheduleNotification(for: newItem)
        }
        
        // リセット
        newTitle = ""
        newDate = Date()
        newNotificationDate = Date()
    }
    
    // Todo削除
    func deleteTodo(at offsets: IndexSet) {
        // 削除するTodoの通知をキャンセル
        for index in offsets {
            let todo = todos[index]
            if todo.notificationEnabled {
                NotificationManager.shared.cancelNotification(for: todo.id)
            }
        }
        todos.remove(atOffsets: offsets)
        saveTodos()
    }
    
    // 保存
    func saveTodos() {
        if let encoded = try? JSONEncoder().encode(todos) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    // 読み込み
    func loadTodos() {
        if let savedData = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([TodoItem].self, from: savedData) {
            todos = decoded
        }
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
