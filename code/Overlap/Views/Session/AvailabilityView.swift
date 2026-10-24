import SwiftUI

struct AvailabilityView: View {
    @EnvironmentObject private var backend: SessionStore
    var sessionID: UUID
    @Binding var path: [Route]
    @Environment(\.dismiss) private var dismiss
    @State private var dayIndex = 0
    @State private var selection: Set<TimeSlot> = []
    @State private var loaded = false
    var body: some View {
        if let session = backend.session(sessionID) {
            let day = session.days[min(dayIndex, session.days.count - 1)]
            let busy = backend.busySlots(except: sessionID)
            Page {
                SectionTitle(text: session.name)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(session.days.enumerated()), id: \.offset) { index, date in
                            Button { dayIndex = index } label: {
                                VStack(spacing: 6) { Text(date.formatted(.dateTime.weekday(.abbreviated))); Text(date.formatted(.dateTime.day())).font(.title3.bold()) }
                                    .frame(minWidth: 48, minHeight: 60).padding(8)
                                    .background(index == dayIndex ? Palette.surface : Palette.background, in: RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(index == dayIndex ? Palette.ink : Palette.border, lineWidth: index == dayIndex ? 2 : 1))
                            }.accessibilityLabel(date.formatted(date: .complete, time: .omitted)).accessibilityAddTraits(index == dayIndex ? .isSelected : [])
                        }
                    }.padding(2)
                }
                ViewThatFits {
                    HStack(spacing: 16) { legend }
                    VStack(alignment: .leading, spacing: 8) { legend }
                }.font(.caption)
                Card { Note(text: "Free times here are for this session only. Once an event is confirmed, that time is busy in your other sessions.") }
                VStack(spacing: 8) {
                    ForEach(9..<(session.minutes == 120 ? 20 : 21), id: \.self) { hour in
                        let slot = TimeSlot(day: day, hour: hour)
                        let blocked = busy.contains(slot)
                        let selected = selection.contains(slot) && !blocked
                        Button {
                            if !selection.insert(slot).inserted { selection.remove(slot) }
                        } label: {
                            HStack {
                                Text(slot.date.formatted(date: .omitted, time: .shortened)).fontWeight(.semibold)
                                Spacer()
                                Label(blocked ? "Busy" : selected ? "Free" : "Not free", systemImage: blocked ? "calendar" : selected ? "checkmark.circle.fill" : "circle")
                                    .font(.subheadline)
                            }.padding(16).frame(minHeight: 56)
                                .background(selected ? Palette.ink.opacity(0.08) : blocked ? Palette.surface : Palette.background, in: RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(selected ? Palette.ink : Palette.border, lineWidth: selected ? 2 : 1))
                        }.buttonStyle(.plain).disabled(blocked)
                            .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).month().day())), \(slot.date.formatted(date: .omitted, time: .shortened)), \(blocked ? "busy from a confirmed event" : selected ? "free" : "not free")")
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                Button("Select all of \(day.formatted(.dateTime.weekday(.abbreviated)))") {
                    for hour in 9..<(session.minutes == 120 ? 20 : 21) { let slot = TimeSlot(day: day, hour: hour); if !busy.contains(slot) { selection.insert(slot) } }
                }.buttonStyle(ActionStyle(primary: false))
                Button("Confirm times") {
                    backend.saveTimes(selection, for: sessionID)
                    if path.dropLast().last == .best(sessionID) { dismiss() }
                    else if session.hostID == backend.userID, path.dropLast().last.map({ if case .start = $0 { return true }; return false }) == true { dismiss() }
                    else { path = [.best(sessionID)] }
                }.buttonStyle(ActionStyle())
            }.navigationTitle("Mark my times")
                .onAppear {
                    if !loaded { selection = session.participants.first { $0.id == backend.userID }?.times ?? []; loaded = true }
                }
        }
    }
    @ViewBuilder private var legend: some View {
        Label("Free", systemImage: "checkmark.circle.fill")
        Label("Not free", systemImage: "circle")
        Label("Busy", systemImage: "calendar")
    }
}
