import Foundation

package struct Reading: Equatable {
    package let caption: String
    package let date: String
    package let time: String
}

/// Confined to the UI thread in the app. Reuse formatters across clock ticks.
package final class ClockText {
    private var formats: [String: DateFormatter] = [:]

    package init() {}

    private func format(_ pattern: String, at now: Date, zone: TimeZone, chinese: Bool = false) -> String {
        let key = zone.identifier + "|" + pattern + (chinese ? "|zh" : "|en")
        if let cached = formats[key] { return cached.string(from: now) }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: chinese ? "zh_CN" : "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        if formats.count >= 256 { formats.removeAll(keepingCapacity: true) }
        formats[key] = formatter
        return formatter.string(from: now)
    }

    package func time(at now: Date, in zone: TimeZone, display: Display) -> String {
        var pattern = display.use24Hour ? "HH:mm" : "h:mm"
        if display.seconds { pattern += ":ss" }
        if !display.use24Hour { pattern += " a" }
        return format(pattern, at: now, zone: zone)
    }

    package func detailDate(at now: Date, in zone: TimeZone) -> String {
        format("M月d日 EEE", at: now, zone: zone, chinese: true)
    }

    package func reading(for clock: Clock, place: Place, at now: Date, display: Display) -> Reading {
        let zone = place.zone
        let caption: String
        switch display.caption {
        case .flag: caption = place.flag
        case .name: caption = clock.title(for: place)
        case .both: caption = place.flag + " " + clock.title(for: place)
        case .zone: caption = zone.abbreviation(for: now) ?? place.name
        case .none: caption = ""
        }
        var date = ""
        if !clock.hideDate {
            let pattern = display.datePattern
            if !pattern.isEmpty {
                date = format(pattern, at: now, zone: zone, chinese: pattern.contains("E"))
            }
            if display.weekday && !pattern.contains("E") {
                if !date.isEmpty { date += " " }
                date += format("EEE", at: now, zone: zone, chinese: true)
            }
        }
        return Reading(caption: caption, date: date, time: time(at: now, in: zone, display: display))
    }

    /// Compare the two civil dates, including cases two days apart across the date line.
    package static func dayDifference(at now: Date, zone: TimeZone, local: TimeZone) -> Int {
        func day(_ zone: TimeZone) -> Int {
            Int(floor((now.timeIntervalSince1970 + Double(zone.secondsFromGMT(for: now))) / 86400))
        }
        return day(zone) - day(local)
    }

    package static func dayLabel(at now: Date, zone: TimeZone, local: TimeZone) -> String {
        switch dayDifference(at: now, zone: zone, local: local) {
        case -2: return "前天"
        case -1: return "昨天"
        case 1: return "明天"
        case 2: return "后天"
        default: return ""
        }
    }

    package static func delta(at now: Date, zone: TimeZone, local: TimeZone) -> String {
        let diff = zone.secondsFromGMT(for: now) - local.secondsFromGMT(for: now)
        if diff == 0 { return "无时差" }
        let minutes = abs(diff) / 60
        let hours = minutes / 60
        let sign = diff > 0 ? "+" : "−"
        if minutes % 60 == 0 { return "\(sign)\(hours) 小时" }
        return "\(sign)\(hours) 时 \(minutes % 60) 分"
    }

    package static func utc(at now: Date, zone: TimeZone) -> String {
        let diff = zone.secondsFromGMT(for: now)
        if diff == 0 { return "UTC" }
        return (diff > 0 ? "UTC+" : "UTC−") + String(format: "%02d:%02d", abs(diff)/3600, abs(diff)/60%60)
    }
}
