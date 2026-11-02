import Foundation

final class FakeAuthService: AuthService, @unchecked Sendable {
    private var uid: String?
    private var email: String?
    private var continuation: AsyncStream<String?>.Continuation?

    init(currentUserID: String? = nil, currentUserEmail: String? = nil) {
        self.uid = currentUserID
        self.email = currentUserEmail
    }

    var currentUserID: String? { uid }
    var currentUserEmail: String? { email }

    func authStateChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.yield(self.uid)
        }
    }

    func signUp(email: String, password: String) async throws {
        let fakeUID = "fake_" + UUID().uuidString.prefix(8)
        self.uid = String(fakeUID)
        self.email = email
        continuation?.yield(self.uid)
    }

    func signIn(email: String, password: String) async throws {
        if password == "wrongpassword" {
            throw AuthError.custom("Email or password is incorrect.")
        }
        let fakeUID = "fake_" + String(email.split(separator: "@").first ?? "user")
        self.uid = fakeUID
        self.email = email
        continuation?.yield(self.uid)
    }

    func signOut() throws {
        self.uid = nil
        self.email = nil
        continuation?.yield(nil)
    }
}
