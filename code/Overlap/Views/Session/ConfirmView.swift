import SwiftUI

struct ConfirmView: View {
    @EnvironmentObject private var backend: SessionStore
    var sessionID: UUID
    var slot: TimeSlot
    @Binding var path: [Route]
    @State private var message = ""
    @State private var sent = false
    var body: some View {
        if let session = backend.session(sessionID) {
            Page {
                if sent {
                    Label("Session confirmed", systemImage: "checkmark.circle.fill").font(.title2.bold())
                }
                Card {
                    Text(session.chosenTime == nil ? "CHOSEN TIME" : "CONFIRMED TIME").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    Text((session.chosenTime ?? slot).label(minutes: session.minutes)).font(.title2.bold())
                    Text(session.name).font(.headline)
                    Note(text: "Once confirmed, this time is busy in your other sessions.", symbol: "lock")
                }
                if session.chosenTime == nil && session.hostID == backend.userID {
                    Button("Change time") { path.removeLast() }.buttonStyle(ActionStyle(primary: false))
                }
                SectionTitle(text: "Participants")
                Card {
                    ForEach(session.participants) { person in
                        Text(person.name).frame(minHeight: 32)
                    }
                }
                if session.chosenTime == nil && session.hostID == backend.userID {
                    Field(title: "Message (optional)") { TextField("Add a note, like where to meet", text: $message, axis: .vertical).lineLimit(3...6) }
                    Button("Confirm session") {
                        backend.confirm(slot, for: sessionID, message: message)
                        sent = true
                    }.buttonStyle(ActionStyle())
                } else {
                    if !session.message.isEmpty { Card { Text("Message").font(.headline); Text(session.message) } }
                    Button("Done") { path = [] }.buttonStyle(ActionStyle())
                }
            }.navigationTitle("Confirm time")
        }
    }
}
