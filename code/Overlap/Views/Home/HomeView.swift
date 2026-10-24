import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var backend: SessionStore
    @Binding var path: [Route]
    @Binding var tab: Int
    @State private var dismissedReminder: UUID?
    private var reminder: PlanningSession? {
        backend.mySessions.first { session in
            guard let date = session.chosenTime?.date else { return false }
            return date > .now && date.timeIntervalSinceNow <= 900 && session.id != dismissedReminder
        }
    }
    var body: some View {
        Page {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) { Text("Overlap").font(.largeTitle.bold()); Spacer(); headerActions }
                VStack(alignment: .leading, spacing: 16) { Text("Overlap").font(.largeTitle.bold()); headerActions }
            }
            Text("Hi, \(backend.firstName). What are we planning?").foregroundStyle(.secondary)
            VStack(spacing: 12) {
                Button { path.append(.start([])) } label: {
                    VStack(spacing: 6) { Text("Start session").font(.headline); Text("Pick dates, get a code, invite people").font(.subheadline.weight(.regular)) }.padding(.vertical, 6)
                }.buttonStyle(ActionStyle())
                Button { path.append(.join("")) } label: {
                    VStack(spacing: 6) { Text("Join session").font(.headline); Text("Enter a code from a host").font(.subheadline.weight(.regular)) }.padding(.vertical, 6)
                }.buttonStyle(ActionStyle(primary: false))
            }
            HStack { SectionTitle(text: "Upcoming events"); Spacer(); Button("See all") { tab = 2 }.frame(minHeight: 48) }.padding(.top, 8)
            if backend.mySessions.isEmpty {
                Card { Text("Nothing planned yet.").font(.headline); Text("Start a session or join one with a code.").foregroundStyle(.secondary) }
            }
            ForEach(backend.mySessions.prefix(3)) { session in
                Button { path.append(route(for: session, userID: backend.userID)) } label: { SessionRow(session: session, userID: backend.userID) }.buttonStyle(.plain)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if backend.reminders, let reminder {
                Card {
                    Label("Reminder", systemImage: "bell").font(.headline)
                    Text("\(reminder.name) starts in \(max(1, Int(ceil(reminder.chosenTime!.date.timeIntervalSinceNow / 60)))) minutes").font(.subheadline)
                    HStack(spacing: 12) {
                        Button("View") { path.append(route(for: reminder, userID: backend.userID)) }.buttonStyle(ActionStyle(primary: false))
                        Button("Dismiss") { dismissedReminder = reminder.id }.buttonStyle(ActionStyle(primary: false))
                    }
                }.padding(.horizontal, 24).padding(.bottom, 8).background(Palette.background)
            }
        }
    }
    private var headerActions: some View {
        HStack(spacing: 12) {
            Button { path.append(.guide) } label: { VStack(spacing: 4) { Image(systemName: "questionmark.circle"); Text("Help").font(.caption) }.frame(minWidth: 48, minHeight: 48) }
            Button { path.append(.account) } label: { VStack(spacing: 4) { Image(systemName: "person.crop.circle"); Text("Account").font(.caption) }.frame(minWidth: 48, minHeight: 48) }
        }
    }
}

func route(for session: PlanningSession, userID: String) -> Route {
    if let slot = session.chosenTime { return .confirm(session.id, slot) }
    if session.participants.first(where: { $0.id == userID })?.times == nil { return .times(session.id) }
    return .best(session.id)
}
