import Foundation

protocol AuthService: Sendable {
    var currentUserID: String? { get }
    var currentUserEmail: String? { get }
    func authStateChanges() -> AsyncStream<String?>
    func signUp(email: String, password: String) async throws
    func signIn(email: String, password: String) async throws
    func signOut() throws
}
