//
//  Root.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/12/24.
//

import SwiftUI
import FirebaseAuth

struct RootView: View {
    @State private var isLoggedIn: Bool = false
    @State private var isCheckingAuth: Bool = true
    
    var body: some View {
        Group {
            if isCheckingAuth {
                ProgressView()
            } else if isLoggedIn{
                ContentView()
            }else{
                LoginView()
            }
        }
        .onAppear {
            observeAuthState()
        }
    }
    private func observeAuthState(){
        Auth.auth().addStateDidChangeListener{
            _,user in
            isLoggedIn = (user != nil)
            isCheckingAuth = false
        }
    }
}
    

