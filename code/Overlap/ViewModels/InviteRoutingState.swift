import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
@MainActor
@Observable
final class InviteRoutingState {
  private(set) var pendingInviteCode: String?

  func receive(_ url: URL, isSignedIn: Bool) -> String? {
    guard let code = InviteLink.code(from: url) else { return nil }
    if isSignedIn {
      pendingInviteCode = nil
      return code
    }
    pendingInviteCode = code
    return nil
  }

  func takePendingInvite() -> String? {
    defer { pendingInviteCode = nil }
    return pendingInviteCode
  }

  func clear() { pendingInviteCode = nil }
}
