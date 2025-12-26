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
    @Query(
        filter: #Predicate<Item> { $0.tag == .todo },
        sort: \Item.date
    )
    private var todos: [Item]

    var body: some View {
        NavigationStack {
            VStack {

                // 入力
                VStack(spacing: 10) {
                    TextField("Todoを入力", text: $newTitle)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)

                    DatePicker("予定日時", selection: $newDate)
                        .padding(.horizontal)

                    Toggle("通知", isOn: $newNotificationEnabled)
                        .padding(.horizontal)

                    if newNotificationEnabled {
                        DatePicker("通知日時", selection: $newNotificationDate)
                            .padding(.horizontal)
                    }

                    Button("追加", action: addTodo)
                        .foregroundColor(.button)
                }
                .padding(.vertical)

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
