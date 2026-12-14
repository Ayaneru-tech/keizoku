//
//  MemoAppView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/12/22.
//

import Foundation
import SwiftUI
import SwiftData

private enum MemoCategory: String, CaseIterable, Identifiable {
    case all = "すべて"
    case consultation = "質問・相談"
    case reply = "返信"
    case wordFragment = "言葉のかけら"
    case personal = "マイコレクション"

    var id: Self { self }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .consultation: return "questionmark.bubble.fill"
        case .reply: return "bubble.left.and.bubble.right.fill"
        case .wordFragment: return "sparkles"
        case .personal: return "bookmark.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .all: return .button
        case .consultation: return .orange
        case .reply: return .blue
        case .wordFragment: return .purple
        case .personal: return .button
        }
    }

    static func category(for content: String) -> MemoCategory {
        if content.hasPrefix("質問・相談") {
            return .consultation
        }
        if content.hasPrefix("返信") {
            return .reply
        }
        if content.hasPrefix("悩み広場から拾った言葉") || content.hasPrefix("言葉のかけら") {
            return .wordFragment
        }
        return .personal
    }
}

// --- 1. データモデル ---
@Model
class Memo {
    var title: String
    var content: String
    var date: Date
    
    init(title: String = "", content: String = "") {
        self.title = title
        self.content = content
        self.date = Date()
    }
}

// --- 2. メイン画面 ---
struct MemoView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Memo.date, order: .reverse) private var memos: [Memo]
    let opensAROnAppear: Bool
    
    @Namespace private var bookTransition
    @State private var selectedMemo: Memo? = nil
    @State private var isARPresented = false
    @State private var selectedCategory: MemoCategory = .all
    
    @State private var inputTitle: String = ""
    @State private var inputContent: String = ""
    
    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    private var filteredMemos: [Memo] {
        guard selectedCategory != .all else { return memos }
        return memos.filter { MemoCategory.category(for: $0.content) == selectedCategory }
    }

    init(opensAROnAppear: Bool = false) {
        self.opensAROnAppear = opensAROnAppear
    }
    
    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        categoryFilter
                            .padding(.horizontal)

                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(filteredMemos) { memo in
                                BookCoverView(memo: memo, animation: bookTransition)
                                    .onTapGesture {
                                        inputTitle = memo.title
                                        inputContent = memo.content
                                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                            selectedMemo = memo
                                        }
                                    }
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            deleteMemo(memo)
                                        } label: {
                                            Label("この言葉を削除", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
                .navigationTitle("Wordbox")
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            isARPresented = true
                        } label: {
                            Image(systemName: "arkit")
                                .font(.title2)
                                .foregroundStyle(.button)
                        }
                        .accessibilityLabel("言葉のかけらを探す")

                        Button(action: addMemo) {
                            Image(systemName: "plus.app.fill")
                                .font(.title2)
                                .foregroundStyle(.button)
                        }
                    }
                }
                .overlay {
                    if filteredMemos.isEmpty {
                        ContentUnavailableView(
                            selectedCategory == .all ? "言葉がありません" : "このカテゴリーには言葉がありません",
                            systemImage: selectedCategory == .all ? "character.book.closed" : selectedCategory.icon,
                            description: Text(selectedCategory == .all ? "右上の＋ボタンで新しい言葉を追加してください" : "別のカテゴリーを選択してください")
                        )
                    }
                }
            }
            
            // --- 編集画面 ---
            if let memo = selectedMemo {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    
                    VStack(spacing: 0) {
                        HStack {
                            // 【削除機能その2：編集画面内のゴミ箱】
                            Button(action: {
                                deleteMemo(memo)
                                selectedMemo = nil
                            }) {
                                Image(systemName: "trash").foregroundColor(.red)
                            }
                            .padding()

                            Spacer()
                            
                            Button("キャンセル") {
                                withAnimation { selectedMemo = nil }
                            }
                            .padding(.trailing, 8)

                            Button(action: {
                                saveAction(memo: memo)
                            }) {
                                Text("保存")
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 16).padding(.vertical, 8)
                                    .background(Color.button).foregroundColor(.white).cornerRadius(8)
                            }
                        }
                        .padding([.top, .horizontal])
                        
                        TextField("タイトル...", text: $inputTitle)
                            .font(.title2.bold()).padding()
                        Divider().padding(.horizontal)
                        TextEditor(text: $inputContent)
                            .padding().scrollContentBackground(.hidden)
                    }
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.white)
                        .matchedGeometryEffect(id: memo.id, in: bookTransition))
                    .padding(20).padding(.top, 40)
                }
            }
        }
        .sheet(isPresented: $isARPresented) {
            WordFragmentARSourceView()
        }
        .onAppear {
            if opensAROnAppear {
                isARPresented = true
            }
        }
    }

    private var categoryFilter: some View {
        HStack(spacing: 12) {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .font(.title3)
                .foregroundStyle(.button)

            VStack(alignment: .leading, spacing: 2) {
                Text("カテゴリー")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("タップして表示を切り替え")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Menu {
                ForEach(MemoCategory.allCases) { category in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedCategory = category
                        }
                    } label: {
                        Label(
                            "\(category.rawValue)（\(categoryCount(for: category))）",
                            systemImage: selectedCategory == category ? "checkmark" : category.icon
                        )
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: selectedCategory.icon)
                    Text(selectedCategory.rawValue)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.bold))
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.button)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.button.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("カテゴリーを切り替え")
            .accessibilityValue(selectedCategory.rawValue)
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func categoryCount(for category: MemoCategory) -> Int {
        guard category != .all else { return memos.count }
        return memos.filter { MemoCategory.category(for: $0.content) == category }.count
    }
    
    private func addMemo() {
        let newMemo = Memo(title: "", content: "")
        modelContext.insert(newMemo)
        try? modelContext.save()
        inputTitle = ""
        inputContent = ""
        withAnimation { selectedMemo = newMemo }
    }
    
    // 保存処理
    private func saveAction(memo: Memo) {
        memo.title = inputTitle
        memo.content = inputContent
        try? modelContext.save()
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        withAnimation { selectedMemo = nil }
    }
    
    // 削除処理
    private func deleteMemo(_ memo: Memo) {
        withAnimation {
            modelContext.delete(memo)
            try? modelContext.save() // 削除後も即座にディスクへ反映
        }
    }
}

