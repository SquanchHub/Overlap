import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseAuthService: AuthService, @unchecked Sendable {
    private let auth = Auth.auth()
    private let db = Firestore.firestore()

    var currentUserID: String? {
        auth.currentUser?.uid
    }

    var currentUserEmail: String? {
        auth.currentUser?.email
    }

    func authStateChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            let handle = self.auth.addStateDidChangeListener { _, user in
                continuation.yield(user?.uid)
            }
            continuation.onTermination = { [weak self] _ in
                if let handle {
                    self?.auth.removeStateDidChangeListener(handle)
                }
            }
        }
    }

    func signUp(email: String, password: String) async throws {
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            let uid = result.user.uid
            let userData: [String: Any] = [
                "email": email,
                "createdAt": FieldValue.serverTimestamp()
            ]
            try await db.collection("users").document(uid).setData(userData)
        } catch {
            throw mapAuthError(error)
        }
    }

    func signIn(email: String, password: String) async throws {
        do {
            _ = try await auth.signIn(withEmail: email, password: password)
        } catch {
            throw mapAuthError(error)
        }
    }

    func signOut() throws {
        try auth.signOut()
    }

    private func mapAuthError(_ error: Error) -> Error {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain,
              let errorCode = AuthErrorCode.Code(rawValue: nsError.code) else {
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
            message = error.localizedDescription.isEmpty ? "Something went wrong. Try again." : error.localizedDescription
        }
        return AuthError.custom(message)
    }
}

enum AuthError: LocalizedError {
    case custom(String)
    var errorDescription: String? {
        switch self {
        case .custom(let msg): return msg
        }
    }
}
