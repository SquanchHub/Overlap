import Foundation

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
final class FakeConnectivityMonitor: ConnectivityMonitor, @unchecked Sendable {
  private let lock = NSRecursiveLock()
  private var online: Bool
  private var listeners: [UUID: AsyncStream<Bool>.Continuation] = [:]

  init(isOnline: Bool = true) { online = isOnline }

  var isOnline: Bool { lock.withLock { online } }

  func updates() -> AsyncStream<Bool> {
    let id = UUID()
    let (stream, continuation) = AsyncStream<Bool>.makeStream(bufferingPolicy: .bufferingNewest(1))
    continuation.onTermination = { [weak self] _ in
      _ = self?.lock.withLock { self?.listeners.removeValue(forKey: id) }
    }
    lock.withLock {
      listeners[id] = continuation
      continuation.yield(online)
    }
    return stream
  }

  func setOnline(_ value: Bool) {
    lock.withLock {
      online = value
      for listener in Array(listeners.values) { listener.yield(value) }
    }
  }
}
