import SwiftUI
import WorldClockCore

enum SettingsPage: Int {
    case cities, appearance, calendar
}

struct WorldPanel: View {
    @ObservedObject var store: ClockStore
    var maxHeight: CGFloat = 760
    let edit: (SettingsPage) -> Void
    @State private var copied: String?
    @State private var hovering: String?

    private let rowHeight: CGFloat = 62

    private var clocksHeight: CGFloat {
        let calendarHeight = store.calendarOptions.enabled ? MonthView.height + 1 : 0
        let available = maxHeight - 98 - calendarHeight
        return min(CGFloat(min(7, store.preferences.clocks.count)) * rowHeight, max(rowHeight, available))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "globe.asia.australia.fill")
                    .foregroundStyle(.tint).font(.system(size: 17))
                Text("世界时钟").font(.system(size: 14, weight: .semibold))
                Spacer()
                Button { edit(.cities) } label: {
                    Image(systemName: "plus").font(.system(size: 14, weight: .medium))
                        .frame(width: 24, height: 24).contentShape(Rectangle())
                }
                .help("添加地区").accessibilityLabel("添加地区")
            }
            .padding(.horizontal, 16).frame(height: 44)
            Divider()
            let visible = store.strip.visibleCount
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(store.preferences.clocks.enumerated()), id: \.element.id) { index, clock in
                        if let place = store.catalog[clock.id] {
                            row(clock, place: place, inBar: index < visible)
                                .overlay(alignment: .bottom) {
                                    if index < store.preferences.clocks.count - 1 {
                                        Divider().padding(.leading, 49).padding(.trailing, 10)
                                    }
                                }
                        }
                    }
                }
                .padding(.horizontal, 6)
            }
            .frame(height: clocksHeight)
            .padding(.vertical, 4)
            if store.calendarOptions.enabled, let place = store.catalog[store.calendarClock.id] {
                Divider()
                MonthView(today: CivilDay(at: store.now, in: place.zone),
                          region: store.calendarClock.title(for: place), options: store.calendarOptions)
                    .equatable()
            }
            Divider()
            HStack(spacing: 10) {
                Button { edit(.cities) } label: {
                    Label("编辑时钟", systemImage: "slider.horizontal.3")
                        .contentShape(Rectangle())
                }
                Spacer()
                Button { edit(.calendar) } label: {
                    Label("日历设置", systemImage: "calendar").contentShape(Rectangle())
                }
                Spacer()
                Button { edit(.appearance) } label: {
                    Label("显示设置", systemImage: "gearshape").contentShape(Rectangle())
                }
                Divider().frame(height: 14)
                Button { NSApp.terminate(nil) } label: {
                    Image(systemName: "power").frame(width: 20, height: 24).contentShape(Rectangle())
                }
                .help("退出 AnyTimezone").accessibilityLabel("退出 AnyTimezone")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16).frame(height: 42)
        }
        .buttonStyle(.plain)
        .frame(width: 344)
        .fixedSize()
        .task(id: copied) {
            if copied != nil {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                if !Task.isCancelled { copied = nil }
            }
        }
    }

    private func row(_ clock: Clock, place: Place, inBar: Bool) -> some View {
        let zone = place.zone
        let day = ClockText.dayLabel(at: store.now, zone: zone, local: store.local)
        let over = hovering == clock.id
        let delta = ClockText.delta(at: store.now, zone: zone, local: store.local)
        return Button { store.copy(clock, place: place); copied = clock.id } label: {
            HStack(spacing: 11) {
                Text(place.flag).font(.system(size: 23)).frame(width: 28)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(clock.title(for: place)).font(.system(size: 14, weight: .medium))
                            .lineLimit(1).truncationMode(.tail)
                        if inBar {
                            Image(systemName: "menubar.rectangle")
                                .font(.system(size: 10)).foregroundStyle(.secondary)
                                .help("已在菜单栏显示")
                        }
                    }
                    HStack(spacing: 6) {
                        Text(store.text.detailDate(at: store.now, in: zone))
                            .foregroundStyle(.secondary)
                        if !day.isEmpty { Text(day).foregroundStyle(.tint).fontWeight(.medium) }
                    }
                    .font(.system(size: 11))
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(store.text.time(at: store.now, in: zone, display: store.preferences.display))
                        .font(.system(size: 18, weight: .semibold, design: .rounded)).monospacedDigit()
                    if copied == clock.id {
                        Label("已复制", systemImage: "checkmark").foregroundStyle(.tint)
                    } else if over {
                        Label("复制时间", systemImage: "doc.on.doc").foregroundStyle(.secondary)
                    } else {
                        Text(place.isLocal ? ClockText.utc(at: store.now, zone: zone) : delta)
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.system(size: 11))
                .fixedSize()
            }
            .padding(.horizontal, 10).frame(height: rowHeight)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color.primary.opacity(over ? 0.065 : 0)))
            .contentShape(Rectangle())
        }
        .onHover { inside in
            if inside { hovering = clock.id } else if hovering == clock.id { hovering = nil }
        }
        .accessibilityHint("点击复制日期和时间")
    }
}
