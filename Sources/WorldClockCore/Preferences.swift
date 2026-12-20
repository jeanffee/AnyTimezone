import Foundation

package struct Clock: Codable, Identifiable, Equatable {
    package let id: String
    package var alias = ""
    package var hideDate = false

    package init(_ id: String, alias: String = "") {
        self.id = id
        self.alias = alias
    }

    package func title(for place: Place) -> String {
        let trimmed = alias.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? place.name : trimmed
    }
}

package enum Layout: String, CaseIterable, Codable {
    case dateFirst = "日期在前", timeFirst = "时间在前", stacked = "上下两行"
}

package enum Caption: String, CaseIterable, Codable {
    case flag = "旗帜", name = "名称", both = "旗帜和名称", zone = "时区缩写", none = "无"
}

package enum Separator: String, CaseIterable, Codable {
    case line = "竖线", space = "留白", dot = "圆点"
}

package enum DateStyle: String, CaseIterable, Codable {
    case compact = "MM/dd", chinese = "M月d日", dash = "MM-dd", european = "dd/MM"
    case english = "MMM d", iso = "yyyy-MM-dd", custom = "自定义", hidden = "隐藏日期"

    // Limit custom input to safe date fields and printable separators.
    package static func valid(_ pattern: String) -> Bool {
        let tokens = #/^(?:yyyy|yy|M{1,3}|d{1,2}|E{3,4}|[ \/\-.,年月日·_()])+$/#
        return pattern.count <= 22 && pattern.wholeMatch(of: tokens) != nil
            && pattern.contains(where: { "yMdE".contains($0) })
            && !["yyyyy", "MMMM", "ddd", "EEEEE"].contains(where: pattern.contains)
    }
}

package struct Display: Codable, Equatable {
    package var layout: Layout = .dateFirst
    package var caption: Caption = .flag
    package var separator: Separator = .line
    package var dateStyle: DateStyle = .compact
    package var customDate = "yyyy.MM.dd"
    package var weekday = false
    package var use24Hour = true
    package var seconds = false
    package var fontSize = 13
    package var boldTime = true

    package init() {}

    package var datePattern: String {
        switch dateStyle {
        case .hidden: return ""
        case .custom: return DateStyle.valid(customDate) ? customDate : DateStyle.compact.rawValue
        default: return dateStyle.rawValue
        }
    }
}

package struct Preferences: Codable, Equatable {
    package var clocks = [Clock("America/Los_Angeles", alias: "美国西海岸"), Clock("Beijing")]
    package var visibleCount = 2
    package var display = Display()
    package var openOnHover = true

    package init() {}

    package mutating func restoreValidState(in catalog: Gazetteer) {
        var seen = Set<String>()
        clocks = clocks.filter { catalog[$0.id] != nil && seen.insert($0.id).inserted }
        if clocks.isEmpty { clocks = [Clock("local")] }
        visibleCount = min(max(visibleCount, 1), clocks.count)
        display.fontSize = min(max(11, display.fontSize), 15)
    }

    package mutating func add(_ place: Place) {
        if !clocks.contains(where: { $0.id == place.id }) {
            clocks.append(Clock(place.id))
        }
    }

    package mutating func remove(_ id: String) {
        guard clocks.count > 1 else { return }
        clocks.removeAll { $0.id == id }
        visibleCount = min(visibleCount, clocks.count)
    }

    package mutating func update(_ clock: Clock) {
        guard let index = clocks.firstIndex(where: { $0.id == clock.id }) else { return }
        clocks[index] = clock
    }
}
