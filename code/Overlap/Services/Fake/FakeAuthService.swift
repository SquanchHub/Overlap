import Foundation

final class FakeAuthService: AuthService, @unchecked Sendable {
  private let lock = NSLock()
  private var uid: String?
  private var email: String?
  private var accounts: [String: (id: String, password: String)] = [:]
  private var listeners: [UUID: AsyncStream<String?>.Continuation] = [:]

  init(currentUserID: String? = nil, currentUserEmail: String? = nil) {
    uid = currentUserID
    email = currentUserEmail
  }

  var currentUserID: String? { lock.withLock { uid } }
  var currentUserEmail: String? { lock.withLock { email } }

  func authStateChanges() -> AsyncStream<String?> {
    let id = UUID()
    let (stream, continuation) = AsyncStream<String?>.makeStream()
    lock.withLock {
      listeners[id] = continuation
      continuation.yield(uid)
    }
    continuation.onTermination = { [weak self] _ in
      _ = self?.lock.withLock { self?.listeners.removeValue(forKey: id) }
    }
    return stream
  }

  func signUp(email: String, password: String) async throws {
    let id = try lock.withLock {
      guard accounts[email] == nil else {
        throw AuthError.custom(String(localized: "auth.accountExists"))
      }
      let id = UUID().uuidString
      accounts[email] = (id, password)
      return id
    }
    update(id: id, email: email)
  }

  func signIn(email: String, password: String) async throws {
    let id = try lock.withLock {
      guard let account = accounts[email], account.password == password else {
        throw AuthError.custom(String(localized: "auth.invalidCredentials"))
      }
      return account.id
    }
    update(id: id, email: email)
  }

  func signOut() throws { update(id: nil, email: nil) }

  private func update(id: String?, email: String?) {
    let continuations = lock.withLock {
      uid = id
      self.email = email
      return Array(listeners.values)
    }
    for continuation in continuations { continuation.yield(id) }
  }
}
