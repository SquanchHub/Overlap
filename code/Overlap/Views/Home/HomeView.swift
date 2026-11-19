import SwiftUI

// T-22: Upcoming Events now come from Firestore through `HomeViewModel` instead of the
// phone-only `SessionStore` sessions. AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
struct HomeView: View {
  @EnvironmentObject private var backend: SessionStore
  let model: HomeViewModel
  @Binding var path: [Route]
  @Binding var tab: Int

  var body: some View {
    Page {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .center) {
          Text("Overlap").font(.largeTitle.bold())
          Spacer()
          headerActions
        }
        VStack(alignment: .leading, spacing: 16) {
          Text("Overlap").font(.largeTitle.bold())
          headerActions
        }
      }
      Text("Hi, \(backend.firstName). What are we planning?").foregroundStyle(.secondary)
      VStack(spacing: 12) {
        Button {
          path.append(.start([]))
        } label: {
          VStack(spacing: 6) {
            Text("Start session").font(.headline)
            Text("Pick dates, get a code, invite people").font(.subheadline.weight(.regular))
          }.padding(.vertical, 6)
        }
        .buttonStyle(ActionStyle())
        .accessibilityIdentifier("home.start")
        Button {
          path.append(.join(""))
        } label: {
          VStack(spacing: 6) {
            Text("Join session").font(.headline)
            Text("Enter a code from a host").font(.subheadline.weight(.regular))
          }.padding(.vertical, 6)
        }
        .buttonStyle(ActionStyle(primary: false))
        .accessibilityIdentifier("home.join")
      }
      HStack {
        SectionTitle(text: "Upcoming events")
        Spacer()
        Button("See all") { tab = 2 }.frame(minHeight: 48)
      }
      .padding(.top, 8)
      UpcomingSessionsList(model: model, path: $path, limit: 3)
    }
  }

  private var headerActions: some View {
    HStack(spacing: 12) {
      Button {
        path.append(.guide)
      } label: {
        VStack(spacing: 4) {
          Image(systemName: "questionmark.circle")
          Text("Help").font(.caption)
        }.frame(minWidth: 48, minHeight: 48)
      }
      Button {
        path.append(.account)
      } label: {
        VStack(spacing: 4) {
          Image(systemName: "person.crop.circle")
          Text("Account").font(.caption)
        }.frame(minWidth: 48, minHeight: 48)
      }
    }
  }
}
