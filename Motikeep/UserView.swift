import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import SwiftData

struct UserView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \UserProfile.updatedAt, order: .reverse) private var profiles: [UserProfile]

    @State private var selectedIcon = AnonymousProfileIcon.defaultEmoji
    @State private var showIconPicker = false
    @State private var showLogoutAlert = false
    @State private var showLoginSheet = false
    @State private var showEditUsernameSheet = false
    @State private var showDeleteAccountAlert = false
    @State private var showFinalDeleteConfirm = false
    @State private var isDeletingAccount = false
    @State private var deleteErrorMessage = ""
    @State private var showBlockedUsersSheet = false
    @State private var showWordboxSheet = false
    @State private var showTodoHistorySheet = false
    @State private var isLoggedIn = false
    @State private var userEmail = ""
    @State private var username = ""

    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // 写真を受け付けず、個人を特定しうる画像を公開しない。
                VStack(spacing: 12) {
                    Button {
                        showIconPicker = true
                    } label: {
                        if selectedIcon.isEmpty {
                            Image(systemName: "person.fill")
                                .font(.system(size: 50))
                                .foregroundStyle(.gray)
                                .frame(width: 120, height: 120)
                                .background(Color.gray.opacity(0.15), in: Circle())
                        } else {
                            Text(selectedIcon)
                                .font(.system(size: 64))
                                .frame(width: 120, height: 120)
                                .background(Color.gray.opacity(0.15), in: Circle())
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(!isLoggedIn)

                    if isLoggedIn {
                        Text("アイコンをタップして変更")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                // ユーザー情報
                VStack(spacing: 8) {
                    if isLoggedIn {
                        Text(username.isEmpty ? "ユーザー" : username)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(userEmail)
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("ログイン中")
                            .font(.caption)
                            .foregroundColor(.green)
                    } else {
                        Text("未ログイン")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.top, 10)
                
                Divider()
                    .padding(.horizontal)
                
                // メニュー
                VStack(spacing: 15) {
                    Button {
                        showWordboxSheet = true
                    } label: {
                        HStack {
                            Image(systemName: "character.book.closed")
                            Text("Wordbox")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .foregroundColor(.button)
                        .padding()
                        .background(Color.button.opacity(0.1))
                        .cornerRadius(10)
                    }
                    .padding(.horizontal)

                    Button {
                        showTodoHistorySheet = true
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("Todo履歴")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .foregroundColor(.button)
                        .padding()
                        .background(Color.button.opacity(0.1))
                        .cornerRadius(10)
                    }
                    .padding(.horizontal)

                    if isLoggedIn {
                        // ユーザー名編集ボタン
                        Button(action: {
                            showEditUsernameSheet = true
                        }) {
                            HStack {
                                Image(systemName: "pencil")
                                Text("ユーザー名を編集")
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .foregroundColor(.button)
                            .padding()
                            .background(Color.button.opacity(0.1))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        
                        // ブロックリストボタン
                        Button(action: {
                            showBlockedUsersSheet = true
                        }) {
                            HStack {
                                Image(systemName: "hand.raised.fill")
                                Text("ブロックリスト")
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .foregroundColor(.button)
                            .padding()
                            .background(Color.button.opacity(0.1))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        
                        // ログアウトボタン
                        Button(action: {
                            showLogoutAlert = true
                        }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("ログアウト")
                                Spacer()
                            }
                            .foregroundColor(.red)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        
                        // アカウント削除ボタン
                        Button(action: {
                            showDeleteAccountAlert = true
                        }) {
                            HStack {
                                Image(systemName: "trash.circle")
                                Text("アカウントを削除")
                                Spacer()
                            }
                            .foregroundColor(.red)
                            .padding()
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        .disabled(isDeletingAccount)
                    } else {
                        // ログインボタン
                        Button(action: {
                            showLoginSheet = true
                        }) {
                            HStack {
                                Image(systemName: "person.circle")
                                Text("ログイン")
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .foregroundColor(.button)
                            .padding()
                            .background(Color.button.opacity(0.1))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                    }
                }
                
                Spacer()
            }
            .padding(.top, 20)
            .navigationTitle("ユーザー")
            .onAppear {
                checkLoginStatus()
                removeLegacyProfileImages()
            }
            // ログアウト確認アラート
            .alert("ログアウトしますか？", isPresented: $showLogoutAlert) {
                Button("キャンセル", role: .cancel) { }
                Button("ログアウト", role: .destructive) {
                    logout()
                }
            }
            // ログイン画面シート
            .sheet(isPresented: $showLoginSheet) {
                LoginView()
            }
            // ユーザー名編集シート
            .sheet(isPresented: $showEditUsernameSheet) {
                EditUsernameView(currentUsername: username) { newUsername in
                    username = newUsername
                }
            }
            // ブロックリスト表示シート
            .sheet(isPresented: $showBlockedUsersSheet) {
                BlockedUsersView()
            }
            .sheet(isPresented: $showWordboxSheet) {
                MemoView()
            }
            .sheet(isPresented: $showTodoHistorySheet) {
                NavigationStack {
                    TodoHistoryView()
                }
            }
            .sheet(isPresented: $showIconPicker) {
                NavigationStack {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                        ForEach(AnonymousProfileIcon.choices, id: \.self) { icon in
                            Button {
                                saveProfileIcon(icon)
                                showIconPicker = false
                            } label: {
                                Text(icon.isEmpty ? "なし" : icon)
                                    .font(icon.isEmpty ? .subheadline : .title)
                                    .frame(width: 56, height: 56)
                                    .background(
                                        selectedIcon == icon ? Color.button.opacity(0.2) : Color.gray.opacity(0.1),
                                        in: Circle()
                                    )
                                    .overlay {
                                        Circle()
                                            .stroke(selectedIcon == icon ? Color.button : .clear, lineWidth: 2)
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                    .navigationTitle("アイコンを選択")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("閉じる") {
                                showIconPicker = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            // アカウント削除確認アラート（1回目）
            .alert("アカウント削除の確認", isPresented: $showDeleteAccountAlert) {
                Button("キャンセル", role: .cancel) { }
                Button("削除する", role: .destructive) {
                    showFinalDeleteConfirm = true
                }
            } message: {
                Text("アカウントを削除すると、すべてのデータが削除され、復元できません。本当に削除しますか？")
            }
            // アカウント削除最終確認アラート（2回目）
            .alert("最終確認", isPresented: $showFinalDeleteConfirm) {
                Button("キャンセル", role: .cancel) { }
                Button("完全に削除", role: .destructive) {
                    deleteAccount()
                }
            } message: {
                Text("この操作は取り消せません。アカウントとすべての投稿データが完全に削除されます。")
            }
            // 削除エラーアラート
            .alert("削除エラー", isPresented: .constant(!deleteErrorMessage.isEmpty)) {
                Button("OK") {
                    deleteErrorMessage = ""
                }
            } message: {
                Text(deleteErrorMessage)
            }
        }
    }
    
    /// ログイン状態を確認してユーザー情報を取得
    func checkLoginStatus() {
        if let user = Auth.auth().currentUser {
            isLoggedIn = true
            userEmail = user.email ?? ""
            
            // Firestoreからユーザー名を取得
            let db = Firestore.firestore()
            db.collection("users").document(user.uid).getDocument { document, error in
                if let document = document, document.exists {
                    let data = document.data()
                    username = data?["username"] as? String ?? "ユーザー"
                    selectedIcon = AnonymousProfileIcon.sanitized(data?["userIconEmoji"] as? String)
                } else {
                    username = "ユーザー"
                    selectedIcon = AnonymousProfileIcon.defaultEmoji
                }
            }
        } else {
            isLoggedIn = false
            userEmail = ""
            username = ""
            selectedIcon = AnonymousProfileIcon.defaultEmoji
        }
    }
    
    /// ログアウト処理
    func logout() {
        do {
            try Auth.auth().signOut()
            isLoggedIn = false
            userEmail = ""
            username = ""
            selectedIcon = AnonymousProfileIcon.defaultEmoji
            print("ログアウト成功")
        } catch {
            print("ログアウト失敗: \(error.localizedDescription)")
        }
    }
    
    /// 固定候補の絵文字を Firestore に保存し、投稿時にも同じアイコンを使用する
    private func saveProfileIcon(_ icon: String) {
        guard let userId = Auth.auth().currentUser?.uid,
              AnonymousProfileIcon.choices.contains(icon) else { return }

        let previousIcon = selectedIcon
        selectedIcon = icon
        Firestore.firestore().collection("users").document(userId).setData([
            "userIconEmoji": icon,
            "updatedAt": Timestamp(date: Date())
        ], merge: true) { error in
            if let error {
                selectedIcon = previousIcon
                print("アイコン保存エラー: \(error.localizedDescription)")
            }
        }
    }

    /// 以前の写真アイコンを端末に残さず、絵文字だけをアイコンとして扱う。
    private func removeLegacyProfileImages() {
        let profilesWithImage = profiles.filter { $0.profileImageData != nil }
        guard !profilesWithImage.isEmpty else { return }

        profilesWithImage.forEach {
            $0.profileImageData = nil
            $0.updatedAt = Date()
        }

        do {
            try modelContext.save()
        } catch {
            print("以前のプロフィール画像の削除に失敗しました: \(error.localizedDescription)")
        }
    }
    
    /// アカウント削除処理
    func deleteAccount() {
        guard let user = Auth.auth().currentUser else {
            deleteErrorMessage = "ユーザー情報を取得できませんでした"
            return
        }
        
        let userId = user.uid
        isDeletingAccount = true
        deleteErrorMessage = ""
        
        let db = Firestore.firestore()
        
        // 削除処理を順次実行
        // 1. ユーザーの投稿（悩み）を削除
        db.collection("nayami")
            .whereField("userId", isEqualTo: userId)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("投稿データの取得エラー: \(error.localizedDescription)")
                }
                
                // 各投稿とそのサブコレクション（返信）を削除
                let documents = snapshot?.documents ?? []
                let group = DispatchGroup()
                
                for document in documents {
                    group.enter()
                    // 返信を削除
                    db.collection("nayami").document(document.documentID)
                        .collection("replies").getDocuments { repliesSnapshot, _ in
                            for reply in repliesSnapshot?.documents ?? [] {
                                reply.reference.delete()
                            }
                            // 投稿本体を削除
                            document.reference.delete()
                            group.leave()
                        }
                }
                
                group.notify(queue: .main) {
                    // 2. Firestoreのユーザー情報を削除
                    db.collection("users").document(userId).delete { error in
                        if let error = error {
                            print("ユーザー情報の削除エラー: \(error.localizedDescription)")
                        }
                        
                        // 3. Firebase Authenticationからユーザーを削除
                        user.delete { error in
                            self.isDeletingAccount = false
                            
                            if let error = error as NSError? {
                                print("アカウント削除エラー: \(error.localizedDescription)")
                                
                                // 再認証が必要な場合
                                if let errorCode = AuthErrorCode(rawValue: error.code),
                                   errorCode == .requiresRecentLogin {
                                    self.deleteErrorMessage = "セキュリティのため、再度ログインしてから削除してください"
                                } else {
                                    self.deleteErrorMessage = "アカウントの削除に失敗しました: \(error.localizedDescription)"
                                }
                            } else {
                                // 削除成功
                                print("アカウントが正常に削除されました")
                                self.isLoggedIn = false
                                self.userEmail = ""
                                self.username = ""
                            }
                        }
                    }
                }
            }
    }
}

// ユーザー名編集画面
struct EditUsernameView: View {
    @State private var newUsername: String
    var onSave: (String) -> Void
    
    @State private var isSaving = false
    @State private var errorMessage = ""
    @Environment(\.dismiss) var dismiss
    
    init(currentUsername: String, onSave: @escaping (String) -> Void) {
        _newUsername = State(initialValue: currentUsername)
        self.onSave = onSave
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("ユーザー名", text: $newUsername)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
                
                Spacer()
            }
            .padding(.top, 20)
            .navigationTitle("ユーザー名編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveUsername()
                    }
                    .disabled(isSaving || newUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    /// ユーザー名を保存
    func saveUsername() {
        guard let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "ログイン状態を確認できません"
            return
        }
        
        let trimmed = newUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "ユーザー名を入力してください"
            return
        }
        
        isSaving = true
        errorMessage = ""
        
        let db = Firestore.firestore()
        // setDataでmerge: trueを使うことで、ドキュメントがなくても作成される
        db.collection("users").document(userId).setData([
            "username": trimmed,
            "updatedAt": Timestamp(date: Date())
        ], merge: true) { error in
            isSaving = false
            
            if let error = error {
                print("ユーザー名保存エラー: \(error.localizedDescription)")
                errorMessage = "保存に失敗しました: \(error.localizedDescription)"
            } else {
                print("ユーザー名を保存しました: \(trimmed)")
                onSave(trimmed)
                dismiss()
            }
        }
    }
}

#Preview {
    UserView()
}
