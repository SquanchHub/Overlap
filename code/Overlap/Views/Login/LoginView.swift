import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-20-kush-arora-app-logo.md.
// T-29: keep the password rule visible at large text sizes.
struct LoginView: View {
  @EnvironmentObject private var backend: SessionStore
  var onCreate: () -> Void
  @State private var email = ""
  @State private var password = ""
  @State private var showPassword = false
  @State private var creating = false
  @State private var isLoading = false
  @State private var error: String?
  @FocusState private var focus: Focus?

  private enum Focus { case email, password }

  private var canSubmit: Bool {
    !isLoading && !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && !password.isEmpty
  }

  var body: some View {
    Page {
      if focus == nil {
        VStack(alignment: .leading, spacing: 12) {
          Image("AppLogo")
            .resizable().scaledToFit().frame(width: 64, height: 64)
            .accessibilityHidden(true)
          Text("Overlap").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          Text("Find a time that works for everyone.")
            .foregroundStyle(Palette.secondaryInk)
        }
        .padding(.top, 20)

      }

      VStack(alignment: .leading, spacing: 16) {
        Text(creating ? "Create your account" : "Sign in to Overlap")
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)

        Field(title: String(localized: "Email address"), onTap: { focus = .email }) {
          TextField("you@wisc.edu", text: $email)
            .keyboardType(.emailAddress)
            .textContentType(.username)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.next)
            .focused($focus, equals: .email)
            .onSubmit { focus = .password }
            .accessibilityLabel("Email address")
            .accessibilityIdentifier("login.email")
        }

        Field(title: String(localized: "Password"), onTap: { focus = .password }) {
          HStack {
            Group {
              if showPassword {
                TextField("Password", text: $password)
              } else {
                SecureField("Password", text: $password)
              }
            }
            .textContentType(creating ? .newPassword : .password)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focus, equals: .password)
            .submitLabel(.go)
            .onSubmit(submit)
            .accessibilityLabel("Password")
            .accessibilityIdentifier("login.password")
            Button {
              showPassword.toggle()
            } label: {
              Image(systemName: showPassword ? "eye.slash" : "eye")
                .frame(minWidth: 48, minHeight: 48)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(showPassword ? "Hide password" : "Show password")
            .accessibilityIdentifier("login.passwordVisibility")
          }
        }

        if creating {
          Text("At least 6 characters.")
            .font(.subheadline).foregroundStyle(Palette.secondaryInk)
        }

        if let error {
          Note(text: error, symbol: "exclamationmark.circle")
            .accessibilityIdentifier("login.error")
        }

        Button(action: submit) {
          if isLoading {
            ProgressView().tint(Palette.background)
              .accessibilityLabel(creating ? "Creating account" : "Signing in")
          } else {
            Text(creating ? "Create account" : "Sign in")
          }
        }
        .buttonStyle(ActionStyle())
        .disabled(!canSubmit)
        .accessibilityIdentifier(creating ? "login.createAccount" : "login.signIn")

        Button {
          creating.toggle()
          showPassword = false
          error = nil
        } label: {
          Text(creating ? "Back to sign in" : "Create account")
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .disabled(isLoading)
        .accessibilityIdentifier("login.signUp")
      }
    }
  }

  private func submit() {
    guard canSubmit else { return }
    let submittedEmail = email
    let submittedPassword = password
    let isCreating = creating
    focus = nil
    isLoading = true
    error = nil
    Task {
      error = await backend.signIn(
        email: submittedEmail, password: submittedPassword, creating: isCreating)
      isLoading = false
      if error == nil && isCreating { onCreate() }
    }
  }
}
