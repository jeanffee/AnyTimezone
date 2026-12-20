import Foundation

package struct Place: Identifiable, Equatable {
    package let id: String
    package let name: String
    package let englishName: String
    package let zone: TimeZone
    package let region: String
    package let country: String
    fileprivate let keywords: String

    package var flag: String {
        guard region.utf8.count == 2 else { return "🌐" }
        return String(String.UnicodeScalarView(region.unicodeScalars.compactMap {
            UnicodeScalar($0.value + 127397)
        }))
    }

    package var isLocal: Bool { id == "local" }
}

package struct Gazetteer {
    package let places: [Place]
    private let byID: [String: Place]

    package subscript(_ id: String) -> Place? { byID[id] }

    package init(local: TimeZone = .current) {
        // macOS ships the public-domain IANA zone-to-country table with tzdata.
        let tab = try? String(contentsOfFile: "/usr/share/zoneinfo/zone.tab", encoding: .utf8)
        var regions: [String: String] = [:]
        for row in (tab ?? "").split(separator: "\n") where !row.hasPrefix("#") {
            let fields = row.split(separator: "\t")
            if fields.count >= 3 { regions[String(fields[2])] = String(fields[0]) }
        }
        let chinese = Locale(identifier: "zh_CN")
        let english = Locale(identifier: "en_US")
        let exemplar = DateFormatter()
        exemplar.locale = chinese
        exemplar.dateFormat = "VVV"
        let sample = Date()
        var list = [Place]()
        func append(_ id: String, zone: TimeZone, name: String? = nil, en: String? = nil, aliases: String = "") {
            let region = regions[zone.identifier] ?? ""
            let country = chinese.localizedString(forRegionCode: region) ?? ""
            let englishCountry = english.localizedString(forRegionCode: region) ?? ""
            let englishName = en ?? String(zone.identifier.split(separator: "/").last ?? "")
                .replacingOccurrences(of: "_", with: " ")
            exemplar.timeZone = zone
            let city = exemplar.string(from: sample)
            let display = name ?? (city.contains("未知") ? englishName : city)
            let terms = [display, englishName, region, country, englishCountry, zone.identifier, aliases]
            list.append(Place(id: id, name: display, englishName: englishName, zone: zone,
                              region: region, country: country, keywords: Self.normalized(terms.joined(separator: " "))))
        }

        append("local", zone: local, name: "本地", en: "Local", aliases: "系统时区 自动")
        // Distinct places may share a zone and still need separate labels.
        let extras: [(String, String, String, String)] = [
            ("北京", "Beijing", "Asia/Shanghai", "北京 Peking BJT"),
            ("深圳", "Shenzhen", "Asia/Shanghai", ""),
            ("广州", "Guangzhou", "Asia/Shanghai", ""),
            ("杭州", "Hangzhou", "Asia/Shanghai", ""),
            ("成都", "Chengdu", "Asia/Shanghai", ""),
            ("重庆", "Chongqing", "Asia/Shanghai", ""),
            ("南京", "Nanjing", "Asia/Shanghai", ""),
            ("武汉", "Wuhan", "Asia/Shanghai", ""),
            ("西安", "Xian", "Asia/Shanghai", "Xi'an"),
            ("旧金山", "San Francisco", "America/Los_Angeles", "湾区 三藩市 SF"),
            ("西雅图", "Seattle", "America/Los_Angeles", ""),
            ("圣何塞", "San Jose", "America/Los_Angeles", "硅谷"),
            ("华盛顿", "Washington DC", "America/New_York", ""),
            ("波士顿", "Boston", "America/New_York", ""),
            ("迈阿密", "Miami", "America/New_York", ""),
            ("奥斯汀", "Austin", "America/Chicago", ""),
            ("达拉斯", "Dallas", "America/Chicago", ""),
            ("蒙特利尔", "Montreal", "America/Toronto", ""),
            ("慕尼黑", "Munich", "Europe/Berlin", ""),
            ("曼彻斯特", "Manchester", "Europe/London", ""),
            ("孟买", "Mumbai", "Asia/Kolkata", "Bombay"),
            ("新德里", "New Delhi", "Asia/Kolkata", ""),
            ("班加罗尔", "Bangalore", "Asia/Kolkata", "Bengaluru"),
            ("特拉维夫", "Tel Aviv", "Asia/Jerusalem", ""),
            ("大阪", "Osaka", "Asia/Tokyo", "")
        ]
        for (name, english, zoneID, aliases) in extras {
            if let zone = TimeZone(identifier: zoneID) {
                append(english, zone: zone, name: name, en: english, aliases: aliases)
            }
        }
        append("UTC", zone: TimeZone(secondsFromGMT: 0)!, name: "UTC", en: "UTC", aliases: "协调世界时 GMT")
        let shortcuts = [
            "America/Los_Angeles": "LA PST PDT PT 美西 USA",
            "America/New_York": "NYC EST EDT ET 美东 USA",
            "Europe/London": "UK 英国 BST GMT",
            "Asia/Shanghai": "CST", "Asia/Tokyo": "JST",
            "Asia/Hong_Kong": "香港 Hongkong", "Asia/Singapore": "新加坡 SG",
            "Asia/Taipei": "台北 台湾", "Asia/Macau": "澳门 Macao",
            "Asia/Kathmandu": "Asia/Katmandu", "Asia/Kolkata": "Asia/Calcutta",
            "Europe/Kyiv": "Europe/Kiev"
        ]
        let ids = regions.isEmpty ? TimeZone.knownTimeZoneIdentifiers : Array(regions.keys)
        for id in ids.sorted() where id.contains("/") {
            guard let zone = TimeZone(identifier: id) else { continue }
            append(id, zone: zone, aliases: shortcuts[id] ?? "")
        }
        let top = ["local", "Beijing", "Asia/Shanghai", "America/Los_Angeles", "America/New_York",
                   "Europe/London", "Asia/Tokyo", "Asia/Hong_Kong", "Asia/Singapore", "San Francisco",
                   "Asia/Taipei", "Australia/Sydney", "Europe/Paris", "UTC"]
        let rank = Dictionary(uniqueKeysWithValues: top.enumerated().map { ($0.element, $0.offset) })
        places = list.sorted {
            (rank[$0.id] ?? top.count, $0.englishName) < (rank[$1.id] ?? top.count, $1.englishName)
        }
        byID = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                     locale: Locale(identifier: "en_US")).replacingOccurrences(of: "_", with: " ")
    }

    package func search(_ query: String, excluding excluded: Set<String> = []) -> [Place] {
        let terms = Self.normalized(query).split(whereSeparator: { $0.isWhitespace })
        return places.filter { place in
            !excluded.contains(place.id) && terms.allSatisfy { place.keywords.contains($0) }
        }
    }
}
