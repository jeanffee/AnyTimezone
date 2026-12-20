import SwiftUI
import ServiceManagement
import WorldClockCore

struct DisplaySettings: View {
    @ObservedObject var store: ClockStore

    var body: some View {
        let display = $store.preferences.display
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                row("排列") {
                    Picker("排列", selection: display.layout) {
                        ForEach(Layout.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                }
                row("标识") {
                    Picker("标识", selection: display.caption) {
                        ForEach(Caption.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.frame(maxWidth: 154)
                }
                row("分隔") {
                    Picker("分隔", selection: display.separator) {
                        ForEach(Separator.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                }
                Divider()
                row("日期格式") {
                    Picker("日期格式", selection: display.dateStyle) {
                        ForEach(DateStyle.allCases, id: \.self) { style in
                            Text(example(style)).tag(style)
                        }
                    }
                    .frame(maxWidth: 154)
                }
                if display.dateStyle.wrappedValue == .custom {
                    TextField("例如 yyyy.MM.dd", text: display.customDate)
                        .textFieldStyle(.roundedBorder)
                    let valid = DateStyle.valid(display.customDate.wrappedValue)
                    Text(valid ? "可用 yyyy、yy、MM、M、dd、d、EEE 和分隔符。" : "格式无效，暂用 MM/dd。可输入 yyyy.MM.dd 等格式。")
                        .font(.caption).foregroundStyle(valid ? Color.secondary : Color.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Toggle("显示星期", isOn: display.weekday)
                    .disabled(display.wrappedValue.datePattern.contains("E"))
                row("时间制式") {
                    Picker("时间制式", selection: display.use24Hour) {
                        Text("12 小时").tag(false)
                        Text("24 小时").tag(true)
                    }.pickerStyle(.segmented).frame(width: 154)
                }
                Toggle("显示秒数", isOn: display.seconds)
                Divider()
                row("字号") {
                    Text("\(display.wrappedValue.fontSize) pt").monospacedDigit()
                    Stepper("字号", value: display.fontSize, in: 11...15)
                }
                .disabled(display.wrappedValue.layout == .stacked)
                HStack {
                    Toggle("加粗时间", isOn: display.boldTime)
                    Spacer()
                    Button("恢复默认显示") { store.preferences.display = Display() }
                        .controlSize(.small)
                }
            }
            .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 16)
        }
    }

    private func row<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 6) {
            Text(title).fixedSize()
            Spacer(minLength: 5)
            control().labelsHidden()
        }
        .frame(minHeight: 23)
    }

    private func example(_ style: DateStyle) -> String {
        switch style {
        case .compact: return "12/31"
        case .chinese: return "12月31日"
        case .dash: return "12-31"
        case .european: return "31/12"
        case .english: return "Dec 31"
        case .iso: return "2026-12-31"
        case .custom, .hidden: return style.rawValue
        }
    }
}

struct LoginOption: View {
    @State private var status = SMAppService.mainApp.status
    @State private var message: String?
    @State private var changing = false

    var body: some View {
        HStack {
            Toggle("登录时启动", isOn: Binding(get: {
                status == .enabled || status == .requiresApproval
            }, set: { enabled in
                changing = true
                Task { @MainActor in
                    do {
                        if enabled {
                            try SMAppService.mainApp.register()
                        } else {
                            try await SMAppService.mainApp.unregister()
                        }
                    } catch {
                        message = "请将 AnyTimezone.app 放到“应用程序”文件夹后再试。\n\(error.localizedDescription)"
                    }
                    status = SMAppService.mainApp.status
                    changing = false
                }
            })).disabled(changing)
            if status == .requiresApproval {
                Button("在系统设置中允许") { SMAppService.openSystemSettingsLoginItems() }
                    .controlSize(.small)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status = SMAppService.mainApp.status
        }
        .alert("无法更改登录项", isPresented: Binding(get: { message != nil }, set: {
            if !$0 { message = nil }
        })) {
            Button("好") { message = nil }
        } message: { Text(message ?? "") }
    }
}
