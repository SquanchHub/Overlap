import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The form used to look an account up by email (T-35, AC-19; design.md §4.10). Firebase
/// Authentication stores sign-in emails in lowercase, so the index is keyed the same way.
public enum EmailAddress {
  /// Trimmed and lowercased; `nil` unless it has exactly one "@" with text on both sides, a dot
  /// in the domain, no spaces, and no "/" (which can't appear in a Firestore document ID).
  public static func normalize(_ raw: String) -> String? {
    let email = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let parts = email.split(separator: "@", omittingEmptySubsequences: false)
    guard parts.count == 2, !parts[0].isEmpty, parts[1].contains("."),
      !parts[1].hasPrefix("."), !parts[1].hasSuffix("."),
      !email.contains(where: { $0.isWhitespace || $0 == "/" }),
      email.utf8.count <= 254
    else { return nil }
    return email
  }
}
