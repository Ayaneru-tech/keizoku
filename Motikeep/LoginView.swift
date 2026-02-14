//
//  LoginView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI
import FirebaseAuth

struct LoginView: View {
    
    @State private var mail: String = ""
    @State private var password: String = ""
    @State private var errorMessage: String = ""
    @State private var showSignUpSheet: Bool = false
    @AppStorage("isLoggedIn") var isLoggedIn = false
    
    var body: some View {
        NavigationView {
            
            VStack(spacing: 20) {
                
             Spacer()
                
            Text("ログイン")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.bottom, 20)
            
            // エラーメッセージ
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
                    .padding(.horizontal)
            }
            
            // メールアドレス
            TextField("メールアドレスを入力してください",text: $mail)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .autocapitalization(.none)
                .keyboardType(.emailAddress)
                .padding(.horizontal)
            
            // パスワード
            SecureField("パスワードを入力してください",text:$password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding(.horizontal)
            
            // ログインボタン
            Button(action: login) {
                Text("ログインする")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.button)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal)
            .padding(.top, 10)
            
            // 新規登録リンク
            Button(action: {
                showSignUpSheet = true
            }) {
                HStack(spacing: 4) {
                    Text("アカウントをお持ちでないですか？")
                        .foregroundColor(.gray)
                    Text("新規登録")
                        .foregroundColor(.button)
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
            }
            .padding(.top, 10)
            
            Spacer()
        }
        .padding()
        .sheet(isPresented: $showSignUpSheet) {
            SignUpView()
        }
        }
    }
    
    /// ログイン処理
    func login() {
        errorMessage = ""
        
        if mail.isEmpty {
            errorMessage = "メールアドレスが入力されていません"
            return
        }
        
        if password.isEmpty {
            errorMessage = "パスワードが入力されていません"
            return
        }
        
        Auth.auth().signIn(withEmail: mail, password: password) { authResult, error in
            if authResult?.user != nil {
                // ログイン成功
                print("ログイン成功")
               

                // 認証成功後
                isLoggedIn = true
                print(isLoggedIn)

            } else {
                // ログイン失敗
                if let error = error as NSError?, let errorCode = AuthErrorCode(rawValue: error.code) {
                    switch errorCode {
                    case .invalidEmail:
                        errorMessage = "メールアドレスの形式が正しくありません"
                    case .userNotFound, .wrongPassword:
                        errorMessage = "メールアドレス、またはパスワードが間違っています"
                    case .userDisabled:
                        errorMessage = "このユーザーアカウントは無効化されています"
                    default:
                        errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }
}

#Preview {
    LoginView()
}
