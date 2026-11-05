import Foundation
import OverlapCore

extension CalendarDate {
  /// Formats this day in the Gregorian calendar, whatever the device calendar is.
  /// Uses noon so that no time zone shift can move the label to another day.
  func formatted(
    _ style: (Date.FormatStyle) -> Date.FormatStyle, locale: Locale, timeZone: TimeZone
  ) -> String {
    instant(minuteOfDay: 720, in: timeZone).map {
      style(Self.formatStyle(locale: locale, timeZone: timeZone)).format($0)
    } ?? isoString
  }

  /// The wall-clock time of `minuteOfDay` on this day, such as "9:00 AM".
  func formattedTime(minuteOfDay: Int, locale: Locale, timeZone: TimeZone) -> String {
    instant(minuteOfDay: minuteOfDay, in: timeZone).map {
      Self.formatStyle(locale: locale, timeZone: timeZone).hour().minute().format($0)
    } ?? ""
  }

  private static func formatStyle(locale: Locale, timeZone: TimeZone) -> Date.FormatStyle {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = locale
    calendar.timeZone = timeZone
    return Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
  }
}
