import Foundation

package struct Holiday: Equatable {
    package enum Kind { case china, makeup, us }
    package let kind: Kind
    package let name: String
    package var country: String { kind == .us ? "美国" : "中国" }
    package var flag: String { kind == .us ? "🇺🇸" : "🇨🇳" }
    package var title: String { "\(country) · \(name)" }
}

/// Look up holidays by the date printed in each country's own calendar.
package struct HolidayCalendar {
    package static let chinaYears = 2025...2027
    private var events: [CivilDay: [Holiday]] = [:]

    package init(year: Int, options: CalendarOptions) {
        guard options.enabled else { return }
        if options.showChina {
            for (day, holiday) in Self.china where abs(day.year - year) <= 1 {
                events[day] = [holiday]
            }
        }
        if options.showUS {
            // Include dates outside this year for the six-week grid, cross-year
            // observed New Year's Day, and the upcoming holiday preview.
            for y in (year - 1)...(year + 1) where y >= 1986 {
                addFederalHolidays(y)
            }
        }
    }

    package subscript(day: CivilDay) -> [Holiday] { events[day] ?? [] }

    package func next(after day: CivilDay) -> (date: CivilDay, holidays: [Holiday])? {
        let candidates = events.keys.filter { key in
            key > day && self[key].contains { $0.kind != .makeup }
        }
        guard let next = candidates.min() else { return nil }
        return (next, self[next].filter { $0.kind != .makeup })
    }

    // State Council annual schedules, including adjusted work weekends.
    // https://www.forestry.gov.cn/c/www/szxx/594663.jhtml
    // https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html
    // https://gaj.wuhan.gov.cn/jmzx/gwyxx/202611/t20261106_2875651.html
    private static let china: [CivilDay: Holiday] = {
        var calendar: [CivilDay: Holiday] = [:]
        func period(_ name: String, _ first: CivilDay, days: Int, work: [CivilDay] = []) {
            for index in 0..<days {
                calendar[first.adding(days: index)] = Holiday(kind: .china, name: name)
            }
            for day in work {
                calendar[day] = Holiday(kind: .makeup, name: name + "补班")
            }
        }

        period("元旦", .init(2025, 1, 1), days: 1)
        period("春节", .init(2025, 1, 28), days: 8, work: [.init(2025, 1, 26), .init(2025, 2, 8)])
        period("清明节", .init(2025, 4, 4), days: 3)
        period("劳动节", .init(2025, 5, 1), days: 5, work: [.init(2025, 4, 27)])
        period("端午节", .init(2025, 5, 31), days: 3)
        period("国庆节、中秋节", .init(2025, 10, 1), days: 8, work: [.init(2025, 9, 28), .init(2025, 10, 11)])

        period("元旦", .init(2026, 1, 1), days: 3, work: [.init(2026, 1, 4)])
        period("春节", .init(2026, 2, 15), days: 9, work: [.init(2026, 2, 14), .init(2026, 2, 28)])
        period("清明节", .init(2026, 4, 4), days: 3)
        period("劳动节", .init(2026, 5, 1), days: 5, work: [.init(2026, 5, 9)])
        period("端午节", .init(2026, 6, 19), days: 3)
        period("中秋节", .init(2026, 9, 25), days: 3)
        period("国庆节", .init(2026, 10, 1), days: 7, work: [.init(2026, 9, 20), .init(2026, 10, 10)])

        period("元旦", .init(2027, 1, 1), days: 3)
        period("春节", .init(2027, 2, 5), days: 9, work: [.init(2027, 1, 31), .init(2027, 2, 14)])
        period("清明节", .init(2027, 4, 3), days: 3)
        period("劳动节", .init(2027, 5, 1), days: 5, work: [.init(2027, 5, 8)])
        period("端午节", .init(2027, 6, 9), days: 1)
        period("中秋节", .init(2027, 9, 15), days: 1)
        period("国庆节", .init(2027, 10, 1), days: 7, work: [.init(2027, 9, 26), .init(2027, 10, 9)])
        return calendar
    }()

    // Standard nationwide federal holidays for a Monday–Friday schedule.
    // https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/
    private mutating func addFederalHolidays(_ year: Int) {
        func nth(_ number: Int, weekday: Int = 2, in month: Int) -> CivilDay {
            let first = CivilDay(year, month, 1)
            return first.adding(days: (weekday - first.weekday + 7) % 7 + 7 * (number - 1))
        }
        let mayEnd = CivilDay(year, 5, 31)
        let lastMonday = mayEnd.adding(days: -((mayEnd.weekday - 2 + 7) % 7))
        var days: [(CivilDay, String)] = [
            (.init(year, 1, 1), "元旦"),
            (nth(3, in: 1), "马丁·路德·金纪念日"),
            (nth(3, in: 2), "华盛顿诞辰"),
            (lastMonday, "阵亡将士纪念日"),
            (.init(year, 7, 4), "独立日"),
            (nth(1, in: 9), "劳动节"),
            (nth(2, in: 10), "哥伦布日"),
            (.init(year, 11, 11), "退伍军人节"),
            (nth(4, weekday: 5, in: 11), "感恩节"),
            (.init(year, 12, 25), "圣诞节")
        ]
        if year >= 2021 { days.append((.init(year, 6, 19), "六月节")) }
        for (day, name) in days {
            events[day, default: []].append(Holiday(kind: .us, name: name))
            if day.isWeekend {
                let observed = day.adding(days: day.weekday == 7 ? -1 : 1)
                events[observed, default: []].append(Holiday(kind: .us, name: name + "（补休）"))
            }
        }
    }
}
