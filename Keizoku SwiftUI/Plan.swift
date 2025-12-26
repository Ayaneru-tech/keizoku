import SwiftUI
import UserNotifications

struct PlanView: View {
    @State private var todos: [Item] = []
    
    // HomeViewから渡される日付
    @State private var selectedDate: Date
    
    @State private var newTitle: String = ""
    @State private var newDate: Date
    @State private var newNotificationEnabled: Bool = true
    @State private var newNotificationDate: Date
    
    let saveKey = "TodoList"
    
    // ✅ 選択した日の予定だけ
    var filteredTodos: [Item] {
        todos.filter {
            Calendar.current.isDate($0.date, inSameDayAs: selectedDate)
        }
    }
    
    // ✅ イニシャライザ
    init(selectedDate: Date) {
        _selectedDate = State(initialValue: selectedDate)
        _newDate = State(initialValue: selectedDate)
        _newNotificationDate = State(initialValue: selectedDate)
    }
    
    var body: some View {
        VStack {
            // 入力欄
            VStack(spacing: 10) {
                TextField("予定を入力", text: $newTitle)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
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
                
                Toggle(isOn: $newNotificationEnabled) {
                    Label("通知", systemImage: "bell")
                }
                .padding(.horizontal)
                .onChange(of: newNotificationEnabled) { enabled in
                    if enabled {
                        newNotificationDate = newDate
                    }
                }
                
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
            
            // ✅ 選択した日の予定のみ表示
            List {
                ForEach(filteredTodos) { todo in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(todo.title)
                            Spacer()
                            if todo.notificationEnabled {
                                Image(systemName: "bell.fill")
                                    .font(.caption)
                                    .foregroundColor(.button)
                            }
                        }
                        
                        Text(formatDate(todo.date))
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete(perform: deleteTodo)
            }
        }
        .navigationTitle("予定")
        .toolbar { EditButton() }
        .onAppear {
            NotificationManager.shared.requestPermission()
            loadTodos()
        }
        .onChange(of: todos) { _ in saveTodos() }
    }
    
    // MARK: - Logic
    
    func addTodo() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        let newItem = Item(
            title: trimmed,
            date: newDate,
            notificationEnabled: newNotificationEnabled,
            notificationDate: newNotificationEnabled ? newNotificationDate : nil
        )
        
        todos.append(newItem)
        saveTodos()
        
        if newNotificationEnabled {
            NotificationManager.shared.scheduleNotification(for: newItem)
        }
        
        newTitle = ""
        newDate = selectedDate
        newNotificationDate = selectedDate
    }
    
    func deleteTodo(at offsets: IndexSet) {
        let targets = offsets.map { filteredTodos[$0] }
        todos.removeAll { targets.contains($0) }
    }
    
    func saveTodos() {
        if let encoded = try? JSONEncoder().encode(todos) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    func loadTodos() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([Item].self, from: data) {
            todos = decoded
        }
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter.string(from: date)
    }
}
