//import SwiftUI
//import UserNotifications
//import SwiftData

import SwiftUI
import UserNotifications
import SwiftData

struct PlanView: View {

    @Environment(\.modelContext) private var modelContext

    // ✅ SwiftData から取得
    @Query(sort: \Item.date)
    private var items: [Item]

    // HomeView から渡される日付
    @State private var selectedDate: Date

    @State private var newTitle: String = ""
    @State private var newDate: Date
    @State private var newCategory: ItemCategory = .uncategorized
    @State private var newCustomCategory = ""
    @State private var isCategoryManuallySelected = false
    @State private var newIsAllDay = false
    @State private var newNotificationEnabled: Bool = true
    @State private var newNotificationTimings = [NotificationTimingOption()]

    // ✅ 選択した日の Plan だけ
    var filteredTodos: [Item] {
        items.filter {
            $0.tag == .plan &&
            Calendar.current.isDate($0.date, inSameDayAs: selectedDate)
        }
    }

    // ✅ イニシャライザ
    init(selectedDate: Date) {
        _selectedDate = State(initialValue: selectedDate)
        _newDate = State(initialValue: selectedDate)
    }

    var body: some View {
        VStack {
            VStack(spacing: 10) {
                TextField("予定を入力", text: $newTitle)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
                    .onChange(of: newTitle) { _, newValue in
                        updateCategoryFromTitle(newValue)
                    }

                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.button)
                    Text(newIsAllDay ? "予定日" : "予定日時")
                    Spacer()
                    DatePicker(
                        "",
                        selection: $newDate,
                        displayedComponents: newIsAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                        .labelsHidden()
                }
                .padding(.horizontal)

                HStack {
                    Image(systemName: "sun.max")
                        .foregroundColor(.button)
                    Text("終日")
                    Spacer()
                    Toggle("終日", isOn: $newIsAllDay)
                        .labelsHidden()
                }
                    .padding(.horizontal)
                    .onChange(of: newIsAllDay) { _, isAllDay in
                        if isAllDay {
                            newNotificationEnabled = false
                        }
                    }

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

                if !newIsAllDay {
                    Toggle(isOn: $newNotificationEnabled) {
                        Label {
                            Text("通知")
                                .foregroundColor(.primary)
                        } icon: {
                            Image(systemName: "bell")
                                .foregroundColor(Color(red: 1.0, green: 160/255, blue: 50/255))
                        }
                    }
                    .padding(.horizontal)
                }

                if !newIsAllDay && newNotificationEnabled {
                    NotificationTimingPicker(
                        timings: $newNotificationTimings
                    )
                    .padding(.horizontal)
                }

                Button(action: addPlan) {
                    Label("追加", systemImage: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(Color(red: 1.0, green: 160/255, blue: 50/255))
                    
                }
            }
            .padding(.vertical)

            Divider()

            List {
                Section {
                    ForEach(filteredTodos) { plan in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(plan.title)
                                Spacer()
                                if plan.notificationEnabled {
                                    Image(systemName: "bell.fill")
                                        .font(.caption)
                                        .foregroundColor(Color(red: 1.0, green: 160/255, blue: 50/255))
                                }
                            }

                            if plan.isAllDay {
                                Label("終日", systemImage: "sun.max")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                            } else {
                                Label(formatTime(plan.date), systemImage: "clock")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                            }

                            categoryLabel(plan)
                        }
                    }
                    .onDelete(perform: deletePlan)
                } header: {
                    Label(formatDateForDisplay(selectedDate), systemImage: "calendar")
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
            }
        }
        .navigationTitle("予定")
        .toolbar { EditButton() }
        .onAppear {
            NotificationManager.shared.requestPermission()
        }
    }

    // MARK: - Logic

    func addPlan() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        let planDate = newIsAllDay
            ? Calendar.current.startOfDay(for: newDate)
            : newDate
        let notificationDates = !newIsAllDay && newNotificationEnabled
            ? newNotificationTimings.map { $0.notificationDate(before: newDate) }
            : []

        let newItem = Item(
            title: trimmed,
            date: planDate,
            notificationEnabled: !newIsAllDay && newNotificationEnabled,
            notificationDate: notificationDates.first,
            notificationDates: notificationDates,
            isAllDay: newIsAllDay,
            tag: .plan,
            category: newCategory,
            customCategory: newCategory == .other
                ? newCustomCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? nil
                    : newCustomCategory.trimmingCharacters(in: .whitespacesAndNewlines)
                : nil
        )

        modelContext.insert(newItem)
        try? modelContext.save()

        if !newIsAllDay && newNotificationEnabled {
            NotificationManager.shared.scheduleNotification(for: newItem)
        }

        newTitle = ""
        newDate = selectedDate
        newCategory = .uncategorized
        newCustomCategory = ""
        isCategoryManuallySelected = false
        newIsAllDay = false
        newNotificationEnabled = true
        newNotificationTimings = [NotificationTimingOption()]
    }

    private func updateCategoryFromTitle(_ title: String) {
        guard !isCategoryManuallySelected else { return }
        newCategory = ItemCategory.inferred(from: title) ?? .uncategorized
    }

    func deletePlan(at offsets: IndexSet) {
        for index in offsets {
            NotificationManager.shared.cancelNotification(for: filteredTodos[index])
            modelContext.delete(filteredTodos[index])
        }
        try? modelContext.save()
    }

    /// 日付と曜日を日本語表記にして、予定一覧の対象日を明確にする
    func formatDateForDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月d日（EEE）"
        return formatter.string(from: date)
    }

    /// 予定の日時から時刻だけを取り出し、日付見出し内の一覧で読みやすくする
    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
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
