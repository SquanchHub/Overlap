import Testing
import UIKit

@testable import Overlap

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// T-29 (AC-16): every text color the app draws meets 4.5:1 on the fill behind it, in light,
/// dark, and both Increase Contrast variants (design.md §2.3 Color and contrast).
@MainActor
struct ColorContrastTests {
  private static let appearances: [(String, UITraitCollection)] = [
    ("light", traits(.light, .normal)), ("dark", traits(.dark, .normal)),
    ("light high", traits(.light, .high)), ("dark high", traits(.dark, .high)),
  ]

  private static func traits(_ style: UIUserInterfaceStyle, _ contrast: UIAccessibilityContrast)
    -> UITraitCollection
  {
    UITraitCollection { traits in
      traits.userInterfaceStyle = style
      traits.accessibilityContrast = contrast
    }
  }

  private func named(_ name: String) throws -> UIColor {
    try #require(UIColor(named: name, in: Bundle(for: SessionStore.self), compatibleWith: nil))
  }

  /// WCAG 2.x relative luminance of an opaque color.
  private func luminance(_ color: UIColor) -> Double {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func channel(_ value: CGFloat) -> Double {
      let value = Double(value)
      return value <= 0.039_28 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
  }

  /// Text color composited over the fill, then compared with it.
  private func ratio(_ text: UIColor, on fill: UIColor, _ traits: UITraitCollection) -> Double {
    let fill = fill.resolvedColor(with: traits)
    let text = text.resolvedColor(with: traits)
    var (fr, fg, fb, fa): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
    var (tr, tg, tb, ta): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
    fill.getRed(&fr, green: &fg, blue: &fb, alpha: &fa)
    text.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
    let blended = UIColor(
      red: tr * ta + fr * (1 - ta), green: tg * ta + fg * (1 - ta), blue: tb * ta + fb * (1 - ta),
      alpha: 1)
    let lighter = max(luminance(blended), luminance(fill))
    let darker = min(luminance(blended), luminance(fill))
    return (lighter + 0.05) / (darker + 0.05)
  }

  private func expectContrast(_ text: UIColor, _ textName: String, on fills: [(String, UIColor)]) {
    for (fillName, fill) in fills {
      for (appearance, traits) in Self.appearances {
        let value = ratio(text, on: fill, traits)
        #expect(
          value >= 4.5,
          "\(textName) on \(fillName) (\(appearance)) is \(value.formatted(.number.precision(.fractionLength(2)))):1"
        )
      }
    }
  }

  @Test func primaryTextIsReadableOnEveryGridFill() throws {
    let fills = try ["SlotEmpty", "SlotSelected", "Heat0", "Heat1", "Heat2", "Heat3", "Heat4"]
      .map { ($0, try named($0)) }
    expectContrast(.label, "label", on: fills)
  }

  @Test func secondaryTextIsReadableOnPagesAndCards() throws {
    let fills: [(String, UIColor)] = [
      ("systemBackground", .systemBackground),
      ("secondarySystemBackground", .secondarySystemBackground),
    ]
    expectContrast(try named("SecondaryText"), "SecondaryText", on: fills)
  }

  @Test func primaryButtonTextIsReadable() {
    // ActionStyle(primary: true) draws the background color on the label color.
    expectContrast(.systemBackground, "systemBackground", on: [("label", .label)])
  }
}
