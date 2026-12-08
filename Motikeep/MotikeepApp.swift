//
//  Keizoku_SwiftUIApp.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI
import Firebase
import FirebaseMessaging
import UserNotifications

// AppDelegateを追加
class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseApp.configure(options: firebaseOptions())
        UNUserNotificationCenter.current().delegate = self
        RemoteNotificationManager.shared.start()
        return true
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        RemoteNotificationManager.shared.didRegisterForRemoteNotifications(deviceToken: deviceToken)
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("APNsへの登録に失敗: \(error.localizedDescription)")
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        RemoteNotificationManager.shared.activateForCurrentUser()
    }

    private func firebaseOptions() -> FirebaseOptions {
        let info = Bundle.main.infoDictionary ?? [:]
        let value = { (key: String) -> String in
            guard let value = info[key] as? String, !value.isEmpty else {
                fatalError("Missing Firebase setting: \(key). Set it in Secrets.xcconfig.")
            }
            return value
        }

        let options = FirebaseOptions(
            googleAppID: value("FIREBASE_GOOGLE_APP_ID"),
            gcmSenderID: value("FIREBASE_GCM_SENDER_ID")
        )
        options.apiKey = value("FIREBASE_API_KEY")
        options.projectID = value("FIREBASE_PROJECT_ID")
        options.storageBucket = value("FIREBASE_STORAGE_BUCKET")
        return options
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        RemoteNotificationManager.shared.handleNotificationResponse(
            userInfo: response.notification.request.content.userInfo
        )
        completionHandler()
    }
}

@main
struct Motikeep: App {
    // AppDelegateを接続
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .background(Color.background)
        }
        // ✅ SwiftData models actually used in the app
        .modelContainer(for: [
            Memo.self,
            Item.self,
            UserProfile.self
        ])
    }
}
