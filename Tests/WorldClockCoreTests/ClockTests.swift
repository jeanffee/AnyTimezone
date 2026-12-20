import Foundation
import XCTest
@testable import WorldClockCore

final class ClockTests: XCTestCase {
    let text = ClockText()
    let la = TimeZone(identifier: "America/Los_Angeles")!
    let china = TimeZone(identifier: "Asia/Shanghai")!
    static let catalog = Gazetteer(local: TimeZone(identifier: "America/Los_Angeles")!)
    let catalog = ClockTests.catalog

    func instant(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    func testDefaultMenuCrossesYearInBeijing() {
        // The other Mac may have a different system time zone.
        let catalog = Gazetteer(local: TimeZone(identifier: "Europe/London")!)
        let settings = Preferences()
        XCTAssertEqual(settings.clocks.map(\.id), ["America/Los_Angeles", "Beijing"])
        XCTAssertEqual(settings.clocks.first?.alias, "美国西海岸")
        XCTAssertEqual(settings.visibleCount, 2)
        XCTAssertEqual(settings.display.layout, .dateFirst)
        let readings = settings.clocks.map {
            text.reading(for: $0, place: catalog[$0.id]!, at: instant("2026-12-31T16:01:00Z"), display: settings.display)
        }
        XCTAssertEqual(readings.map(\.caption), ["🇺🇸", "🇨🇳"])
        XCTAssertEqual(readings.map(\.date), ["12/31", "01/01"])
        XCTAssertEqual(readings.map(\.time), ["08:01", "00:01"])
    }

    func testLeapDayWeekdayAndMidnight() {
        var display = Display()
        display.dateStyle = .chinese
        display.weekday = true
        display.use24Hour = false
        display.seconds = true
        let reading = text.reading(for: Clock("Beijing"), place: catalog["Beijing"]!,
                                   at: instant("2024-02-28T16:00:02Z"), display: display)
        XCTAssertEqual(reading.date, "2月29日 周四")
        XCTAssertEqual(reading.time, "12:00:02 AM")
    }

    func testSpringForward() {
        let before = instant("2026-03-08T09:59:00Z")
        let after = instant("2026-03-08T10:00:00Z")
        XCTAssertEqual(text.time(at: before, in: la, display: Display()), "01:59")
        XCTAssertEqual(text.time(at: after, in: la, display: Display()), "03:00")
        XCTAssertEqual(ClockText.delta(at: before, zone: china, local: la), "+16 小时")
        XCTAssertEqual(ClockText.delta(at: after, zone: china, local: la), "+15 小时")
    }

    func testFallBack() {
        let first = instant("2026-11-01T08:30:00Z")
        let second = instant("2026-11-01T09:30:00Z")
        XCTAssertEqual(text.time(at: first, in: la, display: Display()), text.time(at: second, in: la, display: Display()))
        XCTAssertEqual(ClockText.utc(at: first, zone: la), "UTC−07:00")
        XCTAssertEqual(ClockText.utc(at: second, zone: la), "UTC−08:00")
    }

    func testDateLine() {
        let west = TimeZone(identifier: "Pacific/Pago_Pago")!
        let east = TimeZone(identifier: "Pacific/Kiritimati")!
        let date = instant("2026-06-01T10:00:00Z")
        XCTAssertEqual(ClockText.dayLabel(at: date, zone: east, local: west), "后天")
        XCTAssertEqual(ClockText.dayLabel(at: date, zone: west, local: east), "前天")
    }

    func testFractionalOffsets() {
        let zone = TimeZone(identifier: "Asia/Kathmandu")!
        let zero = TimeZone(secondsFromGMT: 0)!
        let date = instant("2026-12-31T20:00:00Z")
        XCTAssertEqual(ClockText.delta(at: date, zone: zone, local: zero), "+5 时 45 分")
        XCTAssertEqual(ClockText.delta(at: date, zone: zero, local: zone), "−5 时 45 分")
        XCTAssertEqual(ClockText.utc(at: date, zone: zone), "UTC+05:45")
        XCTAssertEqual(ClockText.dayLabel(at: date, zone: zone, local: zero), "明天")
    }

    func testDatesAndAliases() {
        var clock = Clock("Beijing")
        clock.alias = " 团队 "
        var display = Display()
        display.caption = .name
        display.dateStyle = .custom
        display.customDate = "yyyy.M.d"
        func reading() -> Reading {
            text.reading(for: clock, place: catalog[clock.id]!, at: instant("2026-05-06T00:00:00Z"), display: display)
        }
        XCTAssertEqual(reading().caption, "团队")
        XCTAssertEqual(reading().date, "2026.5.6")
        display.customDate = "invalid"
        XCTAssertEqual(reading().date, "05/06")
        clock.hideDate = true
        XCTAssertEqual(reading().date, "")
    }

    func testCatalog() {
        XCTAssertGreaterThan(catalog.places.count, 400)
        XCTAssertEqual(catalog["local"]?.zone, la)
        XCTAssertEqual(catalog["Beijing"]?.zone, catalog["Asia/Shanghai"]?.zone)
        for (term, id) in [("北京", "Beijing"), ("beiJing", "Beijing"), ("美国", "America/New_York"),
                           ("Asia/Kolkata", "Mumbai"), ("San Francisco", "San Francisco"),
                           ("纽约", "America/New_York"), ("东京", "Asia/Tokyo"), ("Zürich", "Europe/Zurich")] {
            XCTAssertTrue(catalog.search(term).map(\.id).contains(id), term)
        }
        XCTAssertFalse(catalog.search("", excluding: ["local"]).map(\.id).contains("local"))
    }

    func testPersistenceAndOrder() throws {
        var prefs = Preferences()
        prefs.add(catalog["Beijing"]!)
        XCTAssertEqual(prefs.clocks.count, 2)
        prefs.add(catalog["Asia/Shanghai"]!)
        prefs.clocks.swapAt(0, 2)
        prefs.clocks[1].alias = "总部"
        prefs.display.layout = .stacked
        prefs.openOnHover = false
        let data = try JSONEncoder().encode(prefs)
        var loaded = try JSONDecoder().decode(Preferences.self, from: data)
        loaded.restoreValidState(in: catalog)
        XCTAssertEqual(loaded, prefs)
        XCTAssertEqual(loaded.clocks.first?.id, "Asia/Shanghai")
    }

    func testInvalidSelections() {
        var prefs = Preferences()
        prefs.clocks = [Clock("missing"), Clock("UTC"), Clock("UTC")]
        prefs.visibleCount = 99
        prefs.restoreValidState(in: catalog)
        prefs.remove("UTC")
        XCTAssertEqual(prefs.clocks.map(\.id), ["UTC"])
        XCTAssertEqual(prefs.visibleCount, 1)
        prefs.clocks = []
        prefs.restoreValidState(in: catalog)
        XCTAssertEqual(prefs.clocks.map(\.id), ["local"])
    }
}
