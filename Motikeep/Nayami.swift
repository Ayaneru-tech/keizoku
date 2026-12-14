//
//  MynayamiView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI
import UIKit
import FirebaseFirestore
import FirebaseAuth

/// 報告理由の種類
enum ReportReason: String, CaseIterable {
    case harassment = "誹謗中傷・嫌がらせ"
    case spam = "スパム・迷惑行為"
    case inappropriate = "不適切な内容"
    case privacy = "個人情報の侵害"
    case violence = "暴力的な表現"
    case other = "その他"
    
    var description: String {
        return self.rawValue
    }
}

/// 投稿報告シート用（.sheet(item:) で確実に内容を表示するため）
struct ReportNayamiItem: Identifiable {
    let nayamiID: String
    var id: String { nayamiID }
}

/// 返信報告シート用
struct ReportReplyItem: Identifiable {
    let replyID: String
    var id: String { replyID }
}

struct Mynayami: Identifiable {
    let id: String
    let text: String
    let userId: String  // 投稿者のユーザーID
    let username: String  // 投稿者のユーザー名
    let userIconEmoji: String  // 投稿者が選択した匿名アイコン
    var replies: [NayamiReply] = []
    let createdAt: Date
    
    /// Firestoreドキュメントから変換
    init(id: String, data: [String: Any]) {
        self.id = id
        self.text = data["text"] as? String ?? ""
        self.userId = data["userId"] as? String ?? ""
        self.username = data["username"] as? String ?? "匿名"
        self.userIconEmoji = AnonymousProfileIcon.sanitized(data["userIconEmoji"] as? String)
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.replies = []
    }
    
    /// 新規作成用
    init(id: String, text: String, userId: String, username: String, userIconEmoji: String, createdAt: Date) {
        self.id = id
        self.text = text
        self.userId = userId
        self.username = username
        self.userIconEmoji = AnonymousProfileIcon.sanitized(userIconEmoji)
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
    let userId: String
    let createdAt: Date
    
    // Firestoreドキュメントから変換
    init(id: String, data: [String: Any]) {
        self.id = id
        self.text = data["text"] as? String ?? ""
        self.userId = data["userId"] as? String ?? ""
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
    
    // 新規作成用
    init(id: String, text: String, userId: String, createdAt: Date) {
        self.id = id
        self.text = text
        self.userId = userId
        self.createdAt = createdAt
    }

    var isMyReply: Bool {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return false }
        return userId == currentUserId
    }
}

/// 悩み投稿のViewModel - Firestoreとの通信を管理
class NayamiViewModel: ObservableObject {
    @Published var nayamiList: [Mynayami] = []
    @Published var errorMessage: String?
    @Published var blockErrorMessage: String?
    @Published var blockedUserIds: Set<String> = []
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    private var blockListener: ListenerRegistration?
    private var replyListeners: [String: ListenerRegistration] = [:]
    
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
        fetchBlockedUsers()
    }
    
    deinit {
        listener?.remove()
        blockListener?.remove()
        replyListeners.values.forEach { $0.remove() }
    }
    
    /// Firestoreから悩み一覧をリアルタイム取得
    func fetchNayamiList() {
        listener?.remove()

        listener = db.collection("nayami")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("悩み一覧の取得に失敗: \(error.localizedDescription)")
                    self?.errorMessage = "データの取得に失敗しました"
                    return
                }
                
                guard let self, let documents = snapshot?.documents else { return }

                // ブロックしたユーザーの投稿を除外
                let repliesByNayamiID = Dictionary(
                    uniqueKeysWithValues: self.nayamiList.map { ($0.id, $0.replies) }
                )
                let allNayami = documents.map { doc in
                    var nayami = Mynayami(id: doc.documentID, data: doc.data())
                    nayami.replies = repliesByNayamiID[nayami.id] ?? []
                    return nayami
                }
                
                self.nayamiList = allNayami.filter { nayami in
                    !self.blockedUserIds.contains(nayami.userId)
                }
                
