//
//  MynayamiView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct Mynayami: Identifiable {
    let id: String
    let text: String
    let userId: String  // 投稿者のユーザーID
    let username: String  // 投稿者のユーザー名
    let userIconUrl: String?  // 投稿者のアイコンURL
    var replies: [NayamiReply] = []
    let createdAt: Date
    
    /// Firestoreドキュメントから変換
    init(id: String, data: [String: Any]) {
        self.id = id
        self.text = data["text"] as? String ?? ""
        self.userId = data["userId"] as? String ?? ""
        self.username = data["username"] as? String ?? "匿名"
        self.userIconUrl = data["userIconUrl"] as? String
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.replies = []
    }
    
    /// 新規作成用
    init(id: String, text: String, userId: String, username: String, userIconUrl: String?, createdAt: Date) {
        self.id = id
        self.text = text
        self.userId = userId
        self.username = username
        self.userIconUrl = userIconUrl
        self.createdAt = createdAt
        self.replies = []
    }
    
    /// 自分の投稿かどうかを判定
    var isMyPost: Bool {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return false }
        return userId == currentUserId
    }
}

struct NayamiReply: Identifiable {
    let id: String
    let text: String
    let createdAt: Date
    
    // Firestoreドキュメントから変換
    init(id: String, data: [String: Any]) {
        self.id = id
        self.text = data["text"] as? String ?? ""
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
    
    // 新規作成用
    init(id: String, text: String, createdAt: Date) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
    }
}

/// 悩み投稿のViewModel - Firestoreとの通信を管理
class NayamiViewModel: ObservableObject {
    @Published var nayamiList: [Mynayami] = []
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    /// ログイン中かどうか
    var isLoggedIn: Bool {
        return Auth.auth().currentUser != nil
    }
    
    /// 現在のユーザーID
    var currentUserId: String? {
        return Auth.auth().currentUser?.uid
    }
    
    init() {
        fetchNayamiList()
    }
    
    deinit {
        listener?.remove()
    }
    
    /// Firestoreから悩み一覧をリアルタイム取得
    func fetchNayamiList() {
        listener = db.collection("nayami")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("悩み一覧の取得に失敗: \(error.localizedDescription)")
                    self?.errorMessage = "データの取得に失敗しました"
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                self?.nayamiList = documents.map { doc in
                    Mynayami(id: doc.documentID, data: doc.data())
                }
                
                // 各悩みの返信を取得
                for (index, nayami) in (self?.nayamiList ?? []).enumerated() {
                    self?.fetchReplies(for: nayami.id, at: index)
                }
            }
    }
    
    /// 指定した悩みの返信一覧を取得
    private func fetchReplies(for nayamiID: String, at index: Int) {
        db.collection("nayami").document(nayamiID).collection("replies")
            .order(by: "createdAt", descending: false)
            .getDocuments { [weak self] snapshot, error in
                if let error = error {
                    print("返信の取得に失敗: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                let replies = documents.map { doc in
                    NayamiReply(id: doc.documentID, data: doc.data())
                }
                
                DispatchQueue.main.async {
                    if index < (self?.nayamiList.count ?? 0) {
                        self?.nayamiList[index].replies = replies
                    }
                }
            }
    }
    
    /// 新しい悩みをFirestoreに追加
    func addNayami(_ text: String) {
        // ログインしていない場合はエラー
        guard let userId = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ログインが必要です"
            return
        }
        
        // Firestoreからユーザー情報を取得して投稿
        db.collection("users").document(userId).getDocument { [weak self] document, error in
            guard let self = self else { return }
            
            var username = "匿名"
            var userIconUrl: String? = nil
            
            if let document = document, document.exists {
                let data = document.data()
                username = data?["username"] as? String ?? "匿名"
                userIconUrl = data?["userIconUrl"] as? String
            }
            
            let nayamiData: [String: Any] = [
                "text": text,
                "userId": userId,
                "username": username,
                "userIconUrl": userIconUrl as Any,
                "createdAt": Timestamp(date: Date())
            ]
            
            self.db.collection("nayami").addDocument(data: nayamiData) { error in
                if let error = error {
                    print("悩みの投稿に失敗: \(error.localizedDescription)")
                    self.errorMessage = "投稿に失敗しました"
                }
            }
        }
    }
    
    /// 指定IDの悩みをFirestoreから削除
    func deleteNayami(by id: String) {
        db.collection("nayami").document(id).delete { [weak self] error in
            if let error = error {
                print("悩みの削除に失敗: \(error.localizedDescription)")
                self?.errorMessage = "削除に失敗しました"
            }
        }
    }
    
    /// 指定した悩みに返信を追加
    func addReply(_ replyText: String, to nayamiID: String) {
        let data: [String: Any] = [
            "text": replyText,
            "createdAt": Timestamp(date: Date())
        ]
        
        db.collection("nayami").document(nayamiID).collection("replies")
            .addDocument(data: data) { [weak self] error in
                if let error = error {
                    print("返信の投稿に失敗: \(error.localizedDescription)")
                    self?.errorMessage = "返信に失敗しました"
                } else {
                    // 返信追加後にリストを更新
                    if let index = self?.nayamiList.firstIndex(where: { $0.id == nayamiID }) {
                        self?.fetchReplies(for: nayamiID, at: index)
                    }
                }
            }
    }
}

