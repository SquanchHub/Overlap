// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
import Foundation
import Testing

@testable import OverlapCore

/// T-35: display names, email lookup keys, and the friends documents (design.md §4.10).
struct FriendsCoreTests {
  @Test func displayNamesAreTrimmedAndSpacesCollapsed() {
    #expect(DisplayName.normalize("  Arsalan   Ahmad \n") == "Arsalan Ahmad")
    #expect(DisplayName.normalize("Zoë") == "Zoë")
    #expect(DisplayName.normalize("") == nil)
    #expect(DisplayName.normalize("   \t ") == nil)
  }

  @Test func displayNamesAreAtMostFortyCharacters() {
    let forty = String(repeating: "a", count: 40)
    #expect(DisplayName.normalize(forty) == forty)
    #expect(DisplayName.normalize(forty + "b") == nil)
    // Collapsing spaces happens before the length check.
    #expect(DisplayName.normalize("a" + String(repeating: " ", count: 50) + "b") == "a b")
  }

  @Test func suggestionsComeFromTheEmail() {
    #expect(DisplayName.suggestion(fromEmail: "jane.doe@wisc.edu") == "Jane Doe")
    #expect(DisplayName.suggestion(fromEmail: "ahmad34@wisc.edu") == "Ahmad")
    #expect(DisplayName.suggestion(fromEmail: "kush_arora+test@gmail.com") == "Kush Arora Test")
    #expect(DisplayName.suggestion(fromEmail: "1234@wisc.edu") == "")
    #expect(DisplayName.suggestion(fromEmail: nil) == "")
  }

  @Test func emailsAreTrimmedAndLowercased() {
    #expect(EmailAddress.normalize("  Jane.Doe@WISC.edu ") == "jane.doe@wisc.edu")
    #expect(EmailAddress.normalize("a@b.co") == "a@b.co")
  }

  @Test func malformedEmailsAreRejected() {
    for bad in [
      "", "jane", "@wisc.edu", "jane@", "jane@wisc", "a@@b.com", "a b@c.com", "a@b.com.",
      "a@.com", "a/b@c.com", "x@y@z.com",
    ] {
      #expect(EmailAddress.normalize(bad) == nil, "\(bad) should be rejected")
    }
    let long = String(repeating: "a", count: 250) + "@b.com"
    #expect(EmailAddress.normalize(long) == nil)
  }

  @Test func friendsAreSortedByNameThenIDWithoutDuplicates() {
    let list = FriendList.sorted([
      UserProfile(userId: "c", displayName: "zach"),
      UserProfile(userId: "b", displayName: "Kush"),
      UserProfile(userId: "a", displayName: "kush"),
      UserProfile(userId: "b", displayName: "Kush"),
      UserProfile(userId: "d", displayName: "Arsalan"),
    ])
    #expect(list.map(\.userId) == ["d", "a", "b", "c"])
  }

  @Test func profilesAndFriendLinksRoundTripThroughJSON() throws {
    let profile = UserProfile(userId: "u1", displayName: "Arsalan")
    #expect(profile.id == "u1")
    let decoded = try JSONDecoder().decode(
      UserProfile.self, from: JSONEncoder().encode(profile))
    #expect(decoded == profile)

    let link = FriendLink(friendId: "u2", addedAt: Date(timeIntervalSince1970: 1_800_000_000))
    let decodedLink = try JSONDecoder().decode(FriendLink.self, from: JSONEncoder().encode(link))
    #expect(decodedLink == link)
    let keys =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(profile)) as? [String: Any]
    #expect(Set(keys?.keys ?? [:].keys) == ["userId", "displayName"])
  }
}
