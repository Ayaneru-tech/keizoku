//
//  ContentView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import SwiftData
    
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
        @State private var selection: MainTab = .today
        @State private var isProfilePresented = false

        @Query(sort: \Item.date)
        private var widgetItems: [Item]

        @Query(sort: \Memo.date, order: .reverse)
        private var widgetMemos: [Memo]

        private var widgetSyncToken: String {
            widgetItems.map { item in
                [
                    item.id.uuidString,
                    item.title,
                    String(item.date.timeIntervalSinceReferenceDate),
                    String(item.isCompleted),
                    String(item.isAllDay),
                    item.tag.rawValue,
                    item.category.rawValue,
                    item.customCategory ?? ""
                ].joined(separator: "|")
            }
            .joined(separator: "\u{1F}")
        }

        private var memoSyncToken: String {
            widgetMemos.map { memo in
                [
                    memo.title,
                    memo.content,
                    String(memo.date.timeIntervalSinceReferenceDate)
                ].joined(separator: "|")
            }
            .joined(separator: "\u{1F}")
        }
        
        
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
        TabView(selection: $selection) {
            Tab("カレンダー", systemImage: "calendar", value: .today) {
                TodayView {
                    isProfilePresented = true
                }
            }
            Tab("ひろば", systemImage: "person.2", value: .community) {
                Nayami()
            }
            Tab("Wordbox", systemImage: "book.closed", value: .wordbox) {
                MemoView(opensAROnAppear: true)
            }
        }
        .accentColor(.button)
        .onChange(of: widgetSyncToken, initial: true) { _, _ in
            WidgetDataSync.save(items: widgetItems)
        }
        .onChange(of: memoSyncToken, initial: true) { _, _ in
            WidgetDataSync.save(memos: widgetMemos)
        }
        .onAppear {
            if RemoteNotificationManager.shared.consumeCommunityNavigation() {
                selection = .community
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openCommunityFromRemoteNotification)) { _ in
            selection = .community
        }
        .sheet(isPresented: $isProfilePresented) {
            UserView()
        }
    }
        
        
}

private enum MainTab: Hashable {
    case today
    case community
    case wordbox
}

#Preview {
    ContentView()
}
