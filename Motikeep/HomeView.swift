//
//  HomeView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @State private var mokuhyo = ""
    @State private var selectedDate: Date = Date()

    @State private var showPlanView = false
    @Environment(\.modelContext) private var modelContext
    
    // ✅ Todo だけ取得（SwiftData対応）
    @Query(sort: \Item.date)
    private var items: [Item]
    
    let saveKey = "TodoList"
    let mokuhyoKey = "Mokuhyo" // 目標保存用のキー
    
    // 選択された日付のToDo一覧を取得
    var todosForSelectedDate: [Item] {
        let calendar = Calendar.current
        return items.filter { todo in
            calendar.isDate(todo.date, inSameDayAs: selectedDate)
        }
    }

    // カレンダー上でTodoまたは予定の印を表示する日付
    var itemDates: Set<Date> {
        let calendar = Calendar.current
        return Set(
            items
                .filter { $0.tag == .todo || $0.tag == .plan }
                .map { calendar.startOfDay(for: $0.date) }
        )
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 30)
                
                TextField("目標を入力", text: $mokuhyo)
                    .font(.title2)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .autocorrectionDisabled()
                    .padding(.horizontal)
                    .onSubmit {
                        // 入力完了時に保存
                        saveMokuhyo()
                    }
                    .onChange(of: mokuhyo) { _ in
                        // 入力中も自動保存
                        saveMokuhyo()
                    }
                
                Spacer()
                    .frame(height: 30)
                
                
                CalendarWrapper(onDateSelected: { date in
                    selectedDate = date
                }, itemDates: itemDates)
                .equatable()
                .frame(height: 340)
                
                // 選択日のToDo一覧（カレンダーの下に表示）
               VStack(spacing: 8) {
                   HStack{
                       Text(formatDateForDisplay(selectedDate))
                           .font(.headline)
                       
                       
                       NavigationLink(destination: PlanView(selectedDate: selectedDate)){
                           Image(systemName: "plus")
                               .font(.title2)
                               .foregroundColor(.button)
                       }
                   }
                    
                    
                    if todosForSelectedDate.isEmpty {
                        Text("この日の予定・ToDoはありません")
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List(todosForSelectedDate) { todo in
                            HStack {
                                if todo.tag == .todo {
                                    Button {
                                        toggleTodoCompletion(todo)
                                    } label: {
                                        Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(todo.isCompleted ? .button : .secondary)
                                    }
                                    .buttonStyle(.plain)
                                }

                                VStack(alignment: .leading, spacing: 2) {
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
                                    if todo.tag == .plan && todo.isAllDay {
                                        Label("終日", systemImage: "sun.max")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    } else {
                                        Text(formatTime(todo.date))
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }

                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(todo.category.color)
                                            .frame(width: 8, height: 8)
                                        Text(todo.category.title)
                                            .font(.caption2)
                                            .foregroundStyle(todo.category.color)
                                    }
                                    
                                    // 通知日時を表示
                                    if todo.notificationEnabled,
                                       let notifyDate = todo.notificationDate,
                                       !todo.isCompleted {
                                        HStack(spacing: 2) {
                                            Image(systemName: "clock")
                                                .font(.caption2)
                                            Text("通知: \(formatDateTime(notifyDate))")
                                                .font(.caption2)
                                        }
                                        .foregroundColor(.button)
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteItem(todo)
                                } label: {
                                    Label("削除", systemImage: "trash")
                                }
                            }
                        }
                        .listStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }
            .onAppear {
                loadMokuhyo()
            }
        }
    }
    
    /// UserDefaultsから目標を読み込み
    func loadMokuhyo() {
        mokuhyo = UserDefaults.standard.string(forKey: mokuhyoKey) ?? ""
        WidgetDataSync.save(goal: mokuhyo)
    }
    
    /// 目標をUserDefaultsに保存
    func saveMokuhyo() {
        UserDefaults.standard.set(mokuhyo, forKey: mokuhyoKey)
        WidgetDataSync.save(goal: mokuhyo)
    }

    /// 選択日一覧から予定またはToDoを削除する
    func deleteItem(_ item: Item) {
        NotificationManager.shared.cancelNotification(for: item)
        modelContext.delete(item)
        try? modelContext.save()
    }

    /// 現在の完了状態に応じて、Todoの完了日時を設定または消去する
    func toggleTodoCompletion(_ item: Item) {
        item.isCompleted.toggle()
        item.completedAt = item.isCompleted ? Date() : nil
        try? modelContext.save()

        if item.isCompleted {
            NotificationManager.shared.cancelNotification(for: item)
        } else {
            NotificationManager.shared.scheduleNotification(for: item)
        }
    }
    
    /// 日付を「yyyy年M月d日」形式でフォーマット
    func formatDateForDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月d日"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
    
    /// 時間を「HH:mm」形式でフォーマット
    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    /// 日時を「M/d HH:mm」形式でフォーマット
    func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }
}


#Preview {
   HomeView()
}
