import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

struct GuideView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Page {
            Text("A little less back-and-forth.").font(.title2.bold())
            VStack(spacing: 24) {
                step("1", "Start or join", "Host a session and share the code, or join one with a code.")
                step("2", "Mark your times", "Tap the hours you are free for that session.")
                step("3", "Pick a time", "Overlap ranks the best times. The host picks and confirms a time.")
            }
            SectionTitle(text: "What the buttons do")
            Card {
                guide("questionmark.circle", "Help", "Opens this guide again.")
                guide("person.crop.circle", "Account", "Privacy, appearance and reminders.")
                guide("square.on.square", "Copy code", "Copies your session code to share.")
                guide("chevron.left", "Back", "Goes to the screen before this one.")
            }
            Button("Got it") { dismiss() }.buttonStyle(ActionStyle())
        }.navigationTitle("How Overlap works")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Skip") { dismiss() } } }
    }
    private func step(_ number: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            // T-29: the number circle grows with the text; VoiceOver reads each step as one line.
            Text(number).font(.headline).frame(minWidth: 40, minHeight: 40).background(Palette.surface, in: Circle())
            VStack(alignment: .leading, spacing: 6) { Text(title).font(.headline); Text(text).foregroundStyle(Palette.secondaryInk).fixedSize(horizontal: false, vertical: true) }
            Spacer(minLength: 0)
        }.accessibilityElement(children: .combine)
    }
    private func guide(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 24).padding(.top, 4).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(text).font(.subheadline).foregroundStyle(Palette.secondaryInk) }
        }.padding(.vertical, 6)
    }
}
