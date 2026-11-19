import Foundation
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
@MainActor
struct InviteRoutingStateTests {
  @Test func signedOutLinkWaitsForSignInAndIsConsumedOnce() throws {
    let routing = InviteRoutingState()
    let url = try #require(URL(string: "overlap://join?code=k7m-q2x"))
    #expect(routing.receive(url, isSignedIn: false) == nil)
    #expect(routing.pendingInviteCode == "K7MQ2X")
    #expect(routing.takePendingInvite() == "K7MQ2X")
    #expect(routing.pendingInviteCode == nil)
    #expect(routing.takePendingInvite() == nil)
  }

  @Test func signedInLinkRoutesImmediatelyWithoutPendingState() throws {
    let routing = InviteRoutingState()
    let url = try #require(URL(string: "overlap://join?code=K7MQ2X"))
    #expect(routing.receive(url, isSignedIn: true) == "K7MQ2X")
    #expect(routing.pendingInviteCode == nil)
  }

  @Test func invalidLinksDoNotClobberAPendingInvite() throws {
    let routing = InviteRoutingState()
    _ = routing.receive(try #require(URL(string: "overlap://join?code=K7MQ2X")), isSignedIn: false)
    for raw in [
      "https://join?code=234567", "overlap://other?code=234567", "overlap://join",
      "overlap://join?code=O0O0O0",
    ] {
      #expect(routing.receive(try #require(URL(string: raw)), isSignedIn: false) == nil)
      #expect(routing.pendingInviteCode == "K7MQ2X")
    }
  }

  @Test func latestValidInviteReplacesAnEarlierPendingOne() throws {
    let routing = InviteRoutingState()
    _ = routing.receive(try #require(URL(string: "overlap://join?code=K7MQ2X")), isSignedIn: false)
    _ = routing.receive(try #require(URL(string: "overlap://join?code=234567")), isSignedIn: false)
    #expect(routing.takePendingInvite() == "234567")
  }

  @Test func signOutClearsThePendingInvite() throws {
    let routing = InviteRoutingState()
    _ = routing.receive(try #require(URL(string: "overlap://join?code=K7MQ2X")), isSignedIn: false)
    routing.clear()
    #expect(routing.takePendingInvite() == nil)
  }
}
