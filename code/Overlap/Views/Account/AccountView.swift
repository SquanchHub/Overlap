import SwiftUI

struct AccountView: View {
    @EnvironmentObject private var backend: SessionStore
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 6) {
                Text(backend.firstName).font(.title2.bold())
                Text(backend.email ?? backend.userID).foregroundStyle(.secondary)
            }
            SectionTitle(text: "Privacy")
            Card {
                Label("Only busy or free", systemImage: "lock.shield").font(.headline)
                Text("People in your sessions see your availability, never event titles.").font(.subheadline).foregroundStyle(.secondary)
            }
            SectionTitle(text: "Appearance")
            Card {
                ForEach(["Light", "Dark", "Match iPhone"], id: \.self) { option in
                    Button { backend.appearance = option } label: {
                        HStack { Text(option); Spacer(); Image(systemName: backend.appearance == option ? "largecircle.fill.circle" : "circle") }.frame(minHeight: 48)
                    }.accessibilityAddTraits(backend.appearance == option ? .isSelected : [])
                }
            }
            Card {
                Toggle("Remind me before events", isOn: $backend.reminders).frame(minHeight: 48)
                Text("Show a reminder 15 minutes before an event.").font(.subheadline).foregroundStyle(.secondary)
            }
            Button("Sign out") { backend.signOut() }.buttonStyle(ActionStyle(primary: false))
        }.navigationTitle("Account & privacy")
    }
}
