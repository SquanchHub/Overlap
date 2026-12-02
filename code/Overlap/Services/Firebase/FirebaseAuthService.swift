import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation

final class FirebaseAuthService: AuthService, @unchecked Sendable {
  private struct ListenerHandle: @unchecked Sendable {
    let value: any NSObjectProtocol
  }

  private let auth: Auth?
  private let db: Firestore?

  init() {
    if let app = FirebaseApp.app() {
      auth = Auth.auth(app: app)
      db = Firestore.firestore(app: app)
    } else {
      auth = nil
      db = nil
    }
  }

  var currentUserID: String? {
    auth?.currentUser?.uid
  }

  var currentUserEmail: String? {
    auth?.currentUser?.email
  }

  func authStateChanges() -> AsyncStream<String?> {
    AsyncStream { continuation in
      guard let auth else {
        continuation.yield(nil)
        continuation.finish()
        return
      }
      let handle = ListenerHandle(
        value: auth.addStateDidChangeListener { _, user in
          continuation.yield(user?.uid)
        })
      continuation.onTermination = { [weak self] _ in
        self?.auth?.removeStateDidChangeListener(handle.value)
      }
    }
  }

  func signUp(email: String, password: String) async throws {
    guard let auth, let db else { throw AuthError.custom(String(localized: "auth.unavailable")) }
    do {
      let result = try await auth.createUser(withEmail: email, password: password)
      let uid = result.user.uid
      let userData: [String: Any] = [
        "email": email,
        "createdAt": FieldValue.serverTimestamp(),
      ]
      try await db.collection("users").document(uid).setData(userData)
    } catch {
      throw mapAuthError(error)
    }
  }

  func signIn(email: String, password: String) async throws {
    guard let auth else { throw AuthError.custom(String(localized: "auth.unavailable")) }
    do {
      _ = try await auth.signIn(withEmail: email, password: password)
    } catch {
      throw mapAuthError(error)
    }
  }

  func signOut() throws {
    PushRegistration.remove(in: db, uid: currentUserID)
    try auth?.signOut()
    Task { @MainActor in PushRegistration.didSignOut() }
  }

  private func mapAuthError(_ error: Error) -> Error {
    let nsError = error as NSError
    guard nsError.domain == AuthErrorDomain,
      let errorCode = AuthErrorCode(rawValue: nsError.code)
    else {
      return error
    }
    let message: String
    switch errorCode {
    case .invalidCredential, .wrongPassword, .userNotFound:
      message = "Email or password is incorrect."
    case .emailAlreadyInUse:
      message = "An account with this email already exists."
    case .weakPassword:
      message = "Password must be at least 6 characters."
    case .invalidEmail:
      message = "Enter a valid email address."
    case .networkError:
      message = "You're offline. Connect to sign in."
    default:
      message =
        error.localizedDescription.isEmpty
        ? "Something went wrong. Try again." : error.localizedDescription
    }
    return AuthError.custom(message)
  }
}
