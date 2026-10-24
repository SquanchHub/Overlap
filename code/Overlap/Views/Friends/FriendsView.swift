import SwiftUI

struct FriendsView: View {
    @EnvironmentObject private var backend: SessionStore
    @Binding var path: [Route]
    @State private var selected: Set<String> = []
    var body: some View {
        Page {
            Text("Friends").font(.largeTitle.bold())
            Text("Plan again with people from your sessions.").foregroundStyle(.secondary)
            if backend.friends.isEmpty {
                Card {
                    Label("No friends yet", systemImage: "person.2").font(.headline)
                    Text("People you plan with will appear here.").font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                SectionTitle(text: "Pick friends to plan with")
                ForEach(backend.friends) { friend in
                    Button { if !selected.insert(friend.id).inserted { selected.remove(friend.id) } } label: {
                        Card {
                            HStack(spacing: 12) {
                                Image(systemName: selected.contains(friend.id) ? "checkmark.circle.fill" : "circle")
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(friend.name).font(.headline)
                                    Text("\(friend.sharedSessions) shared \(friend.sharedSessions == 1 ? "session" : "sessions")").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                            }.frame(minHeight: 36)
                        }.overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected.contains(friend.id) ? Palette.ink : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityAddTraits(selected.contains(friend.id) ? .isSelected : [])
                }
                Button("Start session with these friends") { path.append(.start(selected)) }
                    .buttonStyle(ActionStyle()).disabled(selected.isEmpty).opacity(selected.isEmpty ? 0.4 : 1)
            }
        }
    }
}
