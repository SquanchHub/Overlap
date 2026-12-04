import SwiftUI

// T-22: Upcoming Events now come from Firestore through `HomeViewModel` instead of the
// phone-only `SessionStore` sessions. AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
// T-29: header stacks at accessibility sizes, 48 pt See all, decorative icons hidden; see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.
struct HomeView: View {
  @EnvironmentObject private var backend: SessionStore
  @Environment(ProfileViewModel.self) private var profile: ProfileViewModel?
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let model: HomeViewModel
  @Binding var path: [Route]
  @Binding var tab: Int

  var body: some View {
    Page {
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 16) {
          Text("Overlap").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          headerActions
        }
      } else {
        HStack(alignment: .center) {
          Text("Overlap").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          Spacer()
          headerActions
        }
      }
      // T-35: the saved name once there is one; AI assistance: Claude (Claude Opus 5.5), see
      // docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
      Text("Hi, \(profile?.firstName ?? backend.firstName). What are we planning?")
        .foregroundStyle(Palette.secondaryInk)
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
        Button {
          tab = 2
        } label: {
          Text("See all").tapTarget()
        }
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
          Image(systemName: "questionmark.circle").accessibilityHidden(true)
          Text("Help").font(.caption)
        }.tapTarget()
      }
      Button {
        path.append(.account)
      } label: {
        VStack(spacing: 4) {
          Image(systemName: "person.crop.circle").accessibilityHidden(true)
          Text("Account").font(.caption)
        }.tapTarget()
      }
    }
  }
}
