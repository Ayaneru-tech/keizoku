//
//  ElsenayamiView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI

// コメントモデル（返信も持つ）
struct Comment: Identifiable {
    let id = UUID()
    let text: String
    var replies: [Reply] = []
}

struct Reply: Identifiable {
    let id = UUID()
    let text: String
}

class CommentsViewModel: ObservableObject {
    @Published var comments: [Comment] = [
        Comment(text: "はじめのコメントです")
    ]
    
    // コメントに返信を追加する関数
    func addReply(_ replyText: String, to commentID: UUID) {
        guard let index = comments.firstIndex(where: { $0.id == commentID }) else { return }
        comments[index].replies.append(Reply(text: replyText))
    }
}

struct CommentsListView: View {
    @StateObject private var viewModel = CommentsViewModel()
    
    var body: some View {
        NavigationView {
            List {
                ForEach(viewModel.comments) { comment in
                    NavigationLink(destination: ReplyView(commentID: comment.id, viewModel: viewModel)) {
                        VStack(alignment: .leading) {
                            Text(comment.text)
                                .font(.headline)
                            if !comment.replies.isEmpty {
                                Text("返信数: \(comment.replies.count)")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
            .navigationTitle("お悩み一覧")
        }
    }
}

struct ReplyView: View {
    let commentID: UUID
    @ObservedObject var viewModel: CommentsViewModel
    @State private var replyText: String = ""
    @State private var showConfirmAlert = false
    @Environment(\.presentationMode) var presentationMode
    
    // viewModel から常に最新のコメントを参照する
    private var comment: Comment? {
        viewModel.comments.first(where: { $0.id == commentID })
    }
    
    var body: some View {
        VStack {
            Text("お悩み:")
                .font(.headline)
                .padding(.top)
            
            Text(comment?.text ?? "")
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            
            Divider()
                .padding(.vertical)
            
            TextField("返信を入力", text: $replyText)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding(.horizontal)
            
            Button(action: {
                // アラートを表示（送信の最終確認）
                showConfirmAlert = true
            }) {
                Text("返信を送信")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.button : Color.button)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .disabled(replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .padding()
            
            Spacer()
            
            if let replies = comment?.replies, !replies.isEmpty {
                Text("返信一覧")
                    .font(.headline)
                List(replies) { reply in
                    Text(reply.text)
                }
                .frame(height: 200)
            }
        }
        .padding()
        .navigationTitle("返信")
        // 親ビュー（ここ）に alert を付ける（安定）
        .alert("確認", isPresented: $showConfirmAlert) {
            Button("送信") {
                let trimmed = replyText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                viewModel.addReply(trimmed, to: commentID)
                replyText = ""
                presentationMode.wrappedValue.dismiss()
            }
            Button("キャンセル", role: .cancel) { }
        } message: {
            Text("返信しますか？")
        }
    }
}

struct ElsenayamiView: View {
    var body: some View {
        CommentsListView()
    }
    
}

#Preview {
    ElsenayamiView()
    
}
