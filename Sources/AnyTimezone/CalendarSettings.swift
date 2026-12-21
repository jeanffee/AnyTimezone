import SwiftUI
import WorldClockCore

struct CalendarSettings: View {
    @ObservedObject var store: ClockStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle(isOn: $store.calendarOptions.enabled) {
                Label("在时钟面板中显示月历", systemImage: "calendar")
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            Divider()
            Group {
                HStack {
                    Text("今天的时区")
                    Spacer()
                    Picker("今天的时区", selection: selectedRegion) {
                        Text("跟随首个时钟").tag(String?.none)
                        Text("跟随系统时区").tag(String?("local"))
                        Divider()
                        ForEach(store.preferences.clocks) { clock in
                            if let place = store.catalog[clock.id], !place.isLocal {
                                Text(place.flag + " " + clock.title(for: place)).tag(String?(place.id))
                            }
                        }
                    }
                    .labelsHidden().frame(width: 202, alignment: .trailing)
                }
                HStack {
                    Text("每周开始于")
                    Spacer()
                    Picker("每周开始于", selection: $store.calendarOptions.mondayFirst) {
                        Text("周一").tag(true)
                        Text("周日").tag(false)
                    }
                    .pickerStyle(.segmented).labelsHidden().frame(width: 202, alignment: .trailing)
                }
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(isOn: $store.calendarOptions.showChina) {
                        Label("中国节假日和补班", systemImage: "circle.fill")
                            .labelStyle(HolidayLabelStyle(color: .red))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("含 2025–2027 年国务院公布的放假安排。红点标记假期，橙色「班」标记周末补班。")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(isOn: $store.calendarOptions.showUS) {
                        Label("美国联邦假日", systemImage: "circle.fill")
                            .labelStyle(HolidayLabelStyle(color: .blue))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("蓝点标记全国性联邦假日及常规补休日，不含州假日和临时放假。")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .toggleStyle(.switch)
            .disabled(!store.calendarOptions.enabled)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 16)
    }

    private var selectedRegion: Binding<String?> {
        Binding(get: {
            let id = store.calendarOptions.placeID
            return id == "local" || store.preferences.clocks.contains { $0.id == id } ? id : nil
        }, set: { store.calendarOptions.placeID = $0 })
    }
}

private struct HolidayLabelStyle: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 7) {
            configuration.icon.font(.system(size: 8)).foregroundStyle(color)
            configuration.title.fontWeight(.medium)
        }
    }
}
