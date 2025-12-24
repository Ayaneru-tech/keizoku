//
//  HomeView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI

struct HomeView: View {
    @State private var mokuhyo = ""
    @State private var selectedDate: Date = Date()
    @State private var todos: [TodoItem] = []
    @State private var showPlanView = false
    
    let saveKey = "TodoList"
    let mokuhyoKey = "Mokuhyo" // 目標保存用のキー
    
    // 選択された日付のToDo一覧を取得
    var todosForSelectedDate: [TodoItem] {
        let calendar = Calendar.current
        return todos.filter { todo in
            calendar.isDate(todo.date, inSameDayAs: selectedDate)
        }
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
                })
                .equatable()
                .frame(height: 340)
                
                // 選択日のToDo一覧（カレンダーの下に表示）
                VStack(spacing: 8) {
                    HStack {
                        Text(formatDateForDisplay(selectedDate))
                            .font(.headline)
                        
                        
                        NavigationLink(destination: PlanView()){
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
                                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(todo.isCompleted ? .button : .secondary)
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
                                    Text(formatTime(todo.date))
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    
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
                        }
                        .listStyle(.plain)
                    }
                }
                .frame(height: 150) // 高さを固定してカレンダーのズレを防止
                .padding(.top, 4)
            }
            .onAppear {
                loadTodos()
                loadMokuhyo()
            }
        }
    }
    
    /// UserDefaultsからToDo一覧を読み込み
    func loadTodos() {
        if let savedData = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([TodoItem].self, from: savedData) {
            todos = decoded
        }
    }
    
    /// UserDefaultsから目標を読み込み
    func loadMokuhyo() {
        mokuhyo = UserDefaults.standard.string(forKey: mokuhyoKey) ?? ""
    }
    
    /// 目標をUserDefaultsに保存
    func saveMokuhyo() {
        UserDefaults.standard.set(mokuhyo, forKey: mokuhyoKey)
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
