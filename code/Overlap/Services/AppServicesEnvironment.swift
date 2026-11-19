import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
private struct AppServicesKey: EnvironmentKey {
  // The app root must inject its chosen services; previews explicitly opt into fakes.
  static let defaultValue: AppServices? = nil
}

extension EnvironmentValues {
  var services: AppServices? {
    get { self[AppServicesKey.self] }
    set { self[AppServicesKey.self] = newValue }
  }
}
