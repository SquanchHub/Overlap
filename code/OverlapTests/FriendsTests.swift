import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.

/// T-35: display names, friends by email, and adding friends to a new session (AC-18 to AC-20;
/// design.md §4.10), with the in-memory fakes. Every client shares one `World`, as real clients
/// share Firestore.
@MainActor
struct FriendsTests {
  private final class World: Sendable {
    let people: FakePeopleDatabase
    let sessions = FakeSessionDatabase()

    init(people: FakePeopleDatabase = FakePeopleDatabase()) { self.people = people }
  }

  /// A world where Arsalan, Kush and Vincent have names, and only Arsalan and Kush are friends.
  private static func team() -> World {
    World(
      people: FakePeopleDatabase(
        profiles: [
          UserProfile(userId: "arsalan", displayName: "Arsalan Ahmad"),
          UserProfile(userId: "kush", displayName: "Kush"),
          UserProfile(userId: "vincent", displayName: "Vincent"),
        ],
        emails: [
          "arsalan@wisc.edu": "arsalan", "kush@wisc.edu": "kush", "vincent@wisc.edu": "vincent",
        ],
        friendships: [("arsalan", "kush")]))
  }

  private func services(
    _ uid: String?, _ world: World, email: String? = nil,
    connectivity: FakeConnectivityMonitor = FakeConnectivityMonitor()
  ) -> AppServices {
    AppServices.fake(
      auth: FakeAuthService(
        currentUserID: uid, currentUserEmail: email ?? uid.map { "\($0)@wisc.edu" }),
      database: world.sessions, connectivity: connectivity, people: world.people)
  }

