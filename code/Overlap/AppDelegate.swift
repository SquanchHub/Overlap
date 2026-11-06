import FirebaseCore
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
  static func configureFirebaseIfAvailable() {
    guard FirebaseApp.app() == nil,
      let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
      let options = FirebaseOptions(contentsOfFile: path)
    else { return }
    FirebaseApp.configure(options: options)
  }

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions:
      [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    return true
  }
}
