import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// Rules for the name a user shows to friends (T-35, AC-18; design.md §4.10).
public enum DisplayName {
  public static let maxLength = 40

  /// Trims the name and collapses runs of spaces; `nil` if nothing is left or it's too long.
  public static func normalize(_ raw: String) -> String? {
    let words = raw.split(whereSeparator: { $0.isWhitespace })
    let name = words.joined(separator: " ")
    guard !name.isEmpty, name.count <= maxLength else { return nil }
    return name
  }

  /// A starting suggestion from the email ("jane.doe@wisc.edu" → "Jane Doe"), or "" if none.
  public static func suggestion(fromEmail email: String?) -> String {
    guard let local = email?.split(separator: "@").first else { return "" }
    let words = local.split(whereSeparator: { ".-_+".contains($0) || $0.isNumber })
    return normalize(words.map { $0.capitalized }.joined(separator: " ")) ?? ""
  }
}
