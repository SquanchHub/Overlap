import SwiftUI

// Local session storage. A network service can replace this store when sync is added.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [PlanningSession] = []
    @Published var email: String? { didSet { defaults.set(email, forKey: "overlap.activeUser") } }
    @Published var reminders = true { didSet { savePreferences() } }
    @Published var appearance = "Match iPhone" { didSet { savePreferences() } }
    private let defaults: UserDefaults
    var userID: String { email ?? "" }
    var firstName: String { String(userID.split(separator: "@").first ?? "friend").capitalized }
    var mySessions: [PlanningSession] { sessions.filter { session in session.participants.contains { $0.id == userID } } }
    var colorScheme: ColorScheme? { appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        email = defaults.string(forKey: "overlap.activeUser")
        if email == "demo@wisc.edu" { email = nil }
        if let data = defaults.data(forKey: "overlap.sessions"), let stored = try? JSONDecoder().decode([PlanningSession].self, from: data) {
            sessions = stored.filter { !(($0.code == "ABC123" || $0.code == "COFFEE") && $0.hostID == "demo@wisc.edu") && !($0.code == "DESIGN" && $0.hostID == "maya") }
        }
        let savedReminders = defaults.object(forKey: "overlap.reminders") as? Bool ?? true
        let savedAppearance = defaults.string(forKey: "overlap.appearance") ?? "Match iPhone"
        reminders = savedReminders
        appearance = savedAppearance
        save()
    }

    func signIn(email: String, password: String, creating: Bool) -> String? {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard normalized.split(separator: "@", omittingEmptySubsequences: false).count == 2, !normalized.hasPrefix("@"), !normalized.hasSuffix("@"), !normalized.contains(where: { $0.isWhitespace }) else { return "Enter a valid email address." }
        guard password.count >= 6 else { return "Use a password with at least 6 characters." }
        if !creating && LocalCredentials.password(for: normalized) != password {
            return "That email or password does not match. Please try again."
        }
        if creating {
            guard LocalCredentials.password(for: normalized) == nil else { return "This account already exists. Sign in instead." }
            guard LocalCredentials.save(password: password, for: normalized) else { return "Could not create your account. Please try again." }
        }
        self.email = normalized
        return nil
    }

    func session(_ id: UUID) -> PlanningSession? { sessions.first { $0.id == id } }
    func lookup(_ code: String) -> PlanningSession? { sessions.first { $0.code == code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() } }
    func create(name: String, start: Date, end: Date, minutes: Int, friends: Set<String>) -> UUID {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var code: String
        repeat { code = String((0..<6).map { _ in alphabet.randomElement()! }) } while lookup(code) != nil
        let people = [Participant(id: userID, name: firstName, times: nil)] + self.friends.filter { friends.contains($0.id) }.map { Participant(id: $0.id, name: $0.name, times: nil) }
        let session = PlanningSession(name: name.trimmingCharacters(in: .whitespacesAndNewlines), code: code, hostID: userID, hostName: firstName, start: Calendar.current.startOfDay(for: start), end: Calendar.current.startOfDay(for: end), minutes: minutes, participants: people)
        sessions.insert(session, at: 0)
        save()
        return session.id
    }
    func join(_ id: UUID) {
        guard let index = sessions.firstIndex(where: { $0.id == id }), !sessions[index].participants.contains(where: { $0.id == userID }) else { return }
        sessions[index].participants.append(.init(id: userID, name: firstName, times: nil))
        save()
    }
    func saveTimes(_ times: Set<TimeSlot>, for id: UUID) {
        guard let index = sessions.firstIndex(where: { $0.id == id }), let person = sessions[index].participants.firstIndex(where: { $0.id == userID }) else { return }
        sessions[index].participants[person].times = times.subtracting(busySlots(except: id))
        save()
    }
    func confirm(_ slot: TimeSlot, for id: UUID, message: String) {
        guard let index = sessions.firstIndex(where: { $0.id == id }), sessions[index].hostID == userID else { return }
        sessions[index].chosenTime = slot
        sessions[index].message = message
        save()
    }
    func busySlots(except id: UUID) -> Set<TimeSlot> {
        var result = Set<TimeSlot>()
        guard let current = session(id) else { return result }
        let candidates = current.days.flatMap { day in (9..<21).map { TimeSlot(day: day, hour: $0) } }
        for session in mySessions where session.id != id {
            guard let chosen = session.chosenTime else { continue }
            for candidate in candidates {
                let end = candidate.date.addingTimeInterval(Double(current.minutes) * 60)
                if candidate.date < chosen.date.addingTimeInterval(Double(session.minutes) * 60) && end > chosen.date { result.insert(candidate) }
            }
        }
        return result
    }
    private func save() { if let data = try? JSONEncoder().encode(sessions) { defaults.set(data, forKey: "overlap.sessions") } }
    private func savePreferences() {
        defaults.set(reminders, forKey: "overlap.reminders")
        defaults.set(appearance, forKey: "overlap.appearance")
    }
    var friends: [SessionFriend] {
        var people: [String: SessionFriend] = [:]
        for session in mySessions {
            for person in session.participants where person.id != userID {
                var friend = people[person.id] ?? SessionFriend(id: person.id, name: person.name, sharedSessions: 0)
                friend.sharedSessions += 1
                people[person.id] = friend
            }
        }
        return people.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
