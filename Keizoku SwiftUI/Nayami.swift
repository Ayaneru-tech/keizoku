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
    @State private var comments: [NayamiReply] = []
    @State private var newComment: String = ""
    
    @State private var showConfirmPostAlert = false
    @State private var showConfirmDeleteAlert = false
    @State private var indexSetToDelete: IndexSet?
    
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
                    showConfirmDeleteAlert = true
                })
            }
            // 悩み一覧
            List {
                ForEach(viewModel.nayamiList) { nayami in
                    HStack(spacing: 0) {
                        NavigationLink(destination: NayamiDetailView(nayamiID: nayami.id, viewModel: viewModel)) {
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
                                nayamiToDelete = nayami.id
                                showConfirmDeleteAlert = true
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
        }
        .navigationTitle("マイ悩み")
        
    }
    
    
        .frame(width: nil)
    

        // 投稿確認アラート
        .alert("投稿しますか？", isPresented: $showConfirmPostAlert) {
            Button("キャンセル", role: .cancel) { }
            Button("OK") {
                let trimmed = Nayami.trimmingCharacters(in: .whitespacesAndNewlines)
            Nayami.addNayami(trimmed)
                Nayami = ""
            }
        }
        // 削除確認アラート
        .alert("本当に削除しますか？", isPresented: $showConfirmDeleteAlert, presenting: indexSetToDelete) { indexSet in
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
    }
}

struct Mynayami_Previews: PreviewProvider {
    static var previews: some View {
        Nayami()
    }
}


#Preview {
    Spacer()
    Nayami()
}
