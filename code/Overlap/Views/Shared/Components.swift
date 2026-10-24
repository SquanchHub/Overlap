import SwiftUI

enum Palette {
    static let background = Color(uiColor: .systemBackground)
    static let surface = Color(uiColor: .secondarySystemBackground)
    static let ink = Color.primary
    static let border = Color.primary.opacity(0.22)
}

struct ActionStyle: ButtonStyle {
    var primary = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(14)
            .foregroundStyle(primary ? Palette.background : Palette.ink)
            .background(primary ? Palette.ink : Palette.background, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.ink.opacity(primary ? 0 : 0.55), lineWidth: 1.5))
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
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            content.padding(14).frame(minHeight: 54)
                .background(Palette.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Palette.border, lineWidth: 1.5))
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
        Label(text, systemImage: symbol).font(.subheadline).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct SectionTitle: View {
    var text: String
    var body: some View { Text(text).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader) }
}

struct SessionRow: View {
    var session: PlanningSession
    var userID: String
    var body: some View {
        Card {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top) { Text(session.name).font(.headline); Spacer(); badge }
                VStack(alignment: .leading, spacing: 8) { Text(session.name).font(.headline); badge }
            }
            Text(session.chosenTime?.label(minutes: session.minutes) ?? "\(session.dateRange) · \(session.responseCount) of \(session.participants.count) responded")
                .font(.subheadline).foregroundStyle(.secondary)
        }.foregroundStyle(.primary)
    }
    private var badge: some View {
        Text(session.status(for: userID)).font(.caption.weight(.semibold))
            .padding(.horizontal, 9).padding(.vertical, 5)
            .overlay(Capsule().strokeBorder(Palette.border))
    }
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
                    Image(systemName: copied ? "checkmark" : "square.on.square").frame(width: 48, height: 48)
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
