import FirebaseCore
import FirebaseFirestore
import FirebaseMessaging
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, MessagingDelegate,
  UNUserNotificationCenterDelegate
{
  static func configureFirebaseIfAvailable() {
    guard FirebaseApp.app() == nil,
      let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
      let options = FirebaseOptions(contentsOfFile: path)
    else { return }
    FirebaseApp.configure(options: options)
    // T-22, design.md §4.6: show sessions and availability from the cache after a relaunch,
    // even offline (AC-12). Settings must be set before anything else uses Firestore.
    // AI assistance: docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
    let settings = Firestore.firestore().settings
    settings.cacheSettings = PersistentCacheSettings()
    Firestore.firestore().settings = settings
  }

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions:
      [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    if FirebaseApp.app() != nil {
      UNUserNotificationCenter.current().delegate = self
      Messaging.messaging().delegate = self
    }
    return true
  }

  func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    Task { await PushRegistration.didRegisterForAPNs(deviceToken) }
  }

  nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken token: String?) {
    guard let token else { return }
    Task { @MainActor in PushRegistration.save(token: token) }
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .list, .sound]
  }
}
