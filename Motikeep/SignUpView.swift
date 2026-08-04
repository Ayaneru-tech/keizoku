//
//  SignUpView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/11.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct SignUpView: View {
    @State private var username: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var errorMessage: String = ""
    @State private var isLoading: Bool = false
    @State private var showSuccessAlert: Bool = false
    @State private var agreedToTerms: Bool = false
    @State private var showTermsSheet: Bool = false
    
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
            NavigationView {
                ScrollView {
                    VStack(spacing: 20) {
                        
                        Text("新規登録")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .padding(.top, 30)
                        
                        // エラーメッセージ
                        if !errorMessage.isEmpty {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal)
                                .multilineTextAlignment(.center)
                        }
                        
                        VStack(spacing: 15) {
                            // ユーザー名
                            VStack(alignment: .leading, spacing: 5) {
                                Text("ユーザー名")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                TextField("ユーザー名", text: $username)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .autocapitalization(.none)
                            }
                            .padding(.horizontal)
                            
                            // メールアドレス
                            VStack(alignment: .leading, spacing: 5) {
                                Text("メールアドレス")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                TextField("メールアドレス", text: $email)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .autocapitalization(.none)
                                    .keyboardType(.emailAddress)
                            }
                            .padding(.horizontal)
                            
                            // パスワード
                            VStack(alignment: .leading, spacing: 5) {
                                Text("パスワード（6文字以上）")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                SecureField("パスワード", text: $password)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                            }
                            .padding(.horizontal)
                            
                            // パスワード確認
                            VStack(alignment: .leading, spacing: 5) {
                                Text("パスワード（確認）")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                SecureField("パスワード（確認）", text: $confirmPassword)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                            }
                            .padding(.horizontal)
                        }
                        .padding(.top, 20)
                        
                        // 利用規約への同意
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top, spacing: 8) {
                                Button(action: {
                                    agreedToTerms.toggle()
                                }) {
                                    Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                                        .font(.title3)
                                        .foregroundColor(agreedToTerms ? .button : .gray)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 4) {
                                        Text("利用規約")
                                            .font(.body)
                                        Text("に同意します")
                                            .font(.body)
                                    }
                                    
                                    Button(action: {
                                        showTermsSheet = true
                                    }) {
                                        Text("利用規約を確認する")
                                            .font(.caption)
                                            .foregroundColor(.button)
                                            .underline()
                                    }
                                }
                            }
                            
                            if !agreedToTerms {
                                Text("※ 登録には利用規約への同意が必要です")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 10)
                        
                        // 登録ボタン
                        Button(action: {
                            signUp()
                        }) {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                            } else {
                                Text("登録する")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(agreedToTerms ? Color.button : Color.gray)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                        }
                        .disabled(isLoading || !agreedToTerms)
                        .padding(.horizontal)
                        .padding(.top, 20)
                        
                        Spacer()
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("キャンセル") {
                            dismiss()
                        }
                    }
                }
                // 登録成功アラート
                .alert("登録完了", isPresented: $showSuccessAlert) {
                    Button("OK") {
                        dismiss()
                    }
                } message: {
                    Text("アカウントが作成されました")
                }
                // 利用規約表示シート
                .sheet(isPresented: $showTermsSheet) {
                    TermsOfServiceView()
                }
            }
        }
    
    /// 新規登録処理
    func signUp() {
        
        if !agreedToTerms {
                   errorMessage = "利用規約に同意してください"
                   return
               }
        
        // バリデーション
        errorMessage = ""
        
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedUsername.isEmpty {
            errorMessage = "ユーザー名を入力してください"
            return
        }
        
        if trimmedEmail.isEmpty {
            errorMessage = "メールアドレスを入力してください"
            return
        }
        
        if password.isEmpty {
            errorMessage = "パスワードを入力してください"
            return
        }
        
        if password.count < 6 {
            errorMessage = "パスワードは6文字以上で入力してください"
            return
        }
        
        if password != confirmPassword {
            errorMessage = "パスワードが一致しません"
            return
        }
        
        isLoading = true
        
        // Firebase Authで新規登録
        Auth.auth().createUser(withEmail: trimmedEmail, password: password) { authResult, error in
            if let error = error as NSError? {
                isLoading = false
                
                if let errorCode = AuthErrorCode(rawValue: error.code) {
                    switch errorCode {
                    case .emailAlreadyInUse:
                        errorMessage = "このメールアドレスは既に使用されています"
                    case .invalidEmail:
                        errorMessage = "メールアドレスの形式が正しくありません"
                    case .weakPassword:
                        errorMessage = "パスワードが弱すぎます"
                    default:
                        errorMessage = "登録に失敗しました: \(error.localizedDescription)"
                    }
                }
                return
            }
            
            // 登録成功したらFirestoreにユーザー情報を保存
            guard let userId = authResult?.user.uid else {
                isLoading = false
                errorMessage = "ユーザーIDの取得に失敗しました"
                return
            }
            
            saveUserInfo(userId: userId, username: trimmedUsername, email: trimmedEmail)
        }
    }
    
    /// Firestoreにユーザー情報を保存
    func saveUserInfo(userId: String, username: String, email: String) {
        let db = Firestore.firestore()
        let userData: [String: Any] = [
            "username": username,
            "email": email,
            "userIconEmoji": AnonymousProfileIcon.defaultEmoji,
            "createdAt": Timestamp(date: Date())
        ]
        
        print("ユーザー情報を保存中: \(userId)")
        
        db.collection("users").document(userId).setData(userData, merge: true) { error in
            isLoading = false
            
            if let error = error {
                print("Firestoreエラー: \(error.localizedDescription)")
                errorMessage = "ユーザー情報の保存に失敗しました: \(error.localizedDescription)"
            } else {
                print("ユーザー情報を保存しました: \(username)")
                showSuccessAlert = true
            }
        }
    }
}

#Preview {
    SignUpView()
}
