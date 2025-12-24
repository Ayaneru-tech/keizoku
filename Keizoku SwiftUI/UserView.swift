import SwiftUI
import PhotosUI
import FirebaseAuth
import FirebaseFirestore

struct UserView: View {
    @State private var selectedImage: Image? = nil
    @State private var selectedItem: PhotosPickerItem?
    @State private var showLogoutAlert = false
    @State private var showLoginSheet = false
    @State private var showEditUsernameSheet = false
    @State private var isLoggedIn = false
    @State private var userEmail = ""
    @State private var username = ""

    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // プロフィール画像
                if let displayImage = selectedImage {
                    displayImage
                        .resizable()
                        .scaledToFill()
                        .frame(width: 120, height: 120)
                        .clipShape(Circle())
                        .overlay {
                            PhotosPicker(selection: $selectedItem,
                                         matching: .images,
                                         photoLibrary: .shared()) {
                                Image(systemName: "pencil.circle.fill")
                                    .symbolRenderingMode(.multicolor)
                                    .font(.system(size: 30))
                                    .foregroundColor(.accentColor)
                            }
                            .buttonStyle(.borderless)
                        }
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 120, height: 120)
                        .overlay {
                            Image(systemName: "person.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.gray)
                        }
                        .overlay {
                            PhotosPicker(selection: $selectedItem,
                                         matching: .images,
                                         photoLibrary: .shared()) {
                                Image(systemName: "pencil.circle.fill")
                                    .symbolRenderingMode(.multicolor)
                                    .font(.system(size: 30))
                                    .foregroundColor(.accentColor)
                            }
                            .buttonStyle(.borderless)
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
            }
            .onChange(of: selectedItem) { _ in
                loadImage()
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
                    username = document.data()?["username"] as? String ?? "ユーザー"
                } else {
                    username = "ユーザー"
                }
            }
        } else {
            isLoggedIn = false
            userEmail = ""
            username = ""
        }
    }
    
    /// ログアウト処理
    func logout() {
        do {
            try Auth.auth().signOut()
            isLoggedIn = false
            userEmail = ""
            username = ""
            print("ログアウト成功")
        } catch {
            print("ログアウト失敗: \(error.localizedDescription)")
        }
    }
    
    /// 画像を読み込み
    func loadImage() {
        guard let item = selectedItem else { return }
        item.loadTransferable(type: Data.self) { result in
            switch result {
            case .success(let data):
                if let data = data, let uiImage = UIImage(data: data) {
                    selectedImage = Image(uiImage: uiImage)
                }
            case .failure(let error):
                print("画像の読み込みに失敗しました: \(error.localizedDescription)")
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
