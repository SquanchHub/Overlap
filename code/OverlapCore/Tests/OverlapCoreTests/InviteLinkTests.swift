// AI assistance: docs/ai-assistance/2026-11-18-zachary-fitzpatrick-t19-session-models-tests.md.

import Foundation
import Testing
@testable import OverlapCore

@Test func inviteLinkURLRoundTrip() {
    let url = InviteLink.url(code: "K7MQ2X")
    #expect(url.absoluteString == "overlap://join?code=K7MQ2X")

    // Verify code extraction from valid invite URL
    let extracted = InviteLink.code(from: url)
    #expect(extracted == "K7MQ2X")
}

@Test func inviteLinkNormalizedCodeHandling() {
    let url = InviteLink.url(code: "k7m-q2x")
    #expect(url.absoluteString == "overlap://join?code=K7MQ2X")
}

@Test func inviteLinkInvalidURLs() {
    // Verify rejection of wrong schemes, hosts, missing codes, or invalid characters
    let wrongScheme = URL(string: "http://join?code=K7MQ2X")!
    #expect(InviteLink.code(from: wrongScheme) == nil)

    let wrongHost = URL(string: "overlap://start?code=K7MQ2X")!
    #expect(InviteLink.code(from: wrongHost) == nil)

    let missingCode = URL(string: "overlap://join")!
    #expect(InviteLink.code(from: missingCode) == nil)

    let invalidCode = URL(string: "overlap://join?code=O0O0O0")!
    #expect(InviteLink.code(from: invalidCode) == nil)
}

@Test func inviteLinkMessageFormat() {
    let message = InviteLink.message(eventName: "Game Night", code: "K7MQ2X")
    let expected = """
    Join "Game Night" on Overlap!
    Session code: K7MQ2X
    Or open: overlap://join?code=K7MQ2X
    """
    #expect(message == expected)
}
