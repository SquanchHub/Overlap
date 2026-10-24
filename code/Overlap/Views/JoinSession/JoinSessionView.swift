import SwiftUI

struct JoinSessionView: View {
    @EnvironmentObject private var backend: SessionStore
    var initialCode: String
    @Binding var path: [Route]
    @Binding var tab: Int
    @State private var code = ""
    private var match: PlanningSession? { backend.lookup(code) }
    var body: some View {
        Page {
            Text("Enter the code your host shared, or open their invite link and it fills in for you.").foregroundStyle(.secondary)
            Field(title: "Session code") {
                TextField("ABC123", text: $code).font(.title2.monospaced().weight(.semibold)).tracking(4)
                    .textInputAutocapitalization(.characters).autocorrectionDisabled().submitLabel(.go)
            }
            if let match {
                Card {
                    Text(match.name).font(.title3.bold())
                    Text("Hosted by \(match.hostName) · \(match.dateRange)").foregroundStyle(.secondary)
                    Label("\(match.participants.count) joined", systemImage: "person.2").font(.subheadline)
                }
            } else if code.count >= 6 {
                Note(text: "No session uses this code. Check it with your host, or open their invite link.", symbol: "exclamationmark.circle")
            }
            Card {
                Text("You can join more than one session at a time.").font(.subheadline)
                Button("See my sessions") { path = []; tab = 2 }.frame(minHeight: 48)
            }
            Button("Join session") {
                guard let match else { return }
                backend.join(match.id)
                path.append(.times(match.id))
            }.buttonStyle(ActionStyle()).disabled(match == nil).opacity(match == nil ? 0.4 : 1)
        }.navigationTitle("Join session")
            .onAppear { if code.isEmpty { code = initialCode } }
            .onChange(of: code) { _, value in code = String(value.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6)) }
    }
}
