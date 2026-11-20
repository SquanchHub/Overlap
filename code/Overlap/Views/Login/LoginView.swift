import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-20-kush-arora-app-logo.md.
struct LoginView: View {
  @EnvironmentObject private var backend: SessionStore
  var onCreate: () -> Void
  @State private var email = ""
  @State private var password = ""
  @State private var showPassword = false
  @State private var creating = false
  @State private var isLoading = false
  @State private var error: String?
  var body: some View {
    Page {
      VStack(spacing: 16) {
        Image("AppLogo").resizable().scaledToFit().frame(width: 76, height: 76)
          .accessibilityHidden(true)
        Text("Overlap").font(.largeTitle.bold())
        Text("Find a time that works for everyone.").foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }.frame(maxWidth: .infinity).padding(.top, 50).padding(.bottom, 24)
      if creating { SectionTitle(text: "Create your account") }
      Field(title: "Username or email") {
        TextField("you@wisc.edu", text: $email).keyboardType(.emailAddress).textContentType(
          .username
        ).textInputAutocapitalization(.never).autocorrectionDisabled()
      }
      Field(title: "Password") {
        HStack {
          Group {
            if showPassword {
              TextField("At least 6 characters", text: $password)
            } else {
              SecureField("At least 6 characters", text: $password)
            }
          }.textContentType(creating ? .newPassword : .password)
          Button {
            showPassword.toggle()
          } label: {
            Image(systemName: showPassword ? "eye.slash" : "eye").frame(width: 48, height: 48)
          }
          .accessibilityLabel(showPassword ? "Hide password" : "Show password")
        }
      }
      if let error { Note(text: error, symbol: "exclamationmark.circle") }
      Button(creating ? "Create account" : "Sign in") {
        let submittedEmail = email
        let submittedPassword = password
        let isCreating = creating
        isLoading = true
        error = nil
        Task {
          error = await backend.signIn(
            email: submittedEmail, password: submittedPassword, creating: isCreating)
          isLoading = false
          if error == nil && isCreating { onCreate() }
        }
      }
      .disabled(isLoading)
      .buttonStyle(ActionStyle())
      if !creating {
        HStack {
          Rectangle().frame(height: 1)
          Text("or").padding(.horizontal, 12)
          Rectangle().frame(height: 1)
        }.foregroundStyle(.secondary)
      }
      Button(creating ? "Back to sign in" : "Create account") {
        creating.toggle()
        error = nil
      }.buttonStyle(ActionStyle(primary: false))
        .disabled(isLoading)

    }
  }
}
