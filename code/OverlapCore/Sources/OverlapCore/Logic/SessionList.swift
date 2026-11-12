import Foundation

public enum SessionList {
  /// Keeps sessions where now < grid.lastDayInterval().end; sorts by grid.startDate, then createdAt (both ascending).
  public static func upcoming(_ sessions: [Session], now: Date) -> [Session] {
    let filtered = sessions.filter { session in
      // Backend or legacy records must not reach geometry preconditions unchecked.
      // AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-main-firebase-consistency.md.
      session.grid.isValid && now < session.grid.lastDayInterval().end
    }
    return filtered.sorted { left, right in
      if left.grid.startDate != right.grid.startDate {
        return left.grid.startDate < right.grid.startDate
      }
      return left.createdAt < right.createdAt
    }
  }
}
