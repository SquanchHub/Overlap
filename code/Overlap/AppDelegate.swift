import FirebaseCore
import FirebaseFirestore
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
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
    return true
  }
}