                let visibleNayamiIDs = Set(self.nayamiList.map(\.id))
                let removedNayamiIDs = self.replyListeners.keys.filter {
                    !visibleNayamiIDs.contains($0)
                }
                removedNayamiIDs.forEach { nayamiID in
                    self.replyListeners[nayamiID]?.remove()
                    self.replyListeners[nayamiID] = nil
                }

                for nayami in self.nayamiList {
                    self.observeReplies(for: nayami)
                }
            }
    }

    private func observeReplies(for nayami: Mynayami) {
        guard replyListeners[nayami.id] == nil else { return }

        replyListeners[nayami.id] = db.collection("nayami").document(nayami.id).collection("replies")
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("返信の取得に失敗: \(error.localizedDescription)")
                    return
                }
                
                guard let self, let documents = snapshot?.documents else { return }
                
                let replies = documents.map { doc in
                    NayamiReply(id: doc.documentID, data: doc.data())
                }

                if let index = self.nayamiList.firstIndex(where: { $0.id == nayami.id }) {
                    self.nayamiList[index].replies = replies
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
        
        // コンテンツフィルタリング
        let validation = ContentFilter.validateContent(text)
        if !validation.isValid {
            self.errorMessage = validation.reason ?? "不適切な内容が含まれています"
            return
        }
        
        // Firestoreからユーザー情報を取得して投稿
        db.collection("users").document(userId).getDocument { [weak self] document, error in
            guard let self = self else { return }
            
            var username = "匿名"
            var userIconEmoji = AnonymousProfileIcon.defaultEmoji
            
            if let document = document, document.exists {
                let data = document.data()
                username = data?["username"] as? String ?? "匿名"
                userIconEmoji = AnonymousProfileIcon.sanitized(data?["userIconEmoji"] as? String)
            }
            
            let nayamiData: [String: Any] = [
                "text": text,
                "userId": userId,
                "username": username,
                "userIconEmoji": userIconEmoji,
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
        guard let userId = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ログインが必要です"
            return
        }

        // コンテンツフィルタリング
        let validation = ContentFilter.validateContent(replyText)
        if !validation.isValid {
            self.errorMessage = validation.reason ?? "不適切な内容が含まれています"
            return
        }
        
        let data: [String: Any] = [
            "text": replyText,
            "userId": userId,
            "createdAt": Timestamp(date: Date())
        ]
        
        db.collection("nayami").document(nayamiID).collection("replies")
            .addDocument(data: data) { [weak self] error in
                if let error = error {
                    print("返信の投稿に失敗: \(error.localizedDescription)")
                    self?.errorMessage = "返信に失敗しました"
                }
            }
    }

    func deleteReply(nayamiID: String, reply: NayamiReply) {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            errorMessage = "ログインが必要です"
            return
        }

        guard reply.userId == currentUserId else {
            errorMessage = "自分の返信のみ削除できます"
            return
        }

        db.collection("nayami").document(nayamiID).collection("replies").document(reply.id)
            .delete { [weak self] error in
                if let error {
                    print("返信の削除に失敗: \(error.localizedDescription)")
                    self?.errorMessage = "返信の削除に失敗しました"
                }
            }
    }
    
    /// 悩み投稿を報告
    func reportNayami(nayamiID: String, reason: ReportReason, additionalInfo: String = "") {
        guard let reporterUserId = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ログインが必要です"
            return
        }
        
        let reportData: [String: Any] = [
            "contentType": "nayami",
            "contentId": nayamiID,
            "reporterUserId": reporterUserId,
            "reason": reason.rawValue,
            "additionalInfo": additionalInfo,
            "createdAt": Timestamp(date: Date()),
            "status": "pending" // pending, reviewed, resolved
        ]
        
        db.collection("reports").addDocument(data: reportData) { [weak self] error in
            if let error = error {
                print("報告の送信に失敗: \(error.localizedDescription)")
                self?.errorMessage = "報告の送信に失敗しました"
            } else {
                print("報告を送信しました")
            }
        }
    }
    
    /// 返信を報告
    func reportReply(nayamiID: String, replyID: String, reason: ReportReason, additionalInfo: String = "") {
        guard let reporterUserId = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ログインが必要です"
            return
        }
        
        let reportData: [String: Any] = [
            "contentType": "reply",
            "contentId": replyID,
            "parentNayamiId": nayamiID,
            "reporterUserId": reporterUserId,
            "reason": reason.rawValue,
            "additionalInfo": additionalInfo,
            "createdAt": Timestamp(date: Date()),
            "status": "pending"
        ]
        
        db.collection("reports").addDocument(data: reportData) { [weak self] error in
            if let error = error {
                print("報告の送信に失敗: \(error.localizedDescription)")
                self?.errorMessage = "報告の送信に失敗しました"
            } else {
                print("報告を送信しました")
            }
        }
    }
    
    /// ブロックしているユーザーのリストを取得
    func fetchBlockedUsers() {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            return
        }
        
        blockListener = db.collection("users").document(currentUserId)
            .collection("blockedUsers")
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("ブロックリストの取得に失敗: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                self?.blockedUserIds = Set(documents.map { $0.documentID })
                
                // ブロックリストが更新されたら投稿リストも更新
                self?.fetchNayamiList()
            }
    }
    
    /// ユーザーをブロック
    func blockUser(userId: String, username: String, completion: @escaping (Bool) -> Void) {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            DispatchQueue.main.async {
                self.blockErrorMessage = "ログインが必要です"
                completion(false)
            }
            return
        }
        
        // 自分自身はブロックできない
        if userId == currentUserId {
            DispatchQueue.main.async {
                self.blockErrorMessage = "自分自身をブロックすることはできません"
                completion(false)
            }
            return
        }
        
        let blockData: [String: Any] = [
            "blockedUserId": userId,
            "blockedUsername": username,
            "blockedAt": Timestamp(date: Date())
        ]
        
        print("ブロック処理開始: ユーザーID=\(userId), 現在のユーザー=\(currentUserId)")
        
        db.collection("users").document(currentUserId)
            .collection("blockedUsers").document(userId)
            .setData(blockData) { [weak self] error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("❌ ブロックに失敗: \(error.localizedDescription)")
                        self?.blockErrorMessage = "ブロックに失敗しました: \(error.localizedDescription)"
                        completion(false)
                    } else {
                        print("✅ ユーザーをブロックしました: \(username)")
                        // ブロックしたユーザーをセットに追加
                        self?.blockedUserIds.insert(userId)
                        // リストを即座に更新
                        self?.nayamiList.removeAll { $0.userId == userId }
                        completion(true)
                    }
                }
            }
    }
    
    /// ユーザーのブロックを解除
    func unblockUser(userId: String) {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            self.blockErrorMessage = "ログインが必要です"
            return
        }
        
        db.collection("users").document(currentUserId)
            .collection("blockedUsers").document(userId)
            .delete { [weak self] error in
                if let error = error {
                    print("ブロック解除に失敗: \(error.localizedDescription)")
                    self?.blockErrorMessage = "ブロック解除に失敗しました"
                } else {
                    print("ユーザーのブロックを解除しました")
                    // ブロック解除したユーザーをセットから削除
                    self?.blockedUserIds.remove(userId)
                    // リストを更新
                    self?.fetchNayamiList()
                }
            }
    }
    
    /// 指定ユーザーがブロック済みかチェック
    func isBlocked(userId: String) -> Bool {
        return blockedUserIds.contains(userId)
    }
}

