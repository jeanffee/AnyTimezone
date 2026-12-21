import SwiftUI
import WorldClockCore

/// Only day, location or option changes should invalidate the calendar on a clock tick.
struct MonthView: View, Equatable {
    let today: CivilDay
    let region: String
    let options: CalendarOptions
    static let height: CGFloat = 324

    var body: some View {
        MonthGrid(today: today, region: region, options: options)
            .frame(width: 344, height: Self.height)
    }
}

private struct MonthGrid: View {
    let today: CivilDay
    let region: String
    let options: CalendarOptions
    @State private var selection: CivilDay?
    private var selected: CivilDay { selection ?? today }

    var body: some View {
        let days = selected.grid(mondayFirst: options.mondayFirst)
        let holidays = HolidayCalendar(year: selected.year, options: options)
        VStack(spacing: 0) {
            navigation
            HStack(spacing: 0) {
                ForEach(options.weekdayLabels, id: \.self) { label in
                    Text(label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 22)
                }
            }
            ForEach(0..<6, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(days[(row * 7)..<(row * 7 + 7)], id: \.self) { day in
                        DayCell(day: day, events: holidays[day], currentMonth: day.month == selected.month,
                                isToday: day == today, selected: day == selected) {
                            selection = day == today ? nil : day
                        }
                    }
                }
            }
            details(holidays)
        }
    }

    private var navigation: some View {
        HStack(spacing: 8) {
            Text(selected.monthTitle).font(.system(size: 15, weight: .semibold)).fixedSize()
            Text(region).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                .help("“今天”按\(region)的日期显示")
            Spacer(minLength: 0)
            Button { selection = selected.adding(months: -1) } label: {
                Image(systemName: "chevron.left").frame(width: 24, height: 26).contentShape(Rectangle())
            }
            .accessibilityLabel("上个月").help("上个月")
            Button { selection = nil } label: {
                Text("今天").foregroundStyle(.tint).frame(height: 26).contentShape(Rectangle())
            }
            .help("返回\(region)的今天")
            Button { selection = selected.adding(months: 1) } label: {
                Image(systemName: "chevron.right").frame(width: 24, height: 26).contentShape(Rectangle())
            }
            .accessibilityLabel("下个月").help("下个月")
        }
        .font(.system(size: 12, weight: .medium))
        .buttonStyle(.plain)
        .frame(width: 308, height: 44)
    }

    private func details(_ calendar: HolidayCalendar) -> some View {
        let events = calendar[selected]
        let noChinaData = options.showChina && !HolidayCalendar.chinaYears.contains(selected.year)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 9) {
                Text(selected.label).font(.system(size: 12, weight: .medium))
                Spacer()
                if options.showChina {
                    key(.red, "中国")
                    HStack(spacing: 3) {
                        Text("班").fontWeight(.semibold).foregroundStyle(.orange)
                        Text("补班").foregroundStyle(.secondary)
                    }
                }
                if options.showUS { key(.blue, "美国") }
            }
            .font(.system(size: 10))
            if !events.isEmpty {
                Text(eventNames(events))
                    .fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.85)
            } else if noChinaData {
                Text("本年中国放假及补班安排未收录").foregroundStyle(.secondary)
            } else if let next = calendar.next(after: selected) {
                let day = next.date
                Text("下个假日  \(day.month)月\(day.day)日 周\(day.weekdayName)   \(eventNames(next.holidays))")
                    .lineLimit(1).minimumScaleFactor(0.82).foregroundStyle(.secondary)
            }
        }
        .font(.system(size: 12))
        .frame(width: 308, height: 58, alignment: .leading)
        .padding(.top, 8)
    }

    private func key(_ color: Color, _ name: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(name).foregroundStyle(.secondary)
        }
    }

    private func eventNames(_ events: [Holiday]) -> String {
        events.map { $0.flag + " " + $0.name }.joined(separator: "   ")
    }
}

private struct DayCell: View {
    let day: CivilDay
    let events: [Holiday]
    let currentMonth: Bool
    let isToday: Bool
    let selected: Bool
    let select: () -> Void
    @State private var hovering = false

    private var description: String {
        ([day.label] + events.map(\.title)).joined(separator: "  ")
    }

    private var numberColor: Color {
        if selected { return .white }
        if isToday { return .accentColor }
        if !currentMonth { return .secondary.opacity(0.55) }
        return day.isWeekend ? .secondary : .primary
    }

    var body: some View {
        Button(action: select) {
            ZStack(alignment: .top) {
                Text(String(day.day))
                    .font(.system(size: 13, weight: selected || isToday ? .semibold : .regular, design: .rounded))
                    .foregroundStyle(numberColor)
                    .frame(width: 25, height: 25)
                    .background {
                        Circle().fill(selected ? Color.accentColor : Color.primary.opacity(hovering ? 0.08 : 0))
                        if isToday && !selected { Circle().strokeBorder(Color.accentColor, lineWidth: 1) }
                    }
                if events.contains(where: { $0.kind == .makeup }) {
                    Text("班").font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.orange).offset(x: 17, y: 1)
                }
                HStack(spacing: 3) {
                    if events.contains(where: { $0.kind == .china }) {
                        Circle().fill(.red).frame(width: 5, height: 5)
                    }
                    if events.contains(where: { $0.kind == .us }) {
                        Circle().fill(.blue).frame(width: 5, height: 5)
                    }
                }
                .offset(y: 26)
            }
            .frame(width: 44, height: 32, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel((isToday ? "今天 " : "") + description)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(description)
    }
}
