import EventKit
import EventKitUI
import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md.

/// iOS 17+ presents the editor without Calendar read permission. Only the user saves.
struct SessionEventEditor: UIViewControllerRepresentable {
  let event: SessionCalendarEvent
  @Environment(\.dismiss) private var dismiss

  func makeCoordinator() -> Coordinator {
    Coordinator { dismiss() }
  }

  func makeUIViewController(context: Context) -> EKEventEditViewController {
    let controller = EKEventEditViewController()
    let store = context.coordinator.store
    let calendarEvent = EKEvent(eventStore: store)
    calendarEvent.title = event.title
    calendarEvent.startDate = event.startDate
    calendarEvent.endDate = event.endDate
    calendarEvent.timeZone = event.timeZone
    calendarEvent.notes = String(localized: "session.calendar.notes")
    controller.eventStore = store
    controller.event = calendarEvent
    controller.editViewDelegate = context.coordinator
    return controller
  }

  func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

  @MainActor
  final class Coordinator: NSObject, EKEventEditViewDelegate {
    let store = EKEventStore()
    private let onComplete: () -> Void

    init(onComplete: @escaping () -> Void) {
      self.onComplete = onComplete
    }

    nonisolated func eventEditViewController(
      _ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction
    ) {
      Task { @MainActor in self.onComplete() }
    }
  }
}
