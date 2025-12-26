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
            // 非選択時の画像、テキスト色
            UITabBar.appearance().unselectedItemTintColor = .lightGray
            // タブ背景色
            UITabBar.appearance().backgroundImage = UIImage.imageWithColor(.background, size: CGSize(width: 1.0, height: 1.0))
            // タブボCannotーダー色
            UITabBar.appearance().shadowImage = UIImage.imageWithColor(.button, size: CGSize(width: 1.0, height: 1.0))
           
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
