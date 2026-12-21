import AppKit
import SwiftUI
import WorldClockCore

final class ClockStore: ObservableObject {
    private static let key = "clocks.v1"
    private static let calendarKey = "calendar.v1"
    private let defaults: UserDefaults
    // Keep new calendar options separate so existing clock lists decode unchanged.
    @Published var calendarOptions: CalendarOptions {
        didSet {
            if let data = try? JSONEncoder().encode(calendarOptions) {
                defaults.set(data, forKey: Self.calendarKey)
            }
        }
    }
    @Published var preferences: Preferences {
        didSet {
            if let data = try? JSONEncoder().encode(preferences) {
                defaults.set(data, forKey: Self.key)
            }
            tick()
        }
    }
    @Published private(set) var now = Date()
    private(set) var catalog: Gazetteer
    private(set) var text = ClockText()
    private var timer: Timer?
    var onTick: (() -> Void)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        calendarOptions = defaults.data(forKey: Self.calendarKey)
            .flatMap { try? JSONDecoder().decode(CalendarOptions.self, from: $0) } ?? CalendarOptions()
        let places = Gazetteer()
        var prefs = defaults.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
        prefs.restoreValidState(in: places)
        catalog = places
        preferences = prefs

        let center = NotificationCenter.default
        for name in [Notification.Name.NSSystemTimeZoneDidChange, .NSSystemClockDidChange] {
            center.addObserver(self, selector: #selector(resync), name: name, object: nil)
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(resync),
                                                          name: NSWorkspace.didWakeNotification, object: nil)
        tick()
    }

    @objc private func resync() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.catalog = Gazetteer()
            self.text = ClockText()
            self.tick()
        }
    }

    private func tick() {
        now = Date()
        onTick?()
        timer?.invalidate()
        // Realign every time so sleep and busy event loops cannot accumulate drift.
        let step: TimeInterval = preferences.display.seconds ? 1 : 60
        let boundary = (floor(now.timeIntervalSince1970 / step) + 1) * step
        let timer = Timer(fire: Date(timeIntervalSince1970: boundary), interval: 0, repeats: false) {
            [weak self] _ in self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    var local: TimeZone { catalog["local"]?.zone ?? .current }

    var calendarClock: Clock {
        if let id = calendarOptions.placeID {
            if let clock = preferences.clocks.first(where: { $0.id == id }) { return clock }
            if id == "local" { return Clock("local") }
        }
        return preferences.clocks.first ?? Clock("local")
    }

    var barReadings: [Reading] {
        preferences.clocks.prefix(preferences.visibleCount).compactMap { clock in
            guard let place = catalog[clock.id] else { return nil }
            return text.reading(for: clock, place: place, at: now, display: preferences.display)
        }
    }

    func copy(_ clock: Clock, place: Place) {
        let time = text.time(at: now, in: place.zone, display: preferences.display)
        let date = text.detailDate(at: now, in: place.zone)
        let offset = ClockText.utc(at: now, zone: place.zone)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString("\(clock.title(for: place)) \(date) \(time) (\(offset))", forType: .string)
    }
}
