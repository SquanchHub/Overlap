// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t33-final-time-push.md.
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import FirebaseMessaging
import UIKit
import UserNotifications

@MainActor
enum PushRegistration {
  private static let ownerKey = "overlap.pushRegistrationOwner"
  private static var registeredUserID: String?
  private static var rotatingToken = false

  static func register(requestPermission: Bool) async {
    guard FirebaseApp.app() != nil, let uid = Auth.auth().currentUser?.uid else { return }
    let center = UNUserNotificationCenter.current()
    let status = await center.notificationSettings().authorizationStatus
    if requestPermission && status == .notDetermined {
      guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true
      else { return }
    } else {
      guard status == .authorized || status == .provisional else { return }
    }
    guard Auth.auth().currentUser?.uid == uid, !rotatingToken else { return }
    if let lastOwner = UserDefaults.standard.string(forKey: ownerKey), lastOwner != uid {
      rotatingToken = true
      defer { rotatingToken = false }
      do {
        try await Messaging.messaging().deleteToken()
      } catch {
        return
      }
      guard Auth.auth().currentUser?.uid == uid else { return }
    }
    registeredUserID = uid
    UserDefaults.standard.set(uid, forKey: ownerKey)
    UIApplication.shared.registerForRemoteNotifications()
  }

  static func didRegisterForAPNs(_ deviceToken: Data) async {
    guard FirebaseApp.app() != nil,
      let uid = Auth.auth().currentUser?.uid, uid == registeredUserID
    else { return }
    let messaging = Messaging.messaging()
    messaging.apnsToken = deviceToken
    messaging.isAutoInitEnabled = true
    if let token = try? await messaging.token(), Auth.auth().currentUser?.uid == uid {
      save(token: token)
    }
  }

  static func save(token: String) {
    guard FirebaseApp.app() != nil,
      Messaging.messaging().apnsToken != nil,
      let uid = Auth.auth().currentUser?.uid, uid == registeredUserID
    else { return }
    reference(in: Firestore.firestore(), uid: uid).setData([
      "token": token
    ]) { error in
      if let error {
        NSLog("Overlap push registration failed (%ld)", (error as NSError).code)
      }
    }
  }

  nonisolated static func remove(in database: Firestore?, uid: String?) {
    guard let database, let uid else { return }
    reference(in: database, uid: uid).delete()
  }

  static func didSignOut() {
    guard FirebaseApp.app() != nil, Auth.auth().currentUser == nil else { return }
    registeredUserID = nil
    Messaging.messaging().isAutoInitEnabled = false
    UIApplication.shared.unregisterForRemoteNotifications()
    UNUserNotificationCenter.current().removeAllDeliveredNotifications()
  }

  private nonisolated static func reference(in database: Firestore, uid: String)
    -> DocumentReference
  {
    database.collection("users").document(uid).collection("pushDevices").document(installationID)
  }

  private nonisolated static let installationID: String = {
    let key = "overlap.pushInstallationID"
    if let id = UserDefaults.standard.string(forKey: key) { return id }
    let id = UUID().uuidString
    UserDefaults.standard.set(id, forKey: key)
    return id
  }()
}