  private func waitUntil(
    _ condition: @MainActor () -> Bool, sourceLocation: SourceLocation = #_sourceLocation
  ) async {
    for _ in 0..<500 {
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(5))
    }
    Issue.record("Timed out waiting for the condition", sourceLocation: sourceLocation)
  }

  /// The error that ends `stream`, or nil if it yields a value first.
  private func firstError<Value>(of stream: AsyncThrowingStream<Value, Error>) async -> FriendError?
  {
    do {
      for try await _ in stream { return nil }
      return nil
    } catch { return error as? FriendError }
  }

  // MARK: Display names (AC-18)

  @Test func newUsersAreAskedForAName() async {
    let world = World()
    let profile = ProfileViewModel(
      userID: "new", services: services("new", world, email: "jane.doe@wisc.edu"))
    let task = Task { await profile.start() }
    defer { task.cancel() }

    #expect(!profile.needsName)  // not until the profile has loaded
    await waitUntil { profile.loadState == .loaded }
    #expect(profile.needsName)
    #expect(profile.nameDraft == "Jane Doe")
    #expect(profile.firstName == nil)
  }

  @Test func savingANameEndsThePromptAndMakesTheEmailFindable() async {
    let world = World()
    let profile = ProfileViewModel(
      userID: "new", services: services("new", world, email: "Jane.Doe@WISC.edu"))
    let task = Task { await profile.start() }
    defer { task.cancel() }
    await waitUntil { profile.needsName }

    profile.nameDraft = "  Jane   Doe "
    #expect(await profile.saveTapped())
    #expect(!profile.needsName)
    #expect(profile.displayName == "Jane Doe")
    #expect(profile.firstName == "Jane")
    #expect(world.people.profile("new")?.displayName == "Jane Doe")
    #expect(world.people.userID(forEmail: "jane.doe@wisc.edu") == "new")
    #expect(!profile.canSave)  // nothing changed since saving
  }

  @Test func invalidNamesAndOfflineSavesShowAnError() async {
    let world = World()
    let connectivity = FakeConnectivityMonitor(isOnline: false)
    let profile = ProfileViewModel(
      userID: "new", services: services("new", world, connectivity: connectivity))

    profile.nameDraft = "   "
    #expect(!profile.canSave)
    #expect(!(await profile.saveTapped()))
    #expect(profile.errorMessage != nil)

    profile.nameDraft = "Jane"
    #expect(!(await profile.saveTapped()))
    #expect(profile.errorMessage != nil)
    #expect(world.people.profile("new") == nil)

    connectivity.setOnline(true)
    #expect(await profile.saveTapped())
    #expect(profile.errorMessage == nil)
  }

  @Test func aNameChangedOnAnotherDeviceShowsUpUnlessYouAreEditing() async {
    let world = Self.team()
    let profile = ProfileViewModel(userID: "kush", services: services("kush", world))
    let task = Task { await profile.start() }
    defer { task.cancel() }
    await waitUntil { profile.displayName == "Kush" }
    #expect(profile.nameDraft == "Kush")

    world.people.setProfile(UserProfile(userId: "kush", displayName: "Kush Arora"), email: nil)
    await waitUntil { profile.displayName == "Kush Arora" }
    #expect(profile.nameDraft == "Kush Arora")

    profile.nameDraft = "K"
    world.people.setProfile(UserProfile(userId: "kush", displayName: "Kush A"), email: nil)
    await waitUntil { profile.displayName == "Kush A" }
    #expect(profile.nameDraft == "K")
  }

  // MARK: Friends by email (AC-19)

  @Test func addingByEmailMakesBothPeopleFriendsShownByName() async {
    let world = Self.team()
    let mine = FriendsViewModel(userID: "arsalan", services: services("arsalan", world))
    let theirs = FriendsViewModel(userID: "vincent", services: services("vincent", world))
    let tasks = [Task { await mine.start() }, Task { await theirs.start() }]
    defer { for task in tasks { task.cancel() } }
    await waitUntil { mine.loadState == .loaded && theirs.loadState == .loaded }
    #expect(mine.friends.map(\.displayName) == ["Kush"])
    #expect(theirs.friends.isEmpty)

    mine.email = "  Vincent@WISC.edu "
    await mine.addTapped()
    #expect(mine.errorMessage == nil)
    #expect(mine.message != nil)
    #expect(mine.email.isEmpty)
    #expect(mine.friends.map(\.displayName) == ["Kush", "Vincent"])
    // The other side updates live, by name.
    await waitUntil { theirs.friends.map(\.displayName) == ["Arsalan Ahmad"] }
  }

  @Test func unknownOwnAndMalformedEmailsAddNobody() async {
    let world = Self.team()
    let model = FriendsViewModel(userID: "arsalan", services: services("arsalan", world))

    for email in ["nobody@wisc.edu", "ARSALAN@wisc.edu", "not-an-email"] {
      model.email = email
      await model.addTapped()
      #expect(model.errorMessage != nil, "\(email) should show an error")
      #expect(model.message == nil)
    }
    #expect(world.people.friendIDs(of: "arsalan") == ["kush"])
    #expect(!model.canAdd)  // "not-an-email" is still in the field
  }

  @Test func youNeedANameBeforeAddingFriends() async throws {
    let world = Self.team()
    let services = services("new", world, email: "new@wisc.edu")
    await #expect(throws: FriendError.needsName) {
      _ = try await services.friends.addFriend(email: "kush@wisc.edu")
    }
    #expect(world.people.friendIDs(of: "kush") == ["arsalan"])
  }

  @Test func removingAFriendRemovesBothSides() async {
    let world = Self.team()
    let mine = FriendsViewModel(userID: "kush", services: services("kush", world))
    let task = Task { await mine.start() }
    defer { task.cancel() }
    await waitUntil { mine.friends.count == 1 }

    await mine.removeTapped(id: "arsalan")
    #expect(mine.friends.isEmpty)
    #expect(mine.message != nil)
    #expect(world.people.friendIDs(of: "arsalan").isEmpty)
    #expect(world.people.friendIDs(of: "kush").isEmpty)
  }

  @Test func friendsCannotBeChangedOfflineOrSignedOut() async throws {
    let world = Self.team()
    let offline = services("arsalan", world, connectivity: FakeConnectivityMonitor(isOnline: false))
    await #expect(throws: FriendError.offline) {
      _ = try await offline.friends.addFriend(email: "vincent@wisc.edu")
    }
    await #expect(throws: FriendError.offline) {
      try await offline.friends.removeFriend(id: "kush")
    }

    #expect(
      await firstError(of: services(nil, world).friends.friends(userID: "arsalan"))
        == .unauthenticated)
    #expect(world.people.friendIDs(of: "arsalan") == ["kush"])
  }

  @Test func signingOutEndsTheFriendsStreamAndRemovesItsListener() async throws {
    let world = Self.team()
    let auth = FakeAuthService(currentUserID: "arsalan", currentUserEmail: "arsalan@wisc.edu")
    let services = AppServices.fake(auth: auth, database: world.sessions, people: world.people)
    var friends = services.friends.friends(userID: "arsalan").makeAsyncIterator()
    #expect(try await friends.next()?.map(\.userId) == ["kush"])
    #expect(world.people.listenerCount == 1)

    try auth.signOut()
    do {
      _ = try await friends.next()
      Issue.record("The stream should end when the user signs out")
    } catch {
      #expect(error as? FriendError == .unauthenticated)
    }
    for _ in 0..<200 where world.people.listenerCount > 0 {
      try? await Task.sleep(for: .milliseconds(5))
    }
    #expect(world.people.listenerCount == 0)
  }

  // MARK: Adding friends to a new session (AC-20)

  @Test func pickedFriendsBecomeParticipantsAndSeeTheSession() async throws {
    let world = Self.team()
    try world.people.link("arsalan", "vincent")
    let model = StartSessionViewModel(services: services("arsalan", world), userID: "arsalan")
    let task = Task { await model.observeFriends() }
    defer { task.cancel() }
    await waitUntil { model.friends.count == 2 }
    #expect(model.friends.map(\.displayName) == ["Kush", "Vincent"])

    model.toggleFriend(id: "kush")
    model.toggleFriend(id: "vincent")
    model.toggleFriend(id: "vincent")
    model.toggleFriend(id: "stranger")  // not a friend: ignored
    #expect(model.selectedFriendIDs == ["kush"])

    model.name = "Study group"
    await model.createTapped()
    let session = try #require(model.createdSession)
    #expect(session.code.count == 6)  // the code and Send Invite still work for everyone else
    #expect(model.addedFriends.map(\.userId) == ["kush"])
    #expect(model.failedFriendCount == 0)
    #expect(world.sessions.session(id: session.id)?.participantIds == ["arsalan", "kush"])

    // Kush sees it on Home without a code; Vincent doesn't.
    var kushHome = services("kush", world).sessions.sessions(for: "kush").makeAsyncIterator()
    #expect(try await kushHome.next()?.map(\.id) == [session.id])
    var vincentHome = services("vincent", world).sessions.sessions(for: "vincent")
      .makeAsyncIterator()
    #expect(try await vincentHome.next()?.isEmpty == true)

    model.toggleFriend(id: "vincent")  // too late: the session exists
    #expect(model.selectedFriendIDs == ["kush"])
  }

  @Test func aFriendWhoCannotBeAddedIsCountedAndTheSessionIsStillCreated() async throws {
    let world = Self.team()
    let model = StartSessionViewModel(
      services: services("arsalan", world), userID: "arsalan", selectedFriendIDs: ["kush"])
    let task = Task { await model.observeFriends() }
    await waitUntil { model.friends.count == 1 }
    #expect(model.selectedFriendIDs == ["kush"])  // preselected from the Friends tab

    // Kush removes Arsalan after the list loaded and before it refreshes (the listener is
    // stopped here), so the add is refused.
    task.cancel()
    await task.value
    world.people.unlink("kush", "arsalan")
    model.name = "Study group"
    await model.createTapped()
    let session = try #require(model.createdSession)
    #expect(model.addedFriends.isEmpty)
    #expect(model.failedFriendCount == 1)
    #expect(world.sessions.session(id: session.id)?.participantIds == ["arsalan"])
  }

  @Test func picksOfRemovedFriendsAreDropped() async throws {
    let world = Self.team()
    let model = StartSessionViewModel(
      services: services("arsalan", world), userID: "arsalan",
      selectedFriendIDs: ["kush", "vincent"])
    let task = Task { await model.observeFriends() }
    defer { task.cancel() }
    // Vincent isn't a friend, so the preselection keeps only Kush.
    await waitUntil { model.friends.count == 1 }
    #expect(model.selectedFriendIDs == ["kush"])

    world.people.unlink("kush", "arsalan")
    await waitUntil { model.friends.isEmpty }
    #expect(model.selectedFriendIDs.isEmpty)
  }

  @Test func onlyTheHostCanAddAndOnlyTheirFriends() async throws {
    let world = Self.team()
    let host = services("arsalan", world)
    let session = try await host.sessions.createSession(
      name: "Study", grid: GridSpec(timeZoneID: "America/Chicago", startDate: "2026-12-07"))

    await #expect(throws: SessionError.noAccess) {
      try await host.sessions.addParticipant(sessionID: session.id, userID: "vincent")
    }
    _ = try await services("vincent", world).sessions.joinSession(code: session.code)
    try world.people.link("vincent", "kush")
    await #expect(throws: SessionError.noAccess) {
      try await services("vincent", world).sessions.addParticipant(
        sessionID: session.id, userID: "kush")
    }
    await #expect(throws: SessionError.invalidInput) {
      try await host.sessions.addParticipant(sessionID: session.id, userID: "arsalan")
    }
    try await host.sessions.addParticipant(sessionID: session.id, userID: "kush")
    try await host.sessions.addParticipant(sessionID: session.id, userID: "kush")  // no duplicate
    #expect(
      world.sessions.session(id: session.id)?.participantIds == ["arsalan", "vincent", "kush"])
  }
}
