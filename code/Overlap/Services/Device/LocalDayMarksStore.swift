import CryptoKit
import Foundation
import Observation
import OverlapCore

/// Account-scoped marks saved atomically on this device.
/// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-local-persistence.md.
@MainActor @Observable
final class LocalDayMarksStore: DayMarksStore, MarksSyncReporting {
  private(set) var syncStatus: MarksSyncStatus = .loading
  private var savedTimeZoneID: String
  private var storage: [CalendarDate: Set<Int>] = [:]
  @ObservationIgnored private let userID: String
  @ObservationIgnored private let timeZoneID: String
  @ObservationIgnored private let fileURL: URL
  @ObservationIgnored private var started = false
  @ObservationIgnored private var unreadable = false

  init(
    userID: String, directory: URL? = nil, timeZoneID: String = TimeZone.current.identifier,
    filePrefix: String = "availability"
  ) {
    self.userID = userID
    self.timeZoneID = timeZoneID
    savedTimeZoneID = timeZoneID
    let directory =
      directory
      ?? FileManager.default.urls(
        for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Overlap/Availability", isDirectory: true)
    let name = SHA256.hash(data: Data(userID.utf8)).map { String(format: "%02x", $0) }.joined()
    fileURL = directory.appendingPathComponent("\(filePrefix)-\(name).json")
  }

  func marks(on day: CalendarDate) -> Set<Int> {
    startIfNeeded()
    return storage[day] ?? []
  }

  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {
    startIfNeeded()
    let marks = CalendarDay(date: day, availableMinutes: minutes).availableMinutes
    storage[day] = marks.isEmpty ? nil : marks
    guard !unreadable else { return }
    savedTimeZoneID = timeZoneID
    do {
      try save()
    } catch {
      syncStatus = .failed
    }
  }

  /// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-availability-transfer.md.
  func availability(email: String) -> UserAvailability {
    startIfNeeded()
    return UserAvailability(
      userId: userID, email: email, timeZoneID: savedTimeZoneID, days: storage)
  }

  enum ImportError: Error { case wrongAccount, unreadableData }

  /// Explicit replacement, never a silent merge with another account's local data.
  func replaceAvailability(_ record: UserAvailability) throws {
    startIfNeeded()
    guard record.userId == userID else { throw ImportError.wrongAccount }
    guard !unreadable else { throw ImportError.unreadableData }
    let previous = storage
    let previousZone = savedTimeZoneID
    storage = record.days.reduce(into: [:]) { days, entry in
      let day = CalendarDay(date: entry.key, availableMinutes: entry.value)
      if !day.availableMinutes.isEmpty { days[day.date] = day.availableMinutes }
    }
    savedTimeZoneID = record.timeZoneID
    do {
      try save()
    } catch {
      storage = previous
      savedTimeZoneID = previousZone
      syncStatus = .failed
      throw error
    }
  }

  private func save() throws {
    let snapshot = Snapshot(
      userID: userID, timeZoneID: savedTimeZoneID,
      days: storage.keys.sorted().map { CalendarDay(date: $0, availableMinutes: storage[$0]!) })
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let data = try encoder.encode(snapshot)
    try FileManager.default.createDirectory(
      at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: fileURL, options: .atomic)
    syncStatus = .savedLocally
  }

  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] {
    startIfNeeded()
    return storage.filter { CalendarMonth(containing: $0.key) == month }.mapValues(\.count)
  }

  private func startIfNeeded() {
    guard !started else { return }
    started = true
    do {
      let snapshot: Snapshot
      do {
        snapshot = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: fileURL))
      } catch CocoaError.fileReadNoSuchFile {
        syncStatus = .savedLocally
        return
      }
      guard snapshot.version == 1, snapshot.userID == userID else {
        unreadable = true
        syncStatus = .failed
        return
      }
      savedTimeZoneID = snapshot.timeZoneID
      for day in snapshot.days {
        storage[day.date] = day.availableMinutes.isEmpty ? nil : day.availableMinutes
      }
      syncStatus = .savedLocally
    } catch {
      unreadable = true
      syncStatus = .failed
    }
  }

  private struct Snapshot: Codable {
    var version = 1
    var userID: String
    var timeZoneID: String
    var days: [CalendarDay]
  }
}
