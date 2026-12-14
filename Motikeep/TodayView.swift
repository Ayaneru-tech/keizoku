import SwiftUI
import SwiftData
import FirebaseAuth
import FirebaseFirestore

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Item.date) private var items: [Item]

    @State private var selectedDate = Calendar.current.startOfDay(for: Date())
    @State private var displayedMonth = Calendar.current.startOfMonth(containing: Date())
    @State private var goal = ""
    @State private var isQuickAddPresented = false
    @AppStorage(AnonymousProfileIcon.storageKey) private var selectedProfileIcon = AnonymousProfileIcon.defaultEmoji

    private let goalKey = "Mokuhyo"
    var onProfileTap: () -> Void = { }

    private var selectedItems: [Item] {
        items
            .filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
            .sorted {
                if $0.isAllDay != $1.isAllDay {
                    return $0.isAllDay
                }
                return $0.date < $1.date
            }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        header
                        goalCard
                        calendarCard
                        agenda
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                }
            }
            .safeAreaInset(edge: .bottom) {
                quickAddButton
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                goal = UserDefaults.standard.string(forKey: goalKey) ?? ""
                WidgetDataSync.save(goal: goal)
                syncProfileIcon()
            }
            .sheet(isPresented: $isQuickAddPresented) {
                QuickAddSheet(initialDate: selectedDate) { draft in
                    addItem(from: draft)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("今日")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                Text(Self.headerDateFormatter.string(from: Date()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: onProfileTap) {
                Group {
                    if selectedProfileIcon.isEmpty {
                        Image(systemName: "person.fill")
                            .font(.title3)
                            .foregroundStyle(Color.button)
                    } else {
                        Text(selectedProfileIcon)
                            .font(.system(size: 24))
                    }
                }
                .frame(width: 44, height: 44)
                .background(Color.button.opacity(0.12), in: Circle())
            }
            .accessibilityLabel("マイページを開く")
        }
    }

    private func syncProfileIcon() {
        guard let userID = Auth.auth().currentUser?.uid else {
            selectedProfileIcon = AnonymousProfileIcon.defaultEmoji
            return
        }

        Firestore.firestore().collection("users").document(userID).getDocument { document, _ in
            guard let document, document.exists else { return }
            selectedProfileIcon = AnonymousProfileIcon.sanitized(document.data()?["userIconEmoji"] as? String)
        }
    }

    private var goalCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "target")
                .font(.title3)
                .foregroundStyle(Color.button)

            Text("今週の目標")
                .font(.subheadline.weight(.semibold))

            TextField("目標を入力", text: $goal)
                .font(.subheadline)
                .multilineTextAlignment(.trailing)
                .submitLabel(.done)
                .onChange(of: goal) { _, newValue in
                    UserDefaults.standard.set(newValue, forKey: goalKey)
                    WidgetDataSync.save(goal: newValue)
                }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.button.opacity(0.09), in: RoundedRectangle(cornerRadius: 16))
    }

    private var calendarCard: some View {
        MonthCalendarCard(
            displayedMonth: $displayedMonth,
            selectedDate: $selectedDate,
            items: items
        )
    }

    private var agenda: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Self.agendaDateFormatter.string(from: selectedDate) + "の予定")
                    .font(.title3.bold())

                Spacer()

                if !selectedItems.isEmpty {
                    Text("\(selectedItems.count)件")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            if selectedItems.isEmpty {
                ContentUnavailableView(
                    "予定はありません",
                    systemImage: "calendar.badge.plus",
                    description: Text("下の入力欄からすぐに追加できます")
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(selectedItems) { item in
                        AgendaRow(
                            item: item,
                            onToggle: { toggleCompletion(item) },
                            onDelete: { delete(item) }
                        )
                    }
                }
            }
        }
    }

    private var quickAddButton: some View {
        Button {
            isQuickAddPresented = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.button)
                Text("やることを追加")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 18)
            .frame(height: 54)
            .background(Color(uiColor: .systemBackground), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(Color.button.opacity(0.22), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.08), radius: 10, y: 3)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    private func addItem(from draft: QuickAddDraft) {
        let notificationDates = draft.notificationEnabled
            ? draft.notificationTimings.map { $0.notificationDate(before: draft.date) }
            : []
        let item = Item(
            title: draft.title,
            date: draft.date,
            notificationEnabled: draft.notificationEnabled,
            notificationDate: notificationDates.first,
            notificationDates: notificationDates,
            isAllDay: draft.isAllDay,
            tag: draft.tag,
            category: draft.category,
            customCategory: draft.customCategory
        )

        modelContext.insert(item)
        try? modelContext.save()

        if draft.notificationEnabled {
            NotificationManager.shared.requestPermission()
            NotificationManager.shared.scheduleNotification(for: item)
        }
    }

    private func toggleCompletion(_ item: Item) {
        guard item.tag == .todo else { return }
        item.isCompleted.toggle()
        item.completedAt = item.isCompleted ? Date() : nil
        try? modelContext.save()

        if item.isCompleted {
            NotificationManager.shared.cancelNotification(for: item)
        } else {
            NotificationManager.shared.scheduleNotification(for: item)
        }
    }

    private func delete(_ item: Item) {
        NotificationManager.shared.cancelNotification(for: item)
        modelContext.delete(item)
        try? modelContext.save()
    }

    private static let headerDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    private static let agendaDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日"
        return formatter
    }()
}

