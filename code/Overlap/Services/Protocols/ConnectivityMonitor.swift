import Foundation

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
protocol ConnectivityMonitor: Sendable {
  var isOnline: Bool { get }
  func updates() -> AsyncStream<Bool>
}
