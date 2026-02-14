//
//  ContentView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
    
extension UIImage {
    static func imageWithColor(_ color: UIColor, size: CGSize) -> UIImage {
        let rect = CGRect(origin: .zero, size: size)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        color.setFill()
        UIRectFill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
        UIGraphicsEndImageContext()
        return image
    }
}

    struct ContentView: View {
        @State private var selection = 0
        
        
        init() {
            let appearance = UITabBarAppearance()
                    appearance.configureWithOpaqueBackground()
                    appearance.backgroundColor = .white
                    
              appearance.stackedLayoutAppearance.normal.iconColor = .lightGray
                    appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.lightGray]
                    
                    appearance.stackedLayoutAppearance.selected.iconColor = .button
                    appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.button]
                    
                    appearance.shadowColor = .lightGray
                    
                    UITabBar.appearance().standardAppearance = appearance
                    UITabBar.appearance().scrollEdgeAppearance = appearance
           
        }
        
       
        
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            Tab("Todo", systemImage: "list.bullet") {
                TodoListView()
            }
            Tab("Nayamispace",systemImage: "arrow.left.arrow.right"){
                Nayami()
            }
            Tab("Wordbox",systemImage: "book"){
                MemoView()
            }
            Tab("User",systemImage: "person"){
                UserView()
            }
        }.accentColor(.button)
    }
        
        
}

#Preview {
    ContentView()
}
