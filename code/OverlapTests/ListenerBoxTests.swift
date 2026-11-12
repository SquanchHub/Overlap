import Foundation
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
struct ListenerBoxTests {
  @Test func cancellationBeforeRegistrationRemovesTheLateListener() {
    let counter = Counter()
    let box = ListenerBox()
    box.remove()
    box.set { counter.increment() }
    #expect(counter.value == 1)
    box.remove()
    #expect(counter.value == 1)
  }

  @Test func replacementAndRepeatedCancellationRemoveEachListenerOnce() {
    let first = Counter()
    let second = Counter()
    let box = ListenerBox()
    box.set { first.increment() }
    box.set { second.increment() }
    #expect(first.value == 1)
    #expect(second.value == 0)
    box.remove()
    box.remove()
    #expect(first.value == 1)
    #expect(second.value == 1)
  }

  @Test func removalCanReenterTheBoxWithoutDeadlocking() {
    let counter = Counter()
    let box = ListenerBox()
    box.set {
      counter.increment()
      box.remove()
    }
    box.remove()
    #expect(counter.value == 1)
  }

  @Test func deinitializationRemovesTheListener() {
    let counter = Counter()
    var box: ListenerBox? = ListenerBox()
    box?.set { counter.increment() }
    box = nil
    #expect(counter.value == 1)
  }

  @Test func concurrentRegistrationAndCancellationCannotLeakListeners() {
    let counter = Counter()
    let box = ListenerBox()
    DispatchQueue.concurrentPerform(iterations: 200) { index in
      if index.isMultiple(of: 2) {
        box.set { counter.increment() }
      } else {
        box.remove()
      }
    }
    box.remove()
    #expect(counter.value == 100)
  }
}

private final class Counter: @unchecked Sendable {
  private let lock = NSLock()
  private var count = 0
  var value: Int { lock.withLock { count } }
  func increment() { lock.withLock { count += 1 } }
}
