import SwiftUI

// T-29 accessibility pass (secondary text, disabled buttons, 48 pt targets): Claude Code
// (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

enum Palette {
    static let background = Color(uiColor: .systemBackground)
    static let surface = Color(uiColor: .secondarySystemBackground)
    static let ink = Color.primary
    static let border = Color.primary.opacity(0.22)
    /// Secondary text. The system `.secondary` style is about 3.4:1 on white, below the 4.5:1
    /// AC-16 needs, so this named color is used instead (design.md §2.3).
    static let secondaryInk = Color("SecondaryText")
}

extension View {
    /// Grows a small control to the 48 × 48 pt minimum (QR-03) and makes the whole area tappable.
    /// Apply it to a button's label, not the button, so the hit area grows too.
    func tapTarget() -> some View {
        frame(minWidth: 48, minHeight: 48).contentShape(Rectangle())
    }
}

struct ActionStyle: ButtonStyle {
    var primary = true
    /// Every disabled action looks the same: a gray card with a dashed border. Its text keeps
    /// 4.5:1 contrast instead of fading, so views don't add their own opacity (T-29).
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        let filled = primary && isEnabled
        return configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(14)
            .foregroundStyle(isEnabled ? (filled ? Palette.background : Palette.ink) : Palette.secondaryInk)
            .background(
                isEnabled ? (filled ? Palette.ink : Palette.background) : Palette.surface,
                in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14).strokeBorder(
                    isEnabled ? Palette.ink.opacity(filled ? 0 : 0.55) : Palette.border,
                    style: StrokeStyle(lineWidth: 1.5, dash: isEnabled ? [] : [6, 4])))
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

struct Page<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) { content }
                .padding(24).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .background(Palette.background)
        .scrollDismissesKeyboard(.interactively)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct Field<Content: View>: View {
    var title: String
    /// Focuses the field when the box around it is tapped, so the whole 54 pt box is the target.
    var onTap: (() -> Void)? = nil
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            // The field itself fills the box, so tapping anywhere in it focuses the field.
            content.frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, 14).padding(.vertical, 3)
                .background(Palette.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Palette.border, lineWidth: 1.5))
                .contentShape(RoundedRectangle(cornerRadius: 12))
                .onTapGesture { onTap?() }
        }
    }
}

/// An HStack that becomes a VStack from the xxLarge text size up. `ViewThatFits` is not used
/// for this because the accessibility audit found its text doesn't scale fully (T-29).
struct AdaptiveStack<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var body: some View {
        if dynamicTypeSize >= .xxLarge {
            VStack(alignment: .leading, spacing: spacing) { content }
        } else {
            HStack(spacing: spacing) { content }
        }
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading).padding(18)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.border))
    }
}

struct Note: View {
    var text: String
    var symbol = "info.circle"
    var body: some View {
        Label(text, systemImage: symbol).font(.subheadline).foregroundStyle(Palette.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct SectionTitle: View {
    var text: String
    var body: some View { Text(text).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader) }
}

struct CodeCard: View {
    var code: String
    @State private var copied = false
    var body: some View {
        Field(title: "Session code") {
            HStack {
                Text(code).font(.title2.monospaced().weight(.bold)).tracking(4).textSelection(.enabled)
                Spacer()
                Button { UIPasteboard.general.string = code; copied = true } label: {
                    Image(systemName: copied ? "checkmark" : "square.on.square").tapTarget()
                }.accessibilityLabel(copied ? "Code copied" : "Copy session code")
            }
        }
    }
}

struct InviteSheet: UIViewControllerRepresentable {
    var message: String
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [message], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) { }
}
