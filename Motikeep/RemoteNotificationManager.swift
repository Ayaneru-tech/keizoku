import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import UIKit
import UserNotifications

extension Notification.Name {
    static let openCommunityFromRemoteNotification = Notification.Name(
        "openCommunityFromRemoteNotification"
    )
}

final class RemoteNotificationManager: NSObject, MessagingDelegate {
    static let shared = RemoteNotificationManager()

    private let installationIDKey = "RemoteNotificationInstallationID"
    private var hasStarted = false
    private var latestFCMToken: String?
    private var shouldOpenCommunity = false

    private override init() {
        super.init()
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        Messaging.messaging().delegate = self
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }

            if user == nil {
                self.latestFCMToken = nil
                Messaging.messaging().deleteToken { _ in }
            } else {
                self.activateForCurrentUser()
            }
        }
    }

    func activateForCurrentUser() {
        guard Auth.auth().currentUser != nil else { return }

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }

            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                    if let error {
                        print("通知許可の取得に失敗: \(error.localizedDescription)")
                    }
                    if granted {
                        self.registerForRemoteNotifications()
                    }
                }
            case .authorized, .provisional, .ephemeral:
                self.registerForRemoteNotifications()
            case .denied:
                break
            @unknown default:
                break
            }
        }

        if let latestFCMToken {
            save(token: latestFCMToken)
        }
        refreshFCMToken()
    }

    func didRegisterForRemoteNotifications(deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
        refreshFCMToken()
    }

    private func refreshFCMToken() {
        guard Auth.auth().currentUser != nil else { return }

        Messaging.messaging().token { [weak self] token, error in
            if let error {
                print("FCMトークンの取得に失敗: \(error.localizedDescription)")
                return
            }
            guard let token else { return }
            self?.updateFCMToken(token)
        }
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken else { return }
        updateFCMToken(fcmToken)
    }

    func updateFCMToken(_ token: String) {
        latestFCMToken = token
        save(token: token)
    }

    func unregisterCurrentDevice(completion: @escaping () -> Void = {}) {
        guard let userID = Auth.auth().currentUser?.uid else {
            latestFCMToken = nil
            Messaging.messaging().deleteToken { _ in completion() }
            return
        }

        tokenDocument(userID: userID).delete { error in
            if let error {
                print("プッシュ通知トークンの削除に失敗: \(error.localizedDescription)")
            }
            self.latestFCMToken = nil
            Messaging.messaging().deleteToken { tokenError in
                if let tokenError {
                    print("FCMトークンの無効化に失敗: \(tokenError.localizedDescription)")
                }
                completion()
            }
        }
    }

    func handleNotificationResponse(userInfo: [AnyHashable: Any]) {
        guard let type = userInfo["type"] as? String,
              type == "nayami" || type == "nayami_reply" else { return }

        DispatchQueue.main.async {
            self.shouldOpenCommunity = true
            NotificationCenter.default.post(name: .openCommunityFromRemoteNotification, object: nil)
        }
    }

    func consumeCommunityNavigation() -> Bool {
        guard shouldOpenCommunity else { return false }
        shouldOpenCommunity = false
        return true
    }

    private func registerForRemoteNotifications() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    private func save(token: String) {
        guard let userID = Auth.auth().currentUser?.uid else { return }

        tokenDocument(userID: userID).setData([
            "token": token,
            "platform": "ios",
            "updatedAt": FieldValue.serverTimestamp()
        ], merge: true) { error in
            if let error {
                print("プッシュ通知トークンの保存に失敗: \(error.localizedDescription)")
            }
        }
    }

    private func tokenDocument(userID: String) -> DocumentReference {
        Firestore.firestore()
            .collection("users")
            .document(userID)
            .collection("pushTokens")
            .document(installationID)
    }

    private var installationID: String {
        if let existingID = UserDefaults.standard.string(forKey: installationIDKey) {
            return existingID
        }

        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: installationIDKey)
        return newID
    }
}
