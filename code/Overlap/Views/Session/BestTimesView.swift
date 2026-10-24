import SwiftUI

struct BestTimesView: View {
    @EnvironmentObject private var backend: SessionStore
    var sessionID: UUID
    @Binding var path: [Route]
    @State private var selected: TimeSlot?
    var body: some View {
        if let session = backend.session(sessionID) {
            let recommendations = session.recommendations(excluding: backend.busySlots(except: sessionID))
            Page {
                Text(session.name).font(.title2.bold())
                Text("Session code · \(session.code)").font(.subheadline.monospaced()).foregroundStyle(.secondary)
                Card {
                    HStack { Text("\(session.responseCount) of \(session.participants.count) responded").font(.headline); Spacer(); Text("\(session.responseCount * 100 / max(1, session.participants.count))%") }
                    ProgressView(value: Double(session.responseCount), total: Double(max(1, session.participants.count)))
                    ForEach(session.participants) { person in
                        HStack { Text(person.name); Spacer(); Label(person.times == nil ? "Waiting" : "Responded", systemImage: person.times == nil ? "clock" : "checkmark.circle") }.font(.subheadline).padding(.vertical, 4)
                    }
                }
                SectionTitle(text: "Ranked by who is free")
                if recommendations.isEmpty {
                    Card { Text(session.responseCount == 0 ? "No responses yet" : "No shared free times yet").font(.headline); Text("Best times appear once someone marks free times that are not already busy.").foregroundStyle(.secondary) }
                }
                ForEach(Array(recommendations.enumerated()), id: \.element.slot) { index, option in
                    Button { selected = option.slot } label: {
                        Card {
                            HStack(alignment: .top) {
                                Text("#\(index + 1) · \(option.slot.label(minutes: session.minutes))").font(.headline)
                                Spacer()
                                Image(systemName: selected == option.slot ? "largecircle.fill.circle" : "circle")
                            }
                            Text("\(option.count) of \(session.responseCount) responders free").font(.subheadline)
                            if option.count == session.responseCount { Label("Everyone so far", systemImage: "checkmark").font(.caption.weight(.semibold)) }
                            else {
                                Text("Busy: " + session.participants.filter { $0.times != nil && $0.times?.contains(option.slot) != true }.map(\.name).joined(separator: ", ")).font(.caption).foregroundStyle(.secondary)
                            }
                        }.overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected == option.slot ? Palette.ink : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityAddTraits(selected == option.slot ? .isSelected : [])
                }
                Button("Edit my times") { path.append(.times(sessionID)) }.buttonStyle(ActionStyle(primary: false))
                ShareLink(item: session.invite) { Text("Remind people who have not responded") }.buttonStyle(ActionStyle(primary: false))
                if session.hostID == backend.userID {
                    Button("Pick this time") { if let selected { path.append(.confirm(sessionID, selected)) } }.buttonStyle(ActionStyle()).disabled(selected == nil).opacity(selected == nil ? 0.4 : 1)
                } else { Note(text: "\(session.hostName) will pick the final time. You can update your availability any time.") }
            }.navigationTitle("Best times")
                .onAppear {
                    let stillRecommended = selected.map { slot in recommendations.contains { $0.slot == slot } } ?? false
                    if !stillRecommended { selected = recommendations.first?.slot }
                }
        }
    }
}
