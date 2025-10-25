//
//  Keizoku_SwiftUIApp.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import Firebase

@main
struct Keizoku_SwiftUIApp: App {
    init(){
        FirebaseApp.configure()
    }
    var body: some Scene {
        WindowGroup {
            ContentView()
                .background(Color.background)
        }
    }
}
