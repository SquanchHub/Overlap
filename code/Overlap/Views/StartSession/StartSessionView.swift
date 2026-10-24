import SwiftUI

struct StartSessionView: View {
    @EnvironmentObject private var backend: SessionStore
    var friends: Set<String>
    @Binding var path: [Route]
    @State private var name = ""
    @State private var start = Calendar.current.startOfDay(for: .now)
    @State private var end = Calendar.current.date(byAdding: .day, value: 4, to: Calendar.current.startOfDay(for: .now))!
    @State private var minutes = 60
    @State private var sessionID: UUID?
    @State private var sharing = false
    private var valid: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var body: some View {
        Page {
            if let sessionID, let session = backend.session(sessionID) {
                SectionTitle(text: session.name)
                Text("\(session.dateRange) · \(session.minutes) minutes").foregroundStyle(.secondary)
                CodeCard(code: session.code)
                Button("Mark my times") { path.append(.times(sessionID)) }.buttonStyle(ActionStyle(primary: false))
                Button { sharing = true } label: { Label("Send invite", systemImage: "square.and.arrow.up") }.buttonStyle(ActionStyle())
                Button("See best times") { path.append(.best(sessionID)) }.buttonStyle(ActionStyle(primary: false))
            } else {
                Field(title: "Session name") { TextField("Club meeting, study group…", text: $name) }
                VStack(alignment: .leading, spacing: 16) {
                    DatePicker("From", selection: $start, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                    DatePicker("To", selection: $end, in: start...Calendar.current.date(byAdding: .day, value: 13, to: start)!, displayedComponents: .date)
                }.padding(16).background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
                Field(title: "Meeting length") {
                    Picker("Meeting length", selection: $minutes) {
                        Text("30 minutes").tag(30)
                        Text("1 hour").tag(60)
                        Text("2 hours").tag(120)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                if !friends.isEmpty { Note(text: "\(friends.count) selected friends will be included.", symbol: "person.2") }
                Button("Create session") { sessionID = backend.create(name: name, start: start, end: end, minutes: minutes, friends: friends) }
                    .buttonStyle(ActionStyle()).disabled(!valid).opacity(valid ? 1 : 0.4)
                Note(text: "Create a session to get your code, mark your times, and invite the group.")
            }
        }
        .navigationTitle("Start session")
        .onChange(of: start) { _, value in end = min(max(end, value), Calendar.current.date(byAdding: .day, value: 13, to: value)!) }
        .sheet(isPresented: $sharing, onDismiss: {
            if let sessionID { path.append(.best(sessionID)) }
        }) {
            if let sessionID, let session = backend.session(sessionID) { InviteSheet(message: session.invite) }
        }
    }
}
