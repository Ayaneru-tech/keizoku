//
//  MynayamiView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI

struct MynayamiView: Identifiable {
    let id = UUID()
    let text: String
}

struct Mynayami: View {
    @State private var comments: [MynayamiView] = []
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
        }
        .frame(width: nil)
        // 投稿確認アラート
        .alert("投稿しますか？", isPresented: $showConfirmPostAlert) {
            Button("キャンセル", role: .cancel) { }
            Button("OK") {
                let trimmed = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                comments.append(MynayamiView(text: trimmed))
                newComment = ""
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
        Mynayami()
    }
}


#Preview {
    Spacer()
    Mynayami()
}
