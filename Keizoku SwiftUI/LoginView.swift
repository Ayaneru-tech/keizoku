//
//  LoginView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/09.
//
import SwiftUI
import FirebaseAuth
struct LoginView: View {
    
    @State public var mail:String = ""
    @State public var password:String = ""
    @State public var errorMessage:String = ""
    
    
    @State public var stateLogin:Bool = false  // ログイン状態
    
    var body: some View {
        VStack(spacing: 30){
            
            // メールアドレス
            TextField("メールアドレスを入力してください",text: $mail)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
            
            // パスワード
            SecureField("パスワードを入力してください",text:$password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
            
            // 認証
            Button(
                action:{
                    if(self.mail == ""){
                        self.errorMessage = "メールアドレスが入力されていません"
                    } else if(self.password == ""){
                        self.errorMessage = "パスワードが入力されていません"
                    } else {
                       
                        Auth.auth().signIn(withEmail: self.mail, password: self.password) { authResult, error in
                                    if authResult?.user != nil {
                                        // ログイン成功処理
                                        print("success")
                                        self.stateLogin = true
                                    } else {
                                        // ログイン失敗処理
                                        if let error = error as NSError?, let errorCode = AuthErrorCode(rawValue: error.code) {
                                            switch errorCode {
                                            case .invalidEmail:
                                                self.errorMessage = "メールアドレスの形式が正しくありません"
                                            case .userNotFound, .wrongPassword:
                                                self.errorMessage = "メールアドレス、またはパスワードが間違っています"
                                            case .userDisabled:
                                                self.errorMessage = "このユーザーアカウントは無効化されています"
                                            default:
                                                self.errorMessage = error.domain
                                            }
                                        }
                                    }
                                }
                    }
                }, label:{
                    Text("ログインする")
                })
            
            
            // アカウント削除
            Button(
                action:{
                    let user = Auth.auth().currentUser
                    user?.delete { error in
                      if let error = error {
                        // An error happened.
                      } else {
                        print("削除成功")
                      }
                    }
                }, label:{
                    Text("アカウント削除する")
                })
        }
    }
    
    struct LoginRetain:View{
        
        var body: some View {
            Text("Login完了")
            Button(
                action:{
                    let user = Auth.auth().currentUser
                    var _ = print(user)
                }, label:{
                    Text("状態保持テスト")
            })
       }
    }
}

#Preview {
    LoginView()
}