private struct MonthCalendarCard: View {
    @Binding var displayedMonth: Date
    @Binding var selectedDate: Date
    let items: [Item]

    private let calendar = Calendar.current
    private let weekdaySymbols = ["日", "月", "火", "水", "木", "金", "土"]

    private var dates: [Date?] {
        guard let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth),
              let firstDay = calendar.date(
                from: calendar.dateComponents([.year, .month], from: displayedMonth)
              ) else { return [] }

        let leadingEmptyCount = calendar.component(.weekday, from: firstDay) - 1
        var result = Array<Date?>(repeating: nil, count: leadingEmptyCount)
        result.append(contentsOf: dayRange.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: firstDay)
        })

        let trailingEmptyCount = (7 - result.count % 7) % 7
        result.append(contentsOf: Array<Date?>(repeating: nil, count: trailingEmptyCount))
        return result
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    changeMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel("前の月")

                Spacer()

                Button {
                    moveToToday()
                } label: {
                    Text("今日")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.button)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.button.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("今日へ戻る")

                Button {
                    changeMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel("次の月")
            }
            .foregroundStyle(.primary)
            .overlay {
                Text(Self.monthFormatter.string(from: displayedMonth))
                    .font(.headline)
                    .allowsHitTesting(false)
            }

            HStack(spacing: 0) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(weekdayColor(at: index))
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7),
                spacing: 6
            ) {
                ForEach(dates.indices, id: \.self) { index in
                    if let date = dates[index] {
                        dayCell(date)
                    } else {
                        Color.clear
                            .frame(height: 50)
                    }
                }
            }

            HStack {
                Label("点はTodoまたは予定がある日", systemImage: "circle.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(14)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
    }

    private func dayCell(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let dayItems = items.filter {
            Calendar.current.isDate($0.date, inSameDayAs: date) &&
            !($0.tag == .todo && $0.isCompleted)
        }

        return Button {
            selectedDate = calendar.startOfDay(for: date)
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(
                        isSelected ? Color.white : (isToday ? Color.button : dayTextColor(date))
                    )
                    .frame(width: 30, height: 26)
                    .background(
                        isSelected
                            ? Color.button
                            : (isToday ? Color.button.opacity(0.12) : Color.clear),
                        in: Circle()
                    )
                    .overlay {
                        Circle()
                            .stroke(
                                isToday
                                    ? (isSelected ? Color.white.opacity(0.9) : Color.button)
                                    : Color.clear,
                                lineWidth: 2
                            )
                    }

                HStack {
                    if !dayItems.isEmpty {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)

                Text(isToday ? "今日" : " ")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.button)
                    .frame(height: 8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            (isToday ? "今日、" : "") + Self.accessibilityDateFormatter.string(from: date)
        )
        .accessibilityValue(dayItems.isEmpty ? "予定なし" : "予定\(dayItems.count)件")
    }

    private func changeMonth(by value: Int) {
        guard let newMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) else {
            return
        }
        displayedMonth = calendar.startOfMonth(containing: newMonth)
        selectedDate = displayedMonth
    }

    private func moveToToday() {
        let today = Calendar.current.startOfDay(for: Date())
        displayedMonth = calendar.startOfMonth(containing: today)
        selectedDate = today
    }

    private func dayTextColor(_ date: Date) -> Color {
        switch calendar.component(.weekday, from: date) {
        case 1: return .red
        case 7: return .blue
        default: return .primary
        }
    }

    private func weekdayColor(at index: Int) -> Color {
        switch index {
        case 0: return .red
        case 6: return .blue
        default: return .secondary
        }
    }

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月"
        return formatter
    }()

    private static let accessibilityDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }()
}

