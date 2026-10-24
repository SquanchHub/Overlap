import SwiftUI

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
            Text(number).font(.headline).frame(width: 40, height: 40).background(Palette.surface, in: Circle())
            VStack(alignment: .leading, spacing: 6) { Text(title).font(.headline); Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            Spacer(minLength: 0)
        }
    }
    private func guide(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 24).padding(.top, 4).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(text).font(.subheadline).foregroundStyle(.secondary) }
        }.padding(.vertical, 6)
    }
}