struct Nayami: View {
    @StateObject private var viewModel = NayamiViewModel()
    @State private var newComment: String = ""
    
    @State private var showConfirmPostAlert = false
    @State private var showConfirmDeleteNayamiAlert = false
    @State private var showLoginRequiredAlert = false
    @State private var nayamiIDToDelete: String?
    
    var body: some View {
        NavigationView {
            VStack {
                // 投稿入力欄
                HStack {
                    TextField("悩みを入力してください", text: $newComment)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Button("投稿") {
                        // ログインチェック
                        if !viewModel.isLoggedIn {
                            showLoginRequiredAlert = true
                            return
                        }
                        
                        let trimmed = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            return
                        }
                        showConfirmPostAlert = true
                    }
                    .foregroundColor(.button)
                }
                .padding()
                
                // 悩み一覧（X風UI）
                List {
                    ForEach(viewModel.nayamiList) { nayami in
                        NavigationLink(destination: NayamiDetailView(nayamiID: nayami.id, NayamiviewModel: viewModel)) {
                            HStack(alignment: .top, spacing: 12) {
                                // プロフィールアイコン
                                Circle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 40, height: 40)
                                    .overlay {
                                        Image(systemName: "person.fill")
                                            .foregroundColor(.gray)
                                    }
                                
                                // 投稿内容
                                VStack(alignment: .leading, spacing: 4) {
                                    // ユーザー名と日時
                                    HStack(spacing: 8) {
                                        Text(nayami.username)
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                        
                                        // 自分の投稿にはバッジ
                                        if nayami.isMyPost {
                                            Text("自分")
                                                .font(.caption2)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.button.opacity(0.2))
                                                .foregroundColor(.button)
                                                .cornerRadius(4)
                                        }
                                        
                                        Spacer()
                                        
                                        Text(formatRelativeTime(nayami.createdAt))
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                        
                                        // メニューボタン（自分の投稿のみ）
                                        if nayami.isMyPost {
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
                                            }
                                        }
                                    }
                                    
                                    // 投稿本文
                                    Text(nayami.text)
                                        .font(.body)
                                        .fixedSize(horizontal: false, vertical: true)
                                    
                                    // 返信数
                                    if !nayami.replies.isEmpty {
                                        HStack(spacing: 4) {
                                            Image(systemName: "bubble.left")
                                                .font(.caption)
                                            Text("\(nayami.replies.count)")
                                                .font(.caption)
                                        }
                                        .foregroundColor(.gray)
                                        .padding(.top, 4)
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    }
                }
                .listStyle(.plain)
                .navigationTitle("みんなの悩み")
            }
            // ログイン必要アラート
            .alert("ログインが必要です", isPresented: $showLoginRequiredAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("悩みを投稿するにはログインしてください")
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
}
struct Mynayami_Previews: PreviewProvider {
    static var previews: some View {
        Nayami()
    }
}

/// 日付を「yy/MM/dd HH:mm」形式でフォーマット
private func formatDate(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .short
    formatter.locale = Locale(identifier: "ja_JP")
    return formatter.string(from: date)
}

/// 相対時間を表示（「〇分前」など）
private func formatRelativeTime(_ date: Date) -> String {
    let now = Date()
    let interval = now.timeIntervalSince(date)
    
    if interval < 60 {
        return "たった今"
    } else if interval < 3600 {
        let minutes = Int(interval / 60)
        return "\(minutes)分前"
    } else if interval < 86400 {
        let hours = Int(interval / 3600)
        return "\(hours)時間前"
    } else if interval < 604800 {
        let days = Int(interval / 86400)
        return "\(days)日前"
    } else {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
}

// 悩み詳細画面（返信表示・追加）
struct NayamiDetailView: View {
    let nayamiID: String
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
        .toolbar {
            // 自分の投稿の場合のみ削除ボタンを表示
            if nayami?.isMyPost == true {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showConfirmDeleteAlert = true
                    }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                }
            }
        }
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
    
    /// 日付を「yy/MM/dd HH:mm」形式でフォーマット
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
