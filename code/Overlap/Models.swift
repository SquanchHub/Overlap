import Foundation

struct TimeSlot: Codable, Hashable, Identifiable {
    var day: Date
    var hour: Int
    var id: String { "\(day.timeIntervalSince1970)-\(hour)" }
    var date: Date { Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day)! }
    func label(minutes: Int) -> String {
        let end = date.addingTimeInterval(Double(minutes) * 60)
        return "\(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())) · \(date.formatted(date: .omitted, time: .shortened))–\(end.formatted(date: .omitted, time: .shortened))"
    }
}

struct Participant: Codable, Identifiable {
    var id: String
    var name: String
    var times: Set<TimeSlot>?
}

struct PlanningSession: Codable, Identifiable {
    var id = UUID()
    var name: String
    var code: String
    var hostID: String
    var hostName: String
    var start: Date
    var end: Date
    var minutes: Int
    var participants: [Participant]
    var chosenTime: TimeSlot?
    var message = ""
    var days: [Date] {
        let calendar = Calendar.current
        let count = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return (0...max(0, count)).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }
    var responseCount: Int { participants.filter { $0.times != nil }.count }
    var dateRange: String { "\(start.formatted(.dateTime.month(.abbreviated).day())) – \(end.formatted(.dateTime.month(.abbreviated).day()))" }
    func status(for userID: String) -> String {
        if chosenTime != nil { return "Confirmed" }
        return participants.first { $0.id == userID }?.times == nil ? "Needs your times" : "Pending"
    }
    func recommendations(excluding busy: Set<TimeSlot>) -> [(slot: TimeSlot, count: Int)] {
        let slots = Set(participants.flatMap { $0.times ?? [] }).subtracting(busy)
        var ranked: [(slot: TimeSlot, count: Int)] = []
        for slot in slots {
            let count = participants.filter { $0.times?.contains(slot) == true }.count
            ranked.append((slot: slot, count: count))
        }
        ranked.sort { left, right in
            if left.count != right.count { return left.count > right.count }
            return left.slot.date < right.slot.date
        }
        return Array(ranked.prefix(3))
    }
    var invite: String { "Join \(name) on Overlap. Session code: \(code)\n overlap://join?code=\(code)" }
}

struct SessionFriend: Identifiable {
    var id: String
    var name: String
    var sharedSessions: Int
}
