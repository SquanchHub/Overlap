import SwiftUI

struct AccountView: View {
    @EnvironmentObject private var backend: SessionStore
    var body: some View {
        Page {
            Text(backend.firstName).font(.title2.bold())
            Text(backend.userID).foregroundStyle(.secondary)
            Button("Sign out") { backend.email = nil }.buttonStyle(ActionStyle(primary: false))
        }.navigationTitle("Account")
    }
}
