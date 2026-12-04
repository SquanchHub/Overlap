import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// In-memory `sessions/{id}/availability` documents, shared by fake clients the way real clients
/// share Firestore. Records which users have writes that haven't "reached the server" yet.
final class FakeAvailabilityDatabase: @unchecked Sendable {
  typealias Listener = @Sendable (_ records: [Availability], _ pendingUserIDs: Set<String>) -> Void

  // Recursive: a stream's onTermination can remove its listener while publish() holds the lock.
  private let lock = NSRecursiveLock()
  private var records: [String: [String: Availability]] = [:]
  private var pending: [String: Set<String>] = [:]
  private var listeners: [UUID: (sessionID: String, listener: Listener)] = [:]

  var listenerCount: Int { lock.withLock { listeners.count } }

  func records(sessionID: String) -> [Availability] {
    lock.withLock { sorted(sessionID) }
  }

  /// Calls `listener` now with the current documents, then on every change to this session.
  func observe(sessionID: String, _ listener: @escaping Listener) -> @Sendable () -> Void {
    let id = UUID()
    lock.withLock {
      listeners[id] = (sessionID, listener)
      listener(sorted(sessionID), pending[sessionID] ?? [])
    }
    return { [weak self] in
      _ = self?.lock.withLock { self?.listeners.removeValue(forKey: id) }
    }
  }

  /// Replaces the user's document. `pending` marks it as not yet acknowledged by the server.
  func write(_ availability: Availability, sessionID: String, pending isPending: Bool) {
    lock.withLock {
      records[sessionID, default: [:]][availability.userId] = availability
      if isPending {
        pending[sessionID, default: []].insert(availability.userId)
      } else {
        pending[sessionID]?.remove(availability.userId)
      }
      publish(sessionID)
    }
  }

  func removeUsers(_ userIDs: [String], sessionID: String) {
    lock.withLock {
      for userID in userIDs {
        records[sessionID]?.removeValue(forKey: userID)
        pending[sessionID]?.remove(userID)
      }
      publish(sessionID)
    }
  }

  /// Simulates the server acknowledging every queued write.
  func acknowledgePendingWrites() {
    lock.withLock {
      let sessions = Array(pending.keys)
      pending.removeAll()
      for sessionID in sessions { publish(sessionID) }
    }
  }

  private func sorted(_ sessionID: String) -> [Availability] {
    (records[sessionID] ?? [:]).values.sorted { $0.userId < $1.userId }
  }

  // Called only under lock; AsyncStream.yield schedules consumers without awaiting them.
  private func publish(_ sessionID: String) {
    let snapshot = sorted(sessionID)
    let pendingUsers = pending[sessionID] ?? []
    for entry in Array(listeners.values) where entry.sessionID == sessionID {
      entry.listener(snapshot, pendingUsers)
    }
  }
}
