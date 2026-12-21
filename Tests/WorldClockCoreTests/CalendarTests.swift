import Foundation
import XCTest
@testable import WorldClockCore

final class CalendarTests: XCTestCase {
    func testTodayFollowsTheClockDate() throws {
        let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-31T16:01:00Z"))
        let west = CivilDay(at: instant, in: try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles")))
        let east = CivilDay(at: instant, in: try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai")))
        XCTAssertEqual(west, CivilDay(2026, 12, 31))
        XCTAssertEqual(east, CivilDay(2027, 1, 1))
        XCTAssertEqual(west.weekdayName, "四")
        XCTAssertEqual(east.weekdayName, "五")
        XCTAssertEqual(east.label, "1月1日 星期五")
    }

    func testMonthGridWeekStartAndYearBoundaries() {
        let day = CivilDay(2027, 1, 1)
        let monday = day.grid(mondayFirst: true)
        let sunday = day.grid(mondayFirst: false)
        XCTAssertEqual(monday.first, CivilDay(2026, 12, 28))
        XCTAssertEqual(sunday.first, CivilDay(2026, 12, 27))
        XCTAssertEqual(sunday[5], day)
        XCTAssertEqual(monday[4], day)
        XCTAssertEqual(sunday.count, 42)
        XCTAssertEqual(Set(monday).count, 42)
        XCTAssertEqual(CivilDay(2026, 8, 1).grid(mondayFirst: true)[35], CivilDay(2026, 8, 31))
        XCTAssertEqual(day.adding(months: -1), CivilDay(2026, 12, 1))
        XCTAssertEqual(day.adding(days: -1), CivilDay(2026, 12, 31))
    }

    func testEndOfMonthAndLeapDay() {
        XCTAssertEqual(CivilDay(2024, 1, 31).adding(months: 1), CivilDay(2024, 2, 29))
        XCTAssertEqual(CivilDay(2025, 3, 31).adding(months: -1), CivilDay(2025, 2, 28))
        XCTAssertEqual(CivilDay(2024, 2, 29).weekdayName, "四")
        XCTAssertEqual(CivilDay(2026, 3, 8).adding(days: 1), CivilDay(2026, 3, 9))
    }

    func testChinaAnnualSchedules() {
        var options = CalendarOptions()
        options.showUS = false
        for (year, timeOff, work) in [(2025, 28, 5), (2026, 33, 6), (2027, 29, 5)] {
            let holidays = HolidayCalendar(year: year, options: options)
            let days = (0..<365).flatMap { holidays[CivilDay(year, 1, 1).adding(days: $0)] }
            XCTAssertEqual(days.filter { $0.kind == .china }.count, timeOff, String(year))
            XCTAssertEqual(days.filter { $0.kind == .makeup }.count, work, String(year))
        }
        let holidays = HolidayCalendar(year: 2026, options: options)
        XCTAssertEqual(holidays[CivilDay(2025, 2, 4)].first?.name, "春节")
        XCTAssertEqual(holidays[CivilDay(2026, 2, 14)].first?.kind, .makeup)
        XCTAssertEqual(holidays[CivilDay(2026, 2, 23)].first?.kind, .china)
        XCTAssertEqual(holidays[CivilDay(2027, 1, 31)].first?.name, "春节补班")
        XCTAssertTrue(holidays[CivilDay(2027, 2, 4)].isEmpty)
        XCTAssertEqual(holidays[CivilDay(2027, 2, 5)].first?.name, "春节")
        XCTAssertFalse(HolidayCalendar.chinaYears.contains(2028))
        XCTAssertTrue(HolidayCalendar(year: 2028, options: options)[CivilDay(2028, 10, 1)].isEmpty)
    }

    func testFederalHolidaysAndWeekendObservance() {
        var options = CalendarOptions()
        options.showChina = false
        let dates = HolidayCalendar(year: 2027, options: options)
        for (month, day, name) in [(1, 1, "元旦"), (1, 18, "马丁·路德·金纪念日"), (2, 15, "华盛顿诞辰"),
                                   (5, 31, "阵亡将士纪念日"), (6, 18, "六月节（补休）"), (6, 19, "六月节"),
                                   (7, 4, "独立日"), (7, 5, "独立日（补休）"), (9, 6, "劳动节"),
                                   (10, 11, "哥伦布日"), (11, 11, "退伍军人节"), (11, 25, "感恩节"),
                                   (12, 24, "圣诞节（补休）"), (12, 25, "圣诞节"), (12, 31, "元旦（补休）")] {
            XCTAssertEqual(dates[CivilDay(2027, month, day)].map(\.name), [name])
        }
        XCTAssertEqual(dates.next(after: CivilDay(2026, 12, 21))?.date, CivilDay(2026, 12, 25))
        XCTAssertEqual(dates[CivilDay(2026, 7, 3)].first?.name, "独立日（补休）")
        XCTAssertTrue(dates[CivilDay(2027, 11, 26)].isEmpty)
    }

    func testOverlapsAndIndependentFilters() {
        let day = CivilDay(2026, 6, 19)
        var config = CalendarOptions()
        func events() -> [String] { HolidayCalendar(year: 2026, options: config)[day].map(\.name) }
        XCTAssertEqual(events(), ["端午节", "六月节"])
        config.showChina = false
        XCTAssertEqual(events(), ["六月节"])
        config.showUS = false
        XCTAssertTrue(events().isEmpty)
        config.showChina = true
        XCTAssertEqual(events(), ["端午节"])
        config.enabled = false
        XCTAssertTrue(events().isEmpty)
    }
}
