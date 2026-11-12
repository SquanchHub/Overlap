import Foundation

public enum SessionList {
    /// Keeps sessions where now < grid.lastDayInterval().end; sorts by grid.startDate, then createdAt (both ascending).
    public static func upcoming(_ sessions: [Session], now: Date) -> [Session] {
        let filtered = sessions.filter { session in
            now < session.grid.lastDayInterval().end
        }
        return filtered.sorted { left, right in
            if left.grid.startDate != right.grid.startDate {
                return left.grid.startDate < right.grid.startDate
            }
            return left.createdAt < right.createdAt
        }
    }
}
