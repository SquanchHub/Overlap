// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
/// The 0–4 shade of a Group-mode cell (T-21). See design.md §2.3 and §5.2.
public enum HeatLevel {
  /// 0 when `count` is 0 (or nobody is in the session); otherwise 1...4 by
  /// `count / participantCount`: up to 25% → 1, up to 50% → 2, up to 75% → 3, else 4.
  /// Integer math only, so the bucket boundaries are exact.
  public static func level(count: Int, participantCount: Int) -> Int {
    guard count > 0, participantCount > 0 else { return 0 }
    if count * 4 <= participantCount { return 1 }
    if count * 2 <= participantCount { return 2 }
    if count * 4 <= participantCount * 3 { return 3 }
    return 4
  }
}
