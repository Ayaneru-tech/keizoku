//
//  Root.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/12/24.
//

import SwiftUI

struct RootView: View {
    @AppStorage("isLoggedIn") var isLoggedIn = false

    var body: some View {
        Group {
            if isLoggedIn {
                ContentView()
            } else {
                LoginView()
            }
        }
        .onAppear {
            print("🔍 RootView 表示")
            print("🔍 isLoggedIn =", isLoggedIn)
        }
    }
}