private struct AgendaRow: View {
    let item: Item
    let onToggle: () -> Void
    let onDelete: () -> Void
    @State private var swipeOffset: CGFloat = 0

    private let deleteActionWidth: CGFloat = 80

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive, action: onDelete) {
                Label("削除", systemImage: "trash")
                    .labelStyle(.titleAndIcon)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(width: deleteActionWidth)
            .frame(maxHeight: .infinity)
            .background(.red)
            .foregroundStyle(.white)

            rowContent
                .offset(x: swipeOffset)
                .gesture(swipeGesture)
        }
        .frame(minHeight: 58)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("削除", systemImage: "trash")
            }
        }
    }

    private var rowContent: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: leadingIcon)
                    .font(.title3)
                    .foregroundStyle(leadingColor)
            }
            .buttonStyle(.plain)
            .disabled(item.tag == .plan)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.body.weight(.medium))
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)

                HStack(spacing: 5) {
                    Text(item.isAllDay ? "終日" : Self.timeFormatter.string(from: item.date))
                    Text("・")
                    Text(item.categoryTitle)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if item.notificationEnabled && !item.isCompleted {
                Image(systemName: "bell.fill")
                    .font(.caption)
                    .foregroundStyle(Color.button)
            }

        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 14))
        .overlay(alignment: .leading) {
            Capsule()
                .fill(accentColor)
                .frame(width: 4)
                .padding(.vertical, 8)
        }
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }

                let startingOffset = swipeOffset == -deleteActionWidth ? -deleteActionWidth : 0
                swipeOffset = min(
                    0,
                    max(-deleteActionWidth, startingOffset + value.translation.width)
                )
            }
            .onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }

                withAnimation(.easeOut(duration: 0.2)) {
                    swipeOffset = value.translation.width < -(deleteActionWidth / 2)
                        ? -deleteActionWidth
                        : 0
                }
            }
    }

    private var leadingIcon: String {
        if item.tag == .plan {
            return "calendar.circle.fill"
        }
        return item.isCompleted ? "checkmark.circle.fill" : "circle"
    }

    private var leadingColor: Color {
        if item.tag == .plan {
            return .blue
        }
        return item.isCompleted ? .button : .secondary
    }

    private var accentColor: Color {
        item.category.color
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

private struct QuickAddDraft {
    let title: String
    let date: Date
    let isAllDay: Bool
    let tag: ItemTag
    let category: ItemCategory
    let customCategory: String?
    let notificationEnabled: Bool
    let notificationTimings: [NotificationTimingOption]
}

private struct QuickAddSheet: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTitleFocused: Bool

    @State private var title = ""
    @State private var scheduledDate: Date
    @State private var dayChoice: DayChoice
    @State private var includesTime = false
    @State private var notificationEnabled = false
    @State private var category: ItemCategory = .uncategorized
    @AppStorage("lastTodoCustomCategory") private var customCategory = ""
    @State private var isCategoryManuallySelected = false
    @State private var tag: ItemTag = .todo
    @State private var notificationTimings = [NotificationTimingOption()]
    @State private var showsDetails = false

    let onAdd: (QuickAddDraft) -> Void

    init(initialDate: Date, onAdd: @escaping (QuickAddDraft) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let initialDay = calendar.startOfDay(for: initialDate)
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        let initialScheduledDate = calendar.date(
            bySettingHour: hour,
            minute: minute,
            second: 0,
            of: initialDay
        ) ?? initialDate

        _scheduledDate = State(initialValue: initialScheduledDate)
        _dayChoice = State(initialValue: DayChoice(date: initialDate))
        self.onAdd = onAdd
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    typeSelector

                    TextField(tag == .todo ? "やることを入力" : "予定のタイトルを入力", text: $title)
                        .font(.title3.weight(.medium))
                        .padding(.horizontal, 14)
                        .frame(height: 56)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                        .focused($isTitleFocused)
                        .submitLabel(.done)
                        .onChange(of: title) { _, newTitle in
                            updateCategoryFromTitle(newTitle)
                        }

                    HStack(spacing: 8) {
                        optionChip("今日", isSelected: dayChoice == .today) {
                            selectDay(Date(), choice: .today)
                        }
                        optionChip("明日", isSelected: dayChoice == .tomorrow) {
                            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                            selectDay(tomorrow, choice: .tomorrow)
                        }
                        optionChip("時間", systemImage: "clock", isSelected: includesTime) {
                            includesTime.toggle()
                            if !includesTime {
                                notificationEnabled = false
                            }
                        }
                        optionChip("通知", systemImage: "bell", isSelected: notificationEnabled) {
                            notificationEnabled.toggle()
                            if notificationEnabled {
                                includesTime = true
                            }
                        }
                    }

                    categorySelector

                    if category == .other {
                        TextField("カテゴリー名を入力", text: $customCategory)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.done)
                    }

                    if includesTime {
                        DatePicker(
                            "時間",
                            selection: $scheduledDate,
                            displayedComponents: .hourAndMinute
                        )
                        .datePickerStyle(.compact)
                    }

                    if notificationEnabled {
                        NotificationTimingPicker(timings: $notificationTimings)
                            .padding(16)
                            .background(
                                Color(uiColor: .secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                    }

                    Button {
                        submit()
                    } label: {
                        Label(
                            tag == .todo ? "Todoを追加" : "予定を追加",
                            systemImage: tag == .todo ? "checkmark.circle" : "calendar"
                        )
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(typeAccentColor, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showsDetails.toggle()
                        }
                    } label: {
                        Label(
                            showsDetails ? "日付指定を閉じる" : "日付を指定する",
                            systemImage: showsDetails ? "chevron.up" : "calendar"
                        )
                        .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(.secondary)

                    if showsDetails {
                        details
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(20)
            }
            .navigationTitle(tag == .todo ? "Todoを追加" : "予定を追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                isTitleFocused = true
            }
        }
    }

    private var typeSelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("追加する種類")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                typeButton(
                    .todo,
                    title: "Todo",
                    description: "やること・タスク",
                    systemImage: "checkmark.circle.fill"
                )
                typeButton(
                    .plan,
                    title: "予定",
                    description: "約束・イベント",
                    systemImage: "calendar"
                )
            }
        }
    }

    private func typeButton(
        _ itemTag: ItemTag,
        title: String,
        description: String,
        systemImage: String
    ) -> some View {
        let isSelected = tag == itemTag
        let accentColor: Color = itemTag == .todo ? .button : .blue

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                tag = itemTag
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: systemImage)
                    Text(title)
                        .font(.headline)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                    }
                }
                Text(description)
                    .font(.caption)
                    .foregroundStyle(isSelected ? accentColor : .secondary)
            }
            .foregroundStyle(isSelected ? accentColor : Color.primary)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isSelected ? accentColor.opacity(0.12) : Color(uiColor: .secondarySystemBackground),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? accentColor : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var typeAccentColor: Color {
        tag == .todo ? .button : .blue
    }

    private var categorySelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("カテゴリー", systemImage: "tag")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                if isCategoryManuallySelected {
                    Button("自動判定に戻す") {
                        isCategoryManuallySelected = false
                        updateCategoryFromTitle(title)
                    }
                    .font(.caption)
                }
            }

            Text(categoryStatusText)
                .font(.caption)
                .foregroundStyle(.secondary)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                spacing: 8
            ) {
                ForEach(ItemCategory.allCases) { itemCategory in
                    categoryChip(itemCategory)
                }
            }
        }
    }

    private func categoryChip(_ itemCategory: ItemCategory) -> some View {
        let isSelected = category == itemCategory

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                category = itemCategory
                isCategoryManuallySelected = true
            }
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(itemCategory.color)
                    .frame(width: 8, height: 8)
                Text(itemCategory.title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? itemCategory.color : Color.secondary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(
                isSelected ? itemCategory.color.opacity(0.13) : Color(uiColor: .secondarySystemBackground),
                in: Capsule()
            )
            .overlay {
                Capsule()
                    .stroke(isSelected ? itemCategory.color : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var details: some View {
        VStack(spacing: 16) {
            DatePicker("日付", selection: $scheduledDate, displayedComponents: .date)
                .onChange(of: scheduledDate) { _, _ in
                    dayChoice = .selected
                }
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func optionChip(
        _ text: String,
        systemImage: String? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(text)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Color.button : Color.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                isSelected ? Color.button.opacity(0.14) : Color(uiColor: .secondarySystemBackground),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
    }

    private func selectDay(_ date: Date, choice: DayChoice) {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: scheduledDate)
        let minute = calendar.component(.minute, from: scheduledDate)
        scheduledDate = calendar.date(
            bySettingHour: hour,
            minute: minute,
            second: 0,
            of: date
        ) ?? date
        dayChoice = choice
    }

    private var categoryStatusText: String {
        if isCategoryManuallySelected {
            return "手動で設定中"
        }

        if category == .uncategorized {
            return "自動判定できないため、必要なら選択してください"
        }

        return "入力内容から自動判定"
    }

    private func updateCategoryFromTitle(_ title: String) {
        guard !isCategoryManuallySelected else { return }
        category = ItemCategory.inferred(from: title) ?? .uncategorized
    }

    private func submit() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        let finalDate = includesTime
            ? scheduledDate
            : Calendar.current.startOfDay(for: scheduledDate)
        onAdd(
            QuickAddDraft(
                title: trimmedTitle,
                date: finalDate,
                isAllDay: !includesTime,
                tag: tag,
                category: category,
                customCategory: category == .other
                    ? customCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? nil
                        : customCategory.trimmingCharacters(in: .whitespacesAndNewlines)
                    : nil,
                notificationEnabled: notificationEnabled && includesTime,
                notificationTimings: notificationTimings
            )
        )
        dismiss()
    }
}

private enum DayChoice {
    case today
    case tomorrow
    case selected

    init(date: Date) {
        if Calendar.current.isDateInToday(date) {
            self = .today
        } else if Calendar.current.isDateInTomorrow(date) {
            self = .tomorrow
        } else {
            self = .selected
        }
    }
}

private extension Calendar {
    func startOfMonth(containing date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? startOfDay(for: date)
    }
}

#Preview {
    TodayView()
        .modelContainer(for: Item.self, inMemory: true)
}