// --- 表紙のパーツ ---
struct BookCoverView: View {
    let memo: Memo
    var animation: Namespace.ID

    private var category: MemoCategory {
        MemoCategory.category(for: memo.content)
    }

    private var fragmentRarity: WordRarity? {
        guard category == .wordFragment else { return nil }
        guard let line = memo.content.split(separator: "\n").first(where: { $0.hasPrefix("レア度:") }) else {
            return nil
        }

        let rawValue = String(line.dropFirst("レア度:".count))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return WordRarity(rawValue: rawValue)
    }

    private var categoryIcon: String {
        category.icon
    }

    private var accentColor: Color {
        category.accentColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(category.rawValue, systemImage: categoryIcon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor)

                if let fragmentRarity {
                    Text(fragmentRarity.rawValue)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(fragmentRarity.color)
                }

                Spacer()

                Image(systemName: "bookmark.fill")
                    .font(.caption)
                    .foregroundStyle(accentColor.opacity(0.7))
            }

            Text(memo.title.isEmpty ? "無題" : memo.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(3)

            Spacer(minLength: 0)

            HStack {
                Text(memo.date, format: .dateTime.month(.defaultDigits).day())
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentColor)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 156, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.systemBackground))
            .matchedGeometryEffect(id: memo.id, in: animation))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(accentColor.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: accentColor.opacity(0.12), radius: 12, y: 6)
    }
}
// --- プレビュー ---
#Preview {
    MemoView()
        .modelContainer(for: Memo.self, inMemory: true)
}
