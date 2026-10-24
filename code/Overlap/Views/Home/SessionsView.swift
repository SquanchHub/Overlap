import SwiftUI

struct SessionsView: View {
    @EnvironmentObject private var backend: SessionStore
    @Binding var path: [Route]
    var body: some View {
        Page {
            Text("My sessions").font(.largeTitle.bold())
            Text("You can be in several sessions at once. Each one keeps its own free times.").foregroundStyle(.secondary)
            if backend.mySessions.isEmpty { Card { Text("No sessions yet").font(.headline); Text("Start something new, or join with a code.") } }
            ForEach(backend.mySessions) { session in
                Button { path.append(route(for: session, userID: backend.userID)) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        SessionRow(session: session, userID: backend.userID)
                        if let slot = session.chosenTime, let conflict = backend.mySessions.first(where: { other in
                            guard other.id != session.id, let chosen = other.chosenTime else { return false }
                            return slot.date < chosen.date.addingTimeInterval(Double(other.minutes) * 60) && chosen.date < slot.date.addingTimeInterval(Double(session.minutes) * 60)
                        }) { Note(text: "Same time as \(conflict.name)", symbol: "exclamationmark.circle") }
                    }
                }.buttonStyle(.plain)
            }
            Card {
                Text("How your sessions fit together").font(.headline)
                Note(text: "Free times you mark apply to that session only.", symbol: "checkmark.circle")
                Note(text: "A confirmed event is busy in your other sessions.", symbol: "lock")
            }
            Button("Join another") { path.append(.join("")) }.buttonStyle(ActionStyle(primary: false))
            Button("Start a session") { path.append(.start([])) }.buttonStyle(ActionStyle())
        }
    }
}
