//
//  MemoAppView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/12/22.
//

import Foundation
import SwiftUI
import SwiftData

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
    
    @State private var inputTitle: String = ""
    @State private var inputContent: String = ""
    
    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    init(opensAROnAppear: Bool = false) {
        self.opensAROnAppear = opensAROnAppear
    }
    
    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(memos) { memo in
                            BookCoverView(memo: memo, animation: bookTransition)
                                .onTapGesture {
                                    inputTitle = memo.title
                                    inputContent = memo.content
                                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                        selectedMemo = memo
                                    }
                                }
                                // 【削除機能その1：長押しメニュー】
                                .contextMenu {
                                    Button(role: .destructive) {
                                        deleteMemo(memo)
                                    } label: {
                                        Label("この言葉を削除", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .padding()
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
                    if memos.isEmpty {
                        ContentUnavailableView("言葉がありません", systemImage: "character.book.closed", description: Text("右上の＋ボタンで新しい言葉を追加してください"))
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
    var body: some View {
        VStack(alignment: .leading) {
            Text(memo.title.isEmpty ? "無題" : memo.title)
            .font(.headline).foregroundColor(.white).padding()
            Spacer()
           // Rectangle().fill(.white).frame(width: 15)
        }
        .frame(height: 60).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.button)
            .matchedGeometryEffect(id: memo.id, in: animation))
        .shadow(radius: 3)
    }
}
// --- プレビュー ---
#Preview {
    MemoView()
        .modelContainer(for: Memo.self, inMemory: true)
}
