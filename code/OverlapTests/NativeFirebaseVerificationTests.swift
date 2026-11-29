#if os(iOS)
  @preconcurrency import FirebaseFirestore
  import Foundation
  import OverlapCore
  import Testing

  @testable import Overlap

  // AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-verification.md.
  // Follow-up: docs/ai-assistance/2026-11-19-kush-arora-t24-live-verification.md.
  // Explicit opt-in only. The manifest lets the operator remove these temporary accounts/records.
  @MainActor
  struct NativeFirebaseVerificationTests {
    private struct Manifest: Codable {
      var emails: [String]
      var userIDs: [String] = []
      var documentPaths: [String] = []
    }

    private enum Failure: Error { case timedOut, streamEnded, pendingCleanup }

    private func waitUntil(_ condition: () -> Bool) async throws {
      for _ in 0..<300 {
        if condition() { return }
        try await Task.sleep(for: .milliseconds(100))
      }
      throw Failure.timedOut
    }

    private func first<Value: Sendable>(
      in stream: AsyncThrowingStream<Value, Error>,
      matching predicate: @escaping @Sendable (Value) -> Bool
    ) async throws -> Value {
      try await withThrowingTaskGroup(of: Value.self) { group in
        group.addTask {
          for try await value in stream where predicate(value) { return value }
          throw Failure.streamEnded
        }
        group.addTask {
          try await Task.sleep(for: .seconds(30))
          throw Failure.timedOut
        }
        defer { group.cancelAll() }
        let result = try await group.next()
        return try #require(result)
      }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["OVERLAP_FIREBASE_LIVE_CHECKS"] == "1"))
    func createsJoinsAndSharesUsingNativeAdapters() async throws {
      let url = URL.documentsDirectory.appending(path: "NativeFirebaseVerification.json")
      guard !FileManager.default.fileExists(atPath: url.path) else { throw Failure.pendingCleanup }
      let identifier = UUID().uuidString.lowercased()
      let hostEmail = "overlap-native-host-\(identifier)@example.com"
      let guestEmail = "overlap-native-guest-\(identifier)@example.com"
      let password = UUID().uuidString + "aA7!"
      var manifest = Manifest(emails: [hostEmail, guestEmail])
      func saveManifest() throws {
        try JSONEncoder().encode(manifest).write(to: url, options: .atomic)
      }
      try saveManifest()
      AppDelegate.configureFirebaseIfAvailable()
      let services = AppServices.live()
      try services.auth.signOut()
      defer { try? services.auth.signOut() }
      for _ in 0..<100 {
        if services.connectivity.isOnline { break }
        try await Task.sleep(for: .milliseconds(100))
      }
      try #require(services.connectivity.isOnline)
      try await services.auth.signUp(email: hostEmail, password: password)
      let hostID = try #require(services.auth.currentUserID)
      manifest.userIDs.append(hostID)
      manifest.documentPaths.append("users/\(hostID)")
      try saveManifest()
      let created = try await services.sessions.createSession(
        name: "Native verification", grid: .standard(startDay: .now, timeZone: .current))
      manifest.documentPaths += ["sessions/\(created.id)", "sessionCodes/\(created.code)"]
      try saveManifest()
      #expect(created.hostId == hostID)
      #expect(created.participantIds == [hostID])
      let hostList = try await first(in: services.sessions.sessions(for: hostID)) {
        $0.contains { $0.id == created.id }
      }
      #expect(hostList.contains { $0.code == created.code })
      try services.auth.signOut()
      try await services.auth.signUp(email: guestEmail, password: password)
      let guestID = try #require(services.auth.currentUserID)
      manifest.userIDs.append(guestID)
      manifest.documentPaths.append("users/\(guestID)")
      try saveManifest()
      do {
        _ = try await first(in: services.sessions.session(id: created.id)) { _ in true }
        Issue.record("A nonmember read a session")
      } catch {
        #expect(error as? SessionError == .noAccess)
      }
      let formattedCode = String(created.code.prefix(3)).lowercased() + "-" + created.code.suffix(3)
      let joined = try await services.sessions.joinSession(code: formattedCode)
      #expect(joined.id == created.id)
      #expect(Set(joined.participantIds) == [hostID, guestID])
      let repeated = try await services.sessions.joinSession(code: created.code)
      #expect(repeated.participantIds.count == 2)
      _ = try await first(in: services.sessions.sessions(for: guestID)) {
        $0.contains { $0.id == created.id }
      }
      manifest.documentPaths.append("sessions/\(created.id)/availability/\(guestID)")
      try saveManifest()
      var writeError: String?
      try services.availability.confirm(sessionID: created.id, slots: [0, 1, 27], source: .manual) {
        writeError = String(describing: $0)
      }
      _ = try await first(in: services.availability.availability(sessionID: created.id)) {
        !$0.ownHasPendingWrites
          && $0.availabilities.contains { $0.userId == guestID && $0.slots == [0, 1, 27] }
      }
      #expect(writeError == nil)
      try services.auth.signOut()
      try await services.auth.signIn(email: hostEmail, password: password)
      #expect(services.auth.currentUserID == hostID)
      _ = try await first(in: services.sessions.session(id: created.id)) {
        Set($0.participantIds) == [hostID, guestID]
      }
      _ = try await first(in: services.availability.availability(sessionID: created.id)) {
        $0.availabilities.contains { $0.userId == guestID && $0.slots == [0, 1, 27] }
      }

      // Exercise the production Calendar adapter, including queued offline changes.
      let db = Firestore.firestore()
      let day = CalendarDate(.now, in: .current).adding(days: 1)
      let calendar = FirestoreDayMarksStore(userID: hostID, email: hostEmail)
      manifest.documentPaths.append("availability/\(hostID)")
      try saveManifest()
      calendar.setMarks([540, 600], on: day)
      try await waitUntil { calendar.syncStatus == .saved }
      let document = db.collection("availability").document(hostID)
      let saved = try await document.getDocument(source: .server)
      #expect((saved.data()?["days"] as? [String: [Int]])?[day.isoString] == [540, 600])
      try await db.disableNetwork()
      calendar.setMarks([660], on: day.adding(days: 1))
      #expect(calendar.marks(on: day.adding(days: 1)) == [660])
      try await waitUntil { calendar.syncStatus == .savedOnDevice }
      try await db.enableNetwork()
      try await waitUntil { calendar.syncStatus == .saved }
      let restored = try await document.getDocument(source: .server)
      let days = restored.data()?["days"] as? [String: [Int]]
      #expect(days?[day.isoString] == [540, 600])
      #expect(days?[day.adding(days: 1).isoString] == [660])
      calendar.setMarks([], on: day)
      try await waitUntil { calendar.syncStatus == .saved }
      let cleared = try await document.getDocument(source: .server)
      let remaining = cleared.data()?["days"] as? [String: [Int]]
      #expect(remaining?[day.isoString] == nil)
      #expect(remaining?[day.adding(days: 1).isoString] == [660])

      // A queued session confirm must acknowledge after reconnection and combine correctly.
      manifest.documentPaths.append("sessions/\(created.id)/availability/\(hostID)")
      try saveManifest()
      try await db.disableNetwork()
      try services.availability.confirm(sessionID: created.id, slots: [0, 1], source: .manual) {
        writeError = String(describing: $0)
      }
      _ = try await first(in: services.availability.availability(sessionID: created.id)) {
        $0.ownHasPendingWrites
      }
      try await db.enableNetwork()
      let combined = try await first(in: services.availability.availability(sessionID: created.id))
      {
        !$0.ownHasPendingWrites
          && $0.availabilities.contains { $0.userId == hostID && $0.slots == [0, 1] }
      }
      #expect(writeError == nil)
      let group = GroupAvailability.combine(
        combined.availabilities, participantIds: [hostID, guestID], grid: created.grid)
      #expect(group.counts[0] == 2)
      #expect(group.counts[27] == 1)
      #expect(group.respondedCount == 2)
    }
  }
#endif
