import SwiftUI
import SwiftData
import UserNotifications

struct TodoListView: View {
    @State private var newTitle: String = ""
    @State private var newDate: Date = Date()
    @State private var newNotificationEnabled: Bool = true
    @State private var newNotificationDate: Date = Date()
    
    @Environment(\.modelContext) private var modelContext
    
    // ✅ Todo だけ取得（SwiftData対応）
    @Query(sort: \Item.date)
    private var items: [Item]
    
    private var todos: [Item]{
        items.filter{ $0.tag == .todo}
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                
                // 入力
                VStack(spacing: 10) {
                    TextField("Todoを入力", text: $newTitle)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    
                    DatePicker(
                        selection: $newDate,
                        label: {
                            Label {
                                Text("予定日時")
                            } icon: {
                                Image(systemName: "calendar")
                                    .foregroundColor(.button)
                            }
                        }
                    )
                    .padding(.horizontal)
                    
                    Toggle(
                        isOn: $newNotificationEnabled,
                        label: {
                            Label {
                                Text("通知")
                            } icon: {
                                Image(systemName: "bell")
                                    .foregroundColor(Color(red: 1.0, green: 160/255, blue: 50/255))
                            }
                        }
                    )
                    .padding(.horizontal)
                    
                    if newNotificationEnabled {
                        DatePicker(
                            selection: $newNotificationDate,
                            label: {
                                Label {
                                    Text("通知日時")
                                } icon: {
                                    Image(systemName: "clock")
                                        .foregroundColor(.button)
                                }
                            }
                        )
                        .padding(.horizontal)
                    }
                    
                    Button(action: addTodo) {
                        Label("追加", systemImage: "plus.circle.fill")
                    }
                    .foregroundColor(.button)
                    .padding(.vertical)
                }
                    
                    Divider()
                    
                    // ✅ Todo一覧
                    List {
                        ForEach(todos) { item in
                            HStack {
                                Button {
                                    item.isCompleted.toggle()
                                } label: {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(item.isCompleted ? .button : .secondary)
                                }
                                
                                VStack(alignment: .leading) {
                                    Text(item.title)
                                        .strikethrough(item.isCompleted)
                                    
                                    Text(formatDate(item.date))
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .onDelete(perform: deleteTodo)
                    }
                }
                .navigationTitle("Todoリスト")
            }
        }
        
        // MARK: - Logic
        
        func addTodo() {
            guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            
            let item = Item(
                title: newTitle,
                date: newDate,
                notificationEnabled: newNotificationEnabled,
                notificationDate: newNotificationEnabled ? newNotificationDate : nil,
                tag: .todo
            )
            
            modelContext.insert(item)
            try? modelContext.save()
            
            newTitle = ""
            newDate = Date()
            newNotificationDate = Date()
        }
        
        func deleteTodo(at offsets: IndexSet) {
            for index in offsets {
                modelContext.delete(todos[index])
            }
            try? modelContext.save()
        }
        
        func formatDate(_ date: Date) -> String {
            let f = DateFormatter()
            f.dateFormat = "yyyy/MM/dd HH:mm"
            return f.string(from: date)
        }
    }
    
    #Preview {
        TodoListView()
    }
