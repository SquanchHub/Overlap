import Foundation
import Network

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-firestore-sessions.md.
final class NWConnectivityMonitor: ConnectivityMonitor, @unchecked Sendable {
  private let monitor = NWPathMonitor()
  private let lock = NSRecursiveLock()
  private var online = false
  private var listeners: [UUID: AsyncStream<Bool>.Continuation] = [:]

  init() {
    monitor.pathUpdateHandler = { [weak self] path in
      self?.receive(path.status == .satisfied)
    }
    monitor.start(queue: DispatchQueue(label: "edu.wisc.overlap.connectivity"))
  }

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

  private func receive(_ value: Bool) {
    lock.withLock {
      online = value
      for listener in Array(listeners.values) { listener.yield(value) }
    }
  }

  deinit { monitor.cancel() }
}