struct Nayami: View {
    @StateObject private var viewModel = NayamiViewModel()
    @State private var newComment: String = ""
    
    @State private var showConfirmPostAlert = false
    @State private var showConfirmDeleteNayamiAlert = false
    @State private var showLoginRequiredAlert = false
    @State private var nayamiIDToDelete: String?
    /// 報告シート用（item が非 nil のときだけシート表示し、内容が確実に渡る）
    @State private var reportTargetNayami: ReportNayamiItem?
    @State private var showReportSuccessAlert = false
    @State private var showBlockConfirmAlert = false
    @State private var blockTargetUserId: String?
    @State private var blockTargetUsername: String?
    @State private var showBlockSuccessAlert = false
    
    var body: some View {
        NavigationStack{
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
                                if nayami.userIconEmoji.isEmpty {
                                    Image(systemName: "person.fill")
                                        .foregroundStyle(.gray)
                                        .frame(width: 40, height: 40)
                                        .background(Color.gray.opacity(0.15), in: Circle())
                                } else {
                                    Text(nayami.userIconEmoji)
                                        .font(.title2)
                                        .frame(width: 40, height: 40)
                                        .background(Color.gray.opacity(0.15), in: Circle())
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
                                        
                                        // メニューボタン
                                        Menu {
                                            // 自分の投稿の場合は削除ボタン
                                        if nayami.isMyPost {
                                                Button(role: .destructive) {
                                                    nayamiIDToDelete = nayami.id
                                                    showConfirmDeleteNayamiAlert = true
                                                } label: {
                                                    Label("削除", systemImage: "trash")
                                                }
                                            } else {
                                                // 他人の投稿の場合は報告とブロック
                                                Button {
                                                    reportTargetNayami = ReportNayamiItem(nayamiID: nayami.id)
                                                } label: {
                                                    Label("報告", systemImage: "exclamationmark.bubble")
                                                }
                                                
                                                Divider()
                                                
                                                Button(role: .destructive) {
                                                    blockTargetUserId = nayami.userId
                                                    blockTargetUsername = nayami.username
                                                    showBlockConfirmAlert = true
                                                } label: {
                                                    Label("ユーザーをブロック", systemImage: "hand.raised.fill")
                                                }
                                                }
                                            } label: {
                                                Image(systemName: "ellipsis")
                                                    .foregroundColor(.gray)
                                                    .frame(width: 44, height: 44)
                                                    .contentShape(Rectangle())
                                        }
                                        .accessibilityLabel("投稿メニュー")
                                        
                                        Text(formatRelativeTime(nayami.createdAt))
                                            .font(.caption)
                                            .foregroundColor(.gray)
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
                .navigationTitle("悩み広場")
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
            // 報告シート（item 指定で対象 ID を確実に渡す）
            .sheet(item: $reportTargetNayami, onDismiss: { reportTargetNayami = nil }) { item in
                ReportContentView(
                    contentType: "投稿",
                    onReport: { reason, additionalInfo in
                        viewModel.reportNayami(nayamiID: item.nayamiID, reason: reason, additionalInfo: additionalInfo)
                        showReportSuccessAlert = true
                    }
                )
            }
            // 報告完了アラート
            .alert("報告を送信しました", isPresented: $showReportSuccessAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("ご報告ありがとうございます。内容を確認し、24時間以内に適切な対応を行います。")
            }
            // コンテンツフィルタリングエラーアラート
            .alert("投稿できません", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            // ブロック確認アラート
            .alert("ユーザーをブロック", isPresented: $showBlockConfirmAlert) {
                Button("キャンセル", role: .cancel) {
                    blockTargetUserId = nil
                    blockTargetUsername = nil
                }
                Button("ブロックする", role: .destructive) {
                    if let userId = blockTargetUserId, let username = blockTargetUsername {
                        // エラーメッセージをクリア
                        viewModel.blockErrorMessage = nil
                        viewModel.blockUser(userId: userId, username: username) { success in
                            if success {
                                showBlockSuccessAlert = true
                            }
                        }
                        blockTargetUserId = nil
                        blockTargetUsername = nil
                    }
                }
            } message: {
                Text("\(blockTargetUsername ?? "このユーザー")をブロックしますか？ブロックすると、このユーザーの投稿が表示されなくなります。")
            }
            // ブロック成功アラート
            .alert("ブロックしました", isPresented: $showBlockSuccessAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("このユーザーの投稿は表示されなくなりました。")
            }
            // ブロックエラーアラート
            .alert("ブロックエラー", isPresented: .constant(viewModel.blockErrorMessage != nil)) {
                Button("OK") {
                    viewModel.blockErrorMessage = nil
                }
            } message: {
                Text(viewModel.blockErrorMessage ?? "")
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
    @Environment(\.modelContext) private var modelContext
    @State private var replyText: String = ""
    @State private var showConfirmReplyAlert = false
    @State private var showConfirmDeleteAlert = false
    @State private var replyToDelete: NayamiReply?
    @State private var reportTargetReply: ReportReplyItem?
    @State private var showReportSuccessAlert = false
    @State private var showSavedWordboxAlert = false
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
                
                HStack {
                    if let date = nayami?.createdAt {
                        Text(formatDate(date))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }

                    Spacer()

                    if let text = nayami?.text, !text.isEmpty {
                        Button {
                            saveToWordbox(text: text, source: "質問・相談")
                        } label: {
                            Label("カードに保存", systemImage: "rectangle.stack.badge.plus")
                                .font(.caption)
                        }
                    }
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
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 5) {
                                    SelectableReplyText(text: reply.text) { selectedText in
                                        saveToWordbox(text: selectedText, source: "返信")
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .accessibilityLabel(reply.text)
                                    .accessibilityHint("本文を長押しして範囲選択すると、編集メニューからWordboxに保存できます")
                                    Text(formatDate(reply.createdAt))
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                
                                Spacer()
                                
                                if reply.isMyReply {
                                    Button {
                                        replyToDelete = reply
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                    }
                                    .accessibilityLabel("返信を削除")
                                } else {
                                    Button {
                                        reportTargetReply = ReportReplyItem(replyID: reply.id)
                                    } label: {
                                        Image(systemName: "exclamationmark.bubble")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    .accessibilityLabel("返信を報告")
                                }
                            }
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
        .alert("Wordboxに保存しました", isPresented: $showSavedWordboxAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Wordboxにカードを追加しました")
        }
        .alert("この返信を削除しますか？", isPresented: Binding(
            get: { replyToDelete != nil },
            set: { isPresented in
                if !isPresented {
                    replyToDelete = nil
                }
            }
        )) {
            Button("キャンセル", role: .cancel) {
                replyToDelete = nil
            }
            Button("削除", role: .destructive) {
                if let replyToDelete {
                    NayamiviewModel.deleteReply(nayamiID: nayamiID, reply: replyToDelete)
                }
                replyToDelete = nil
            }
        }
        // 返信報告シート（item 指定で対象 ID を確実に渡す）
        .sheet(item: $reportTargetReply, onDismiss: { reportTargetReply = nil }) { item in
            ReportContentView(
                contentType: "返信",
                onReport: { reason, additionalInfo in
                    NayamiviewModel.reportReply(nayamiID: nayamiID, replyID: item.replyID, reason: reason, additionalInfo: additionalInfo)
                    showReportSuccessAlert = true
                }
            )
        }
        // 報告完了アラート
        .alert("報告を送信しました", isPresented: $showReportSuccessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("ご報告ありがとうございます。内容を確認し、24時間以内に適切な対応を行います。")
        }
        // コンテンツフィルタリングエラーアラート（返信用）
        .alert("投稿できません", isPresented: .constant(NayamiviewModel.errorMessage != nil)) {
            Button("OK") {
                NayamiviewModel.errorMessage = nil
            }
        } message: {
            Text(NayamiviewModel.errorMessage ?? "")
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

    private func saveToWordbox(text: String, source: String) {
        let normalizedText = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalizedText.isEmpty else { return }

        let titleText = normalizedText
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let title = titleText.count > 24
            ? String(titleText.prefix(24)) + "…"
            : titleText
        let memo = Memo(title: title, content: source + "\n\n" + normalizedText)
        modelContext.insert(memo)
        try? modelContext.save()
        showSavedWordboxAlert = true
    }
}

private struct SelectableReplyText: UIViewRepresentable {
    let text: String
    let onWordboxAdd: (String) -> Void

    func makeUIView(context: Context) -> WordboxTextView {
        let textView = WordboxTextView()
        textView.text = text
        textView.onWordboxAdd = onWordboxAdd
        textView.isEditable = false
        textView.isSelectable = true
        textView.isScrollEnabled = false
        textView.backgroundColor = .clear
        textView.textColor = .label
        textView.font = UIFont.preferredFont(forTextStyle: .body)
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        return textView
    }

    func updateUIView(_ uiView: WordboxTextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        uiView.onWordboxAdd = onWordboxAdd
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: WordboxTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0 else { return nil }
        return uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    }
}

private final class WordboxTextView: UITextView {
    var onWordboxAdd: ((String) -> Void)?

    override func editMenu(for textRange: UITextRange, suggestedActions: [UIMenuElement]) -> UIMenu? {
        guard
            let selectedText = text(in: textRange),
            !selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return UIMenu(children: suggestedActions)
        }

        let addAction = UIAction(
            title: "Wordboxに保存",
            image: UIImage(systemName: "rectangle.stack.badge.plus")
        ) { [weak self] _ in
            self?.onWordboxAdd?(selectedText)
        }

        return UIMenu(children: [addAction] + suggestedActions)
    }
}

// 報告理由選択画面
struct ReportContentView: View {
    let contentType: String // "投稿" or "返信"
    let onReport: (ReportReason, String) -> Void
    
    @State private var selectedReason: ReportReason = .harassment
    @State private var additionalInfo: String = ""
    @State private var showConfirmAlert = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("報告理由を選択してください")) {
                    Picker("理由", selection: $selectedReason) {
                        ForEach(ReportReason.allCases, id: \.self) { reason in
                            Text(reason.description).tag(reason)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section(header: Text("詳細情報（任意）")) {
                    TextEditor(text: $additionalInfo)
                        .frame(height: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                        )
                }
                
                Section {
                    Text("不適切なコンテンツを報告いただきありがとうございます。運営チームが内容を確認し、24時間以内に適切な対応を行います。")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            .navigationTitle("\(contentType)を報告")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("報告") {
                        showConfirmAlert = true
                    }
                    .foregroundColor(.red)
                }
            }
            .alert("報告の確認", isPresented: $showConfirmAlert) {
                Button("キャンセル", role: .cancel) { }
                Button("報告する", role: .destructive) {
                    onReport(selectedReason, additionalInfo)
                    dismiss()
                }
            } message: {
                Text("この\(contentType)を「\(selectedReason.description)」として報告しますか？")
            }
        }
    }
}

// ブロックリスト表示画面
struct BlockedUsersView: View {
    @StateObject private var viewModel = BlockedUsersViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.blockedUsers.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "hand.raised.slash")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("ブロック中のユーザーはいません")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                } else {
                    List {
                        ForEach(viewModel.blockedUsers, id: \.userId) { blockedUser in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(blockedUser.username)
                                        .font(.body)
                                    Text("ブロック日: \(formatDate(blockedUser.blockedAt))")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                
                                Spacer()
                                
                                Button("解除") {
                                    viewModel.unblockUser(userId: blockedUser.userId)
                                }
                                .foregroundColor(.button)
                            }
                        }
                    }
                }
            }
            .navigationTitle("ブロックリスト")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
}

// ブロックリスト用のデータモデル
struct BlockedUser {
    let userId: String
    let username: String
    let blockedAt: Date
}

// ブロックリスト用のViewModel
class BlockedUsersViewModel: ObservableObject {
    @Published var blockedUsers: [BlockedUser] = []
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    init() {
        fetchBlockedUsers()
    }
    
    deinit {
        listener?.remove()
    }
    
    func fetchBlockedUsers() {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            return
        }
        
        listener = db.collection("users").document(currentUserId)
            .collection("blockedUsers")
            .order(by: "blockedAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("ブロックリストの取得に失敗: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                self?.blockedUsers = documents.compactMap { doc in
                    let data = doc.data()
                    guard let username = data["blockedUsername"] as? String,
                          let timestamp = data["blockedAt"] as? Timestamp else {
                        return nil
                    }
                    return BlockedUser(
                        userId: doc.documentID,
                        username: username,
                        blockedAt: timestamp.dateValue()
                    )
                }
            }
    }
    
    func unblockUser(userId: String) {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            return
        }
        
        db.collection("users").document(currentUserId)
            .collection("blockedUsers").document(userId)
            .delete { error in
                if let error = error {
                    print("ブロック解除に失敗: \(error.localizedDescription)")
                } else {
                    print("ブロックを解除しました")
                }
            }
    }
}

#Preview {
    Spacer()
    Nayami()
}
