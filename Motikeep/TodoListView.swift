import SwiftUI
import SwiftData
import UserNotifications

struct TodoListView: View {
    @State private var newTitle: String = ""
    @State private var newDate: Date = Date()
    @State private var newCategory: ItemCategory = .uncategorized
    @AppStorage("lastTodoCustomCategory") private var newCustomCategory = ""
    @State private var isCategoryManuallySelected = false
    @State private var newNotificationEnabled: Bool = true
    @State private var newNotificationTimings = [NotificationTimingOption()]
    
    @Environment(\.modelContext) private var modelContext
    
    // ✅ Todo だけ取得（SwiftData対応）
    @Query(sort: \Item.date)
    private var items: [Item]
    
    private var todos: [Item]{
        items.filter { $0.tag == .todo && !$0.isCompleted }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                
                // 入力
                VStack(spacing: 10) {
                    TextField("Todoを入力", text: $newTitle)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                        .onChange(of: newTitle) { _, newValue in
                            updateCategoryFromTitle(newValue)
                        }
                    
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

                    HStack {
                        Image(systemName: "tag")
                            .foregroundStyle(Color.button)
                        Text("カテゴリー")
                        Spacer()
                        Picker("", selection: Binding(
                            get: { newCategory },
                            set: {
                                newCategory = $0
                                isCategoryManuallySelected = true
                            }
                        )) {
                            ForEach(ItemCategory.allCases) { category in
                                Text(category.title).tag(category)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .tint(.primary)
                    }
                    .padding(.horizontal)

                    if newCategory == .other {
                        TextField("カテゴリー名を入力", text: $newCustomCategory)
                            .textFieldStyle(.roundedBorder)
                            .padding(.horizontal)
                    }
                    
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
                        NotificationTimingPicker(
                            timings: $newNotificationTimings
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
                                    complete(item)
                                } label: {
                                    Image(systemName: "circle")
                                        .foregroundColor(.secondary)
                                }
                                
                                VStack(alignment: .leading) {
                                    Text(item.title)
                                    
                                    Text(formatDate(item.date))
                                        .font(.caption)
                                        .foregroundColor(.gray)

                                    categoryLabel(item)
                                }
                            }
                        }
                        .onDelete(perform: deleteTodo)
                    }
                }
                .navigationTitle("Todoリスト")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            TodoHistoryView()
                        } label: {
                            Label("履歴", systemImage: "clock.arrow.circlepath")
                        }
                    }
                }
                .onAppear {
                    NotificationManager.shared.requestPermission()
                }
            }
        }
        
        // MARK: - Logic
        
        func addTodo() {
            guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }

            let notificationDates = newNotificationEnabled
                ? newNotificationTimings.map { $0.notificationDate(before: newDate) }
                : []
            
            let item = Item(
                title: newTitle,
                date: newDate,
                notificationEnabled: newNotificationEnabled,
                notificationDate: notificationDates.first,
                notificationDates: notificationDates,
                tag: .todo,
                category: newCategory,
                customCategory: newCategory == .other
                    ? newCustomCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? nil
                        : newCustomCategory.trimmingCharacters(in: .whitespacesAndNewlines)
                    : nil
            )
            
            modelContext.insert(item)
            try? modelContext.save()

            if newNotificationEnabled {
                NotificationManager.shared.scheduleNotification(for: item)
            }
            
            newTitle = ""
            newDate = Date()
            newCategory = .uncategorized
            isCategoryManuallySelected = false
            newNotificationTimings = [NotificationTimingOption()]
        }

        func updateCategoryFromTitle(_ title: String) {
            guard !isCategoryManuallySelected else { return }
            newCategory = ItemCategory.inferred(from: title) ?? .uncategorized
        }
        
        func deleteTodo(at offsets: IndexSet) {
            for index in offsets {
                NotificationManager.shared.cancelNotification(for: todos[index])
                modelContext.delete(todos[index])
            }
            try? modelContext.save()
        }

        func complete(_ item: Item) {
            item.isCompleted = true
            item.completedAt = Date()
            NotificationManager.shared.cancelNotification(for: item)
            try? modelContext.save()
        }
        
        func formatDate(_ date: Date) -> String {
            let f = DateFormatter()
            f.dateFormat = "yyyy/MM/dd HH:mm"
            return f.string(from: date)
        }

        func categoryLabel(_ item: Item) -> some View {
            Text(item.categoryTitle)
                .font(.caption2)
                .foregroundStyle(item.category.color)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(item.category.color.opacity(0.15), in: Capsule())
        }
}

struct TodoHistoryView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Item.date)
    private var items: [Item]

    private var completedTodoSections: [TodoHistoryDateSection] {
        let calendar = Calendar.autoupdatingCurrent
        let completedTodos = items
            .filter { $0.tag == .todo && $0.isCompleted }
            .sorted { ($0.completedAt ?? $0.date) > ($1.completedAt ?? $1.date) }

        return Dictionary(grouping: completedTodos) {
            calendar.startOfDay(for: $0.completedAt ?? $0.date)
        }
        .map { TodoHistoryDateSection(date: $0.key, todos: $0.value) }
        .sorted { $0.date > $1.date }
    }

    private var hasCompletedTodos: Bool {
        items
            .contains { $0.tag == .todo && $0.isCompleted }
    }

    var body: some View {
        List {
            if !hasCompletedTodos {
                ContentUnavailableView(
                    "完了したTodoはありません",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Todoをチェックすると、ここに履歴として表示されます。")
                )
            } else {
                ForEach(completedTodoSections) { section in
                    Section {
                        ForEach(section.todos) { item in
                            HStack(spacing: 12) {
                                Button {
                                    reopen(item)
                                } label: {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.button)
                                }
                                .accessibilityLabel("未完了に戻す")

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .strikethrough()

                                    Text("完了: \(formatTime(item.completedAt ?? item.date))")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    categoryLabel(item)
                                }
                            }
                        }
                        .onDelete { offsets in
                            deleteHistory(in: section.todos, at: offsets)
                        }
                    } header: {
                        Text(formatDate(section.date))
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                            .textCase(nil)
                    }
                }
            }
        }
        .navigationTitle("Todo履歴")
    }

    private func deleteHistory(in todos: [Item], at offsets: IndexSet) {
        for index in offsets {
            NotificationManager.shared.cancelNotification(for: todos[index])
            modelContext.delete(todos[index])
        }
        try? modelContext.save()
    }

    private func reopen(_ item: Item) {
        item.isCompleted = false
        item.completedAt = nil
        try? modelContext.save()
        NotificationManager.shared.scheduleNotification(for: item)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter.string(from: date)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func categoryLabel(_ item: Item) -> some View {
        Text(item.categoryTitle)
            .font(.caption2)
            .foregroundStyle(item.category.color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(item.category.color.opacity(0.15), in: Capsule())
    }
}

private struct TodoHistoryDateSection: Identifiable {
    let date: Date
    let todos: [Item]

    var id: Date { date }
}
    
    #Preview {
        TodoListView()
    }
