//
//  TodoListView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/10.
//

import SwiftUI
import UserNotifications//コレ

struct TodoItem: Identifiable, Codable, Equatable {
    let id = UUID()
    var title: String
    var date: Date
    var isCompleted: Bool // ✅ 完了フラグを追加
}



struct TodoListView: View {
    @State private var todos: [TodoItem] = []
    @State private var newTitle: String = ""
    @State private var newDate: Date = Date()
    
    let saveKey = "TodoList"
    
    var body: some View {
        NavigationView {
            VStack {
                // 入力欄
                VStack(spacing: 10) {
                    TextField("Todoを入力", text: $newTitle)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                    
                    DatePicker("日付と時間を選択", selection: $newDate)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .padding(.horizontal)
                    
                    Button(action: addTodo) {
                        UNUserNotificationCenter.current().requestAuthorization(options: [.alert,.sound,.badge]){
                            (granted, error) in
                            Label("追加", systemImage: "plus.circle.fill")
                                .font(.title2)
                                .foregroundColor(.button)
                            if granted {
                                //⑥メソッドを実行
                                makeNotification()
                            }else{
                                
                            }
                        }
                    }
                }
                .padding(.vertical)
                
                Divider()
                
                // Todoリスト
                List {
                    ForEach($todos) { $todo in
                        HStack {
                            Toggle(isOn: $todo.isCompleted) {
                                VStack(alignment: .leading) {
                                    Text(todo.title)
                                        .strikethrough(todo.isCompleted, color: .gray) // ✅ 完了時に取り消し線
                                        .foregroundColor(todo.isCompleted ? .gray : .primary)
                                    Text(formatDate(todo.date))
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                }
                            }
                            .toggleStyle(CheckboxToggleStyle()) // チェックボックス風
                        }
                    }
                    .onDelete(perform: deleteTodo)
                }
            }
            .navigationTitle("Todoリスト")
            .toolbar {
                EditButton()
            }
            .onAppear(perform: loadTodos)
            .onChange(of: todos) { _ in
                saveTodos() // ✅ チェック変更時も保存
            }
        }
    }
    
    func makeNotification(){
        //②通知タイミングを指定
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        
        //③通知コンテンツの作成
        let content = UNMutableNotificationContent()
        content.title = "ローカル通知"
        content.body = "ローカル通知を発行しました"
        content.sound = UNNotificationSound.default
        
        //④通知タイミングと通知内容をまとめてリクエストを作成。
        let request = UNNotificationRequest(identifier: "notification001", content: content, trigger: trigger)
        
        //⑤④のリクエストの通りに通知を実行させる
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
    
    // Todo追加
    func addTodo() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        let newItem = TodoItem(title: trimmed, date: newDate, isCompleted: false)
        todos.append(newItem)
        saveTodos()
        
        newTitle = ""
        newDate = Date()
    }
    
    // Todo削除
    func deleteTodo(at offsets: IndexSet) {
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
