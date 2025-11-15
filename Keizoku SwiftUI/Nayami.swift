//
//  MynayamiView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI

struct Mynayami: Identifiable {
    let id = UUID()
    let text: String
    var replies: [NayamiReply] = []
    let createdAt: Date
}

struct NayamiReply: Identifiable{
    let id = UUID()
    let text: String
    let createdAt: Date
}

class NayamiViewModel: ObservableObject {
    @Published var nayamiList: [Mynayami] = []
    
    // 新しい悩みを追加
    func addNayami(_ text: String) {
        let NayamiReply = Mynayami(text: text, createdAt: Date())
        nayamiList.insert(NayamiReply, at: 0) // 新しい投稿を先頭に
    }
    
    // 悩みをIDで削除
    func deleteNayami(by id: UUID) {
        nayamiList.removeAll(where: { $0.id == id })
    }
    
    // 特定の悩みに返信を追加
    func addReply(_ replyText: String, to nayamiID: UUID) {
        guard let index = nayamiList.firstIndex(where: { $0.id == nayamiID }) else { return }
        let newReply = NayamiReply(text: replyText, createdAt: Date())
        nayamiList[index].replies.append(newReply)
    }
}

struct Nayami: View {
    @StateObject private var viewModel =
    NayamiViewModel()
    @State private var comments: [NayamiReply] = []
    @State private var newComment: String = ""
    
    @State private var showConfirmPostAlert = false
    @State private var showConfirmDeleteCommentAlert = false
    @State private var showConfirmDeleteNayamiAlert = false
    @State private var indexSetToDelete: IndexSet?
    @State private var nayamiIDToDelete: UUID?
    
    var body: some View {
        VStack {
            HStack {
                TextField("コメントを入力してください", text: $newComment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("投稿") {
                    let trimmed = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.isEmpty {
                        return
                    }
                    showConfirmPostAlert = true
                }
            }
            .padding()
            
            List {
                ForEach(comments) { comment in
                    Text(comment.text)
                }
                .onDelete(perform: { offsets in
                    indexSetToDelete = offsets
                    showConfirmDeleteCommentAlert = true
                })
            }
            
            // 悩み一覧
            List {
                ForEach(viewModel.nayamiList) { nayami in
                    HStack(spacing: 0) {
                        NavigationLink(destination: NayamiDetailView(nayamiID: nayami.id, NayamiviewModel: viewModel)) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(nayami.text)
                                    .font(.body)
                                
                                HStack {
                                    Text(formatDate(nayami.createdAt))
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    
                                    Spacer()
                                    
                                    if !nayami.replies.isEmpty {
                                        Label("\(nayami.replies.count)", systemImage: "bubble.left")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                    }
                                }
                            }
                            .padding(.vertical, 5)
                        }
                        
                        // メニューボタン
                        Menu {
                            Button(role: .destructive) {
                                nayamiIDToDelete = nayami.id
                                showConfirmDeleteNayamiAlert = true
                            } label: {
                                Label("削除", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .foregroundColor(.gray)
                                .padding(.leading, 8)
                        }
                    }
                }
            }
            
            .navigationTitle("マイ悩み")
            .frame(width: nil)
            
        }
        
        
        // 投稿確認アラート
        .alert("投稿しますか？", isPresented: $showConfirmPostAlert) {
            Button("キャンセル", role: .cancel) { }
            Button("OK") {
                let trimmed = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                viewModel.addNayami(trimmed)
                newComment = ""
            }
        }
        // コメント削除確認アラート
        .alert("本当に削除しますか？", isPresented: $showConfirmDeleteCommentAlert, presenting: indexSetToDelete) { indexSet in
            Button("キャンセル", role: .cancel) {
                indexSetToDelete = nil
            }
            Button("削除", role: .destructive) {
                if let offsets = indexSetToDelete {
                    comments.remove(atOffsets: offsets)
                    indexSetToDelete = nil
                }
            }
        }
        // 悩み削除確認アラート
        .alert("この悩みを削除しますか？", isPresented: $showConfirmDeleteNayamiAlert) {
            Button("キャンセル", role: .cancel) {
                nayamiIDToDelete = nil
            }
            Button("削除", role: .destructive) {
                if let id = nayamiIDToDelete {
                    viewModel.deleteNayami(by: id)
                    nayamiIDToDelete = nil
                }
            }
        }
    }
    
}
struct Mynayami_Previews: PreviewProvider {
    static var previews: some View {
        Nayami()
    }
}

// 日付フォーマット
private func formatDate(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .short
    formatter.locale = Locale(identifier: "ja_JP")
    return formatter.string(from: date)
}

// 悩み詳細画面（返信表示・追加）
struct NayamiDetailView: View {
    let nayamiID: UUID
    @ObservedObject var NayamiviewModel: NayamiViewModel
    @State private var replyText: String = ""
    @State private var showConfirmReplyAlert = false
    @State private var showConfirmDeleteAlert = false
    @Environment(\.presentationMode) var presentationMode
    
    // viewModelから最新の悩みを取得
    private var nayami: Mynayami? {
        NayamiviewModel.nayamiList.first(where: { $0.id == nayamiID })
    }
    
    var body: some View {
        VStack {
            // 元の悩み表示
            VStack(alignment: .leading, spacing: 8) {
                Text("悩み:")
                    .font(.headline)
                
                Text(nayami?.text ?? "")
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                
                if let date = nayami?.createdAt {
                    Text(formatDate(date))
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            .padding()
            
            Divider()
            
            // 返信入力エリア
            VStack(spacing: 10) {
                TextField("返信を入力", text: $replyText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                Button(action: {
                    showConfirmReplyAlert = true
                }) {
                    Text("返信を送信")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.gray : Color.button)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .disabled(replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.horizontal)
            }
            .padding(.vertical)
            
            // 返信一覧
            if let replies = nayami?.replies, !replies.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("返信一覧 (\(replies.count)件)")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    List(replies) { reply in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(reply.text)
                                .font(.body)
                            
                            Text(formatDate(reply.createdAt))
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 5)
                    }
                }
            } else {
                Spacer()
                Text("まだ返信がありません")
                    .foregroundColor(.gray)
                    .padding()
                Spacer()
            }
        }
        .navigationTitle("悩み詳細")
        .navigationBarItems(trailing: Button(action: {
            showConfirmDeleteAlert = true
        }) {
            Image(systemName: "trash")
                .foregroundColor(.red)
        })
        // 返信確認アラート
        .alert("確認", isPresented: $showConfirmReplyAlert) {
            Button("送信") {
                let trimmed = replyText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                NayamiviewModel.addReply(trimmed, to: nayamiID)
                replyText = ""
            }
            Button("キャンセル", role: .cancel) { }
        } message: {
            Text("返信を送信しますか？")
        }
        // 削除確認アラート
        .alert("この投稿を削除しますか？", isPresented: $showConfirmDeleteAlert) {
            Button("キャンセル", role: .cancel) { }
            Button("削除", role: .destructive) {
                NayamiviewModel.deleteNayami(by: nayamiID)
                presentationMode.wrappedValue.dismiss()
            }
        } message: {
            Text("削除すると返信も全て削除されます")
        }
    }
    
    // 日付フォーマット
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
}

#Preview {
    Spacer()
    Nayami()
}
