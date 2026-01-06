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
    @State private var newNotificationEnabled: Bool = true
    @State private var newNotificationDate: Date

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
        _newNotificationDate = State(initialValue: selectedDate)
    }

    var body: some View {
        VStack {
            VStack(spacing: 10) {
                TextField("予定を入力", text: $newTitle)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.button)
                    Text("予定日時")
                    Spacer()
                    DatePicker("", selection: $newDate)
                        .labelsHidden()
                }
                .padding(.horizontal)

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
                    }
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

                        Text(formatDate(plan.date))
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                }
                .onDelete(perform: deletePlan)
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

        let newItem = Item(
            title: trimmed,
            date: newDate,
            notificationEnabled: newNotificationEnabled,
            notificationDate: newNotificationEnabled ? newNotificationDate : nil,
            tag: .plan
        )

        modelContext.insert(newItem)
        try? modelContext.save()

        if newNotificationEnabled {
            NotificationManager.shared.scheduleNotification(for: newItem)
        }

        newTitle = ""
        newDate = selectedDate
        newNotificationDate = selectedDate
    }

    func deletePlan(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredTodos[index])
        }
        try? modelContext.save()
    }

    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter.string(from: date)
    }
}
