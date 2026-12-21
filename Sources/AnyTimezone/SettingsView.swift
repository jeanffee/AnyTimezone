import SwiftUI
import WorldClockCore

struct SettingsView: View {
    @ObservedObject var store: ClockStore
    @State var page: SettingsPage

    var body: some View {
        VStack(spacing: 15) {
            MenuPreview(strip: store.strip)
            HStack(spacing: 16) {
                ClockList(store: store)
                    .frame(width: 306)
                    .panelStyle()
                VStack(spacing: 0) {
                    Picker("设置", selection: $page) {
                        Text("添加地区").tag(SettingsPage.cities)
                        Text("显示设置").tag(SettingsPage.appearance)
                        Text("日历").tag(SettingsPage.calendar)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    .padding(14)
                    switch page {
                    case .cities:
                        PlacePicker(store: store)
                    case .appearance:
                        DisplaySettings(store: store)
                    case .calendar:
                        CalendarSettings(store: store)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .panelStyle()
            }
            HStack(spacing: 22) {
                Toggle("悬停时展开时钟", isOn: $store.preferences.openOnHover)
                LoginOption()
                Spacer()
                Button("完成") { NSApp.keyWindow?.performClose(nil) }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 3)
        }
        .padding([.horizontal, .bottom], 18).padding(.top, 12)
        .frame(width: 748, height: 600)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

private extension View {
    func panelStyle() -> some View {
        background(Color(nsColor: .controlBackgroundColor).opacity(0.72))
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(.primary.opacity(0.1)))
    }
}

private struct MenuPreview: View {
    let strip: ClockStrip

    var body: some View {
        HStack(spacing: 18) {
            Label("菜单栏预览", systemImage: "menubar.rectangle")
                .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.9))
                .fixedSize()
            Spacer(minLength: 0)
            ViewThatFits(in: .horizontal) {
                sample
                ScrollView(.horizontal) { sample }.frame(height: 36)
            }
        }
        .padding(.horizontal, 19)
        .frame(height: 64)
        .background {
            LinearGradient(colors: [Color(red: 0.09, green: 0.2, blue: 0.39),
                                    Color(red: 0.19, green: 0.39, blue: 0.64),
                                    Color(red: 0.12, green: 0.24, blue: 0.45)],
                           startPoint: .bottomLeading, endPoint: .topTrailing)
                .overlay {
                    GeometryReader { proxy in
                        let w = proxy.size.width
                        Path { path in
                            path.move(to: .init(x: w * 0.14, y: 65))
                            path.addCurve(to: .init(x: w * 0.82, y: -1),
                                          control1: .init(x: w * 0.42, y: 65),
                                          control2: .init(x: w * 0.48, y: -28))
                            path.addLine(to: .init(x: w, y: -1))
                            path.addLine(to: .init(x: w, y: 65))
                            path.closeSubpath()
                        }
                        .fill(.linearGradient(colors: [.cyan.opacity(0.22), .indigo.opacity(0.06), .clear],
                                              startPoint: .leading, endPoint: .trailing))
                    }
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .help(strip.overflow > 0 ? "菜单栏空间有限，部分时钟已折叠。可以减少显示数量或切换为上下两行。" : "与菜单栏同步显示")
    }

    private var sample: some View {
        StripPreview(strip: strip).frame(width: strip.width + 2, height: 32)
    }
}

private struct ClockList: View {
    @ObservedObject var store: ClockStore
    @State private var editing: String?

    var body: some View {
        let visible = store.strip.visibleCount
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Text("我的时钟").font(.system(size: 16, weight: .semibold))
                Text("拖动调整顺序，前 \(visible) 个显示在菜单栏。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .padding(16)
            Divider()
            List {
                ForEach(store.preferences.clocks) { clock in
                    if let place = store.catalog[clock.id] {
                        HStack(spacing: 9) {
                            Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
                                .font(.system(size: 11, weight: .medium))
                            Text(place.flag).font(.system(size: 19))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(clock.title(for: place)).fontWeight(.medium)
                                Text(place.zone.identifier).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                            Spacer(minLength: 2)
                            Button { editing = clock.id } label: {
                                Image(systemName: "pencil").frame(width: 20, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .help("编辑名称和日期")
                            .accessibilityLabel("编辑\(place.name)")
                            .popover(isPresented: Binding(get: { editing == clock.id }, set: {
                                if !$0 { editing = nil }
                            })) {
                                ClockEditor(store: store, place: place, draft: clock)
                            }
                            Button { store.preferences.remove(clock.id) } label: {
                                Image(systemName: "minus.circle").frame(width: 20, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .disabled(store.preferences.clocks.count == 1)
                            .help(store.preferences.clocks.count == 1 ? "请至少保留一个时钟" : "移除\(place.name)")
                            .accessibilityLabel("移除\(place.name)")
                        }
                        .buttonStyle(.borderless)
                        .padding(.vertical, 7)
                        .contentShape(Rectangle())
                        .contextMenu {
                            Button("编辑…") { editing = clock.id }
                            Button("移到首位") {
                                guard let index = store.preferences.clocks.firstIndex(of: clock) else { return }
                                store.preferences.clocks.move(fromOffsets: IndexSet(integer: index), toOffset: 0)
                            }
                            Button("移除", role: .destructive) { store.preferences.remove(clock.id) }
                                .disabled(store.preferences.clocks.count == 1)
                        }
                    }
                }
                .onMove { store.preferences.clocks.move(fromOffsets: $0, toOffset: $1) }
            }
            .scrollContentBackground(.hidden)
            .listStyle(.inset)
            Divider()
            HStack {
                Label("菜单栏显示数量", systemImage: "menubar.rectangle")
                Spacer()
                Text("\(store.preferences.visibleCount)").monospacedDigit()
                Stepper("显示数量", value: $store.preferences.visibleCount,
                        in: 1...store.preferences.clocks.count).labelsHidden()
            }
            .padding(16)
        }
    }
}

private struct ClockEditor: View {
    @ObservedObject var store: ClockStore
    let place: Place
    @State var draft: Clock
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("\(place.flag)  \(place.name)").font(.headline)
            TextField("自定义名称", text: $draft.alias, prompt: Text(place.name))
                .textFieldStyle(.roundedBorder)
                .onChange(of: draft.alias) { value in
                    if value.count > 16 { draft.alias = String(value.prefix(16)) }
                }
            Text("名称会显示在时钟面板中。菜单栏标识选“名称”或“旗帜和名称”时也会使用它。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Toggle("在菜单栏隐藏此地区的日期和星期", isOn: $draft.hideDate)
            HStack {
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") { store.preferences.update(draft); dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .frame(width: 254).padding(16)
    }
}

private struct PlacePicker: View {
    @ObservedObject var store: ClockStore
    @State private var query = ""

    var body: some View {
        let ids = Set(store.preferences.clocks.map(\.id))
        let options = store.catalog.search(query, excluding: ids)
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("搜索城市、国家或时区", text: $query).textFieldStyle(.plain)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }.buttonStyle(.plain).accessibilityLabel("清空搜索")
            }
        }
        .padding(8).background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 14).padding(.bottom, 10)
        if options.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.title2)
                Text(store.catalog.search(query).isEmpty ? "没有找到匹配的地区" : "匹配的地区已全部添加")
                Button("查看其他地区") { query = "" }
            }
            .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(options) { place in
                        placeButton(place)
                        if place.id != options.last?.id { Divider().padding(.leading, 38) }
                    }
                }
                .padding(.horizontal, 14)
            }
            .id(query)
        }
    }

    private func placeButton(_ place: Place) -> some View {
        Button {
            store.preferences.add(place)
            query = ""
        } label: {
            HStack(spacing: 11) {
                Text(place.flag).font(.system(size: 19))
                VStack(alignment: .leading, spacing: 3) {
                    Text(place.name).fontWeight(.medium)
                    Text(place.isLocal ? "跟随 Mac 系统时区" : place.country.isEmpty ? place.englishName : place.country)
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                Spacer()
                Text(ClockText.utc(at: store.now, zone: place.zone))
                    .font(.system(size: 11)).monospacedDigit().foregroundStyle(.secondary)
                Image(systemName: "plus.circle.fill").font(.system(size: 17)).foregroundStyle(.tint)
            }
            .padding(.horizontal, 4).padding(.vertical, 9).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("添加\(place.name) · \(place.zone.identifier)")
    }
}
