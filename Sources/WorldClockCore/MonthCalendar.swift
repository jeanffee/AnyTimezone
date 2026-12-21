import Foundation

package struct CalendarOptions: Codable, Equatable {
    package var enabled = true
    package var showChina = true
    package var showUS = true
    package var mondayFirst = true
    /// Nil follows the first clock. "local" always follows the Mac.
    package var placeID: String?

    package init() {}

    package var weekdayLabels: [String] {
        mondayFirst ? ["一", "二", "三", "四", "五", "六", "日"] : ["日", "一", "二", "三", "四", "五", "六"]
    }
}

/// Gregorian date without an instant or a time zone. Only "today" is projected
/// into a clock's time zone. Holiday dates never shift across the date line.
package struct CivilDay: Hashable, Comparable {
    package let year: Int
    package let month: Int
    package let day: Int

    private static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    package init(_ year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    package init(at instant: Date, in zone: TimeZone) {
        var cal = Self.calendar
        cal.timeZone = zone
        let parts = cal.dateComponents([.year, .month, .day], from: instant)
        self.init(parts.year!, parts.month!, parts.day!)
    }

    private var midnight: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    package static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// Sunday = 1, Saturday = 7, independent of locale and the first visible column.
    package var weekday: Int { Self.calendar.component(.weekday, from: midnight) }
    package var isWeekend: Bool { weekday == 1 || weekday == 7 }
    package var weekdayName: String { ["日", "一", "二", "三", "四", "五", "六"][weekday - 1] }
    package var monthTitle: String { "\(year)年\(month)月" }
    package var label: String { "\(month)月\(day)日 星期\(weekdayName)" }

    package func adding(days: Int = 0, months: Int = 0) -> CivilDay {
        let date = Self.calendar.date(byAdding: DateComponents(month: months, day: days), to: midnight)!
        return CivilDay(at: date, in: Self.calendar.timeZone)
    }

    /// Six weeks keep the popover height stable during month navigation.
    package func grid(mondayFirst: Bool) -> [CivilDay] {
        let first = CivilDay(year, month, 1)
        let leading = (first.weekday - (mondayFirst ? 2 : 1) + 7) % 7
        return (0..<42).map { first.adding(days: $0 - leading) }
    }
}
