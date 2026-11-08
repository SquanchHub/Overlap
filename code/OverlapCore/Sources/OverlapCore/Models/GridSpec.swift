import Foundation

public struct GridSpec: Codable, Equatable, Sendable {
    public var timeZoneID: String
    public var startDate: String
    public var dayCount: Int
    public var dayStartMinute: Int
    public var dayEndMinute: Int
    public var slotMinutes: Int

    public var slotsPerDay: Int { (dayEndMinute - dayStartMinute) / slotMinutes }
    public var slotCount: Int { dayCount * slotsPerDay }

    public var isValid: Bool {
        guard (1...14).contains(dayCount),
              [15, 30, 60].contains(slotMinutes),
              dayStartMinute >= 240,
              dayStartMinute < dayEndMinute,
              dayEndMinute <= 1440,
              (dayEndMinute - dayStartMinute) % slotMinutes == 0,
              TimeZone(identifier: timeZoneID) != nil,
              GridSpec.parseDateComponents(startDate) != nil else {
            return false
        }
        return true
    }

    public init(
        timeZoneID: String,
        startDate: String,
        dayCount: Int = 7,
        dayStartMinute: Int = 480,
        dayEndMinute: Int = 1320,
        slotMinutes: Int = 30
    ) {
        self.timeZoneID = timeZoneID
        self.startDate = startDate
        self.dayCount = dayCount
        self.dayStartMinute = dayStartMinute
        self.dayEndMinute = dayEndMinute
        self.slotMinutes = slotMinutes
    }

    public static func standard(startDay: Date, timeZone: TimeZone) -> GridSpec {
        let dateStr = dayString(startDay, in: timeZone)
        return GridSpec(timeZoneID: timeZone.identifier, startDate: dateStr)
    }

    public static func dayString(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.calendar = Calendar(identifier: .gregorian)
        return formatter.string(from: date)
    }

    public func slotIndex(day: Int, slotOfDay: Int) -> Int {
        precondition(isValid, "GridSpec is invalid")
        precondition(day >= 0 && day < dayCount, "Day index out of range")
        precondition(slotOfDay >= 0 && slotOfDay < slotsPerDay, "Slot of day out of range")
        return day * slotsPerDay + slotOfDay
    }

    public func position(of slot: Int) -> (day: Int, slotOfDay: Int) {
        precondition(isValid, "GridSpec is invalid")
        precondition(slot >= 0 && slot < slotCount, "Slot index out of range")
        return (slot / slotsPerDay, slot % slotsPerDay)
    }

    public func interval(of slot: Int) -> DateInterval {
        precondition(isValid, "GridSpec is invalid")
        precondition(slot >= 0 && slot < slotCount, "Slot index out of range")

        let (d, slotOfDay) = position(of: slot)

        guard let tz = TimeZone(identifier: timeZoneID),
              let baseComponents = GridSpec.parseDateComponents(startDate) else {
            preconditionFailure("Invalid timeZoneID or startDate in GridSpec")
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz

        var startDayComponents = DateComponents()
        startDayComponents.year = baseComponents.year
        startDayComponents.month = baseComponents.month
        startDayComponents.day = baseComponents.day + d

        guard let dayStart = cal.date(from: startDayComponents) else {
            preconditionFailure("Failed to calculate day start date")
        }

        let startMinute = dayStartMinute + slotOfDay * slotMinutes
        let startHour = startMinute / 60
        let startMin = startMinute % 60

        var slotStartComponents = cal.dateComponents([.year, .month, .day], from: dayStart)
        slotStartComponents.hour = startHour
        slotStartComponents.minute = startMin
        slotStartComponents.second = 0

        guard let start = cal.date(from: slotStartComponents),
              let end = cal.date(byAdding: .minute, value: slotMinutes, to: start) else {
            preconditionFailure("Failed to calculate slot start or end date")
        }

        return DateInterval(start: start, end: end)
    }

    public func slots(overlapping interval: DateInterval) -> [Int] {
        precondition(isValid, "GridSpec is invalid")
        var result: [Int] = []
        for s in 0..<slotCount {
            let slotInt = self.interval(of: s)
            if slotInt.start < interval.end && interval.start < slotInt.end {
                result.append(s)
            }
        }
        return result
    }

    public func fullInterval() -> DateInterval {
        precondition(isValid, "GridSpec is invalid")
        let first = interval(of: 0)
        let last = interval(of: slotCount - 1)
        return DateInterval(start: first.start, end: last.end)
    }

    public func lastDayInterval() -> DateInterval {
        precondition(isValid, "GridSpec is invalid")
        guard let tz = TimeZone(identifier: timeZoneID),
              let baseComponents = GridSpec.parseDateComponents(startDate) else {
            preconditionFailure("Invalid timeZoneID or startDate in GridSpec")
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz

        var lastDayComponents = DateComponents()
        lastDayComponents.year = baseComponents.year
        lastDayComponents.month = baseComponents.month
        lastDayComponents.day = baseComponents.day + (dayCount - 1)
        lastDayComponents.hour = 0
        lastDayComponents.minute = 0
        lastDayComponents.second = 0

        guard let startOfLastDay = cal.date(from: lastDayComponents),
              let startOfNextDay = cal.date(byAdding: .day, value: 1, to: startOfLastDay) else {
            preconditionFailure("Failed to calculate last day interval")
        }

        return DateInterval(start: startOfLastDay, end: startOfNextDay)
    }

    fileprivate static func parseDateComponents(_ dateStr: String) -> (year: Int, month: Int, day: Int)? {
        guard dateStr.count == 10 else { return nil }
        let parts = dateStr.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              year > 0, (1...12).contains(month), (1...31).contains(day) else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.calendar = Calendar(identifier: .gregorian)
        guard let date = formatter.date(from: dateStr),
              formatter.string(from: date) == dateStr else {
            return nil
        }
        return (year, month, day)
    }
}
