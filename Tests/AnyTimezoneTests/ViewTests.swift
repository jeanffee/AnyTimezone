import AppKit
import SwiftUI
import XCTest
import WorldClockCore
@testable import AnyTimezone

final class ViewTests: XCTestCase {
    @MainActor
    func testCalendarPreferencesPreserveExistingClocks() throws {
        _ = NSApplication.shared
        let domain = "AnyTimezone.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        var previous = Preferences()
        previous.clocks[0].alias = "美西"
        previous.display.layout = .stacked
        let stored = try JSONEncoder().encode(previous)
        defaults.set(stored, forKey: "clocks.v1")
        let store = ClockStore(defaults: defaults)
        XCTAssertEqual(store.calendarClock.id, "America/Los_Angeles")
        XCTAssertEqual(store.calendarOptions, CalendarOptions())
        store.calendarOptions.placeID = "Beijing"
        store.calendarOptions.mondayFirst = false
        store.calendarOptions.showUS = false
        store.calendarOptions.enabled = false
        let reloaded = ClockStore(defaults: defaults)
        XCTAssertEqual(reloaded.calendarClock.id, "Beijing")
        XCTAssertEqual(reloaded.calendarOptions, store.calendarOptions)
        XCTAssertEqual(reloaded.preferences, previous)
        XCTAssertEqual(defaults.data(forKey: "clocks.v1"), stored)
        reloaded.preferences.remove("Beijing")
        XCTAssertEqual(reloaded.calendarClock.id, "America/Los_Angeles")
        reloaded.calendarOptions.placeID = "local"
        XCTAssertEqual(reloaded.calendarClock.id, "local")
    }

    @MainActor
    func testSmallScreenWithManyClocks() throws {
        _ = NSApplication.shared
        let domain = "AnyTimezone.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let store = ClockStore(defaults: defaults)
        for place in store.catalog.places.prefix(12) { store.preferences.add(place) }
        let panel = WorldPanel(store: store, maxHeight: 570, edit: { _ in })
        let size = try render(panel.background(Color(nsColor: .windowBackgroundColor)), "ShortScreen")
        XCTAssertLessThanOrEqual(size.height, 570)
        XCTAssertGreaterThan(size.height, 500)
    }

    @MainActor
    func testNativeStatusItem() async throws {
        _ = NSApplication.shared
        let domain = "AnyTimezone.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let store = ClockStore(defaults: defaults)
        let controller = StatusController(store: store)
        let button = try XCTUnwrap(controller.item.button)
        try await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertTrue(controller.item.isVisible)
        XCTAssertNotNil(button.target)
        XCTAssertNotNil(button.action)
        let view = try XCTUnwrap(button.subviews.compactMap { $0 as? StripView }.first)
        XCTAssertGreaterThanOrEqual(view.bounds.width, store.strip.width)
        XCTAssertGreaterThanOrEqual(view.bounds.height, 20)
        XCTAssertNotNil(view.window)
        try savePreview(view, "MenuBar")
        controller.togglePanel()
        XCTAssertTrue(controller.panel.isShown)
        XCTAssertEqual(controller.panel.contentSize.width, 344, accuracy: 1)
        let fullHeight = controller.panel.contentSize.height
        XCTAssertGreaterThan(fullHeight, 500)
        controller.togglePanel()
        XCTAssertFalse(controller.panel.isShown)
        store.calendarOptions.enabled = false
        controller.togglePanel()
        XCTAssertEqual(fullHeight - controller.panel.contentSize.height, MonthView.height, accuracy: 2)
        controller.togglePanel()
        let previous = view.bounds.width
        store.preferences.display.layout = .stacked
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertLessThan(view.bounds.width, previous)
        XCTAssertGreaterThanOrEqual(view.bounds.width, store.strip.width)
        try savePreview(view, "MenuStacked")
    }

    @MainActor
    func testHoverAndPin() async throws {
        _ = NSApplication.shared
        let domain = "AnyTimezone.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let store = ClockStore(defaults: defaults)
        var pointer = NSPoint.zero
        let controller = StatusController(store: store, pointerLocation: { pointer })
        let button = try XCTUnwrap(controller.item.button)
        try await Task.sleep(nanoseconds: 150_000_000)
        let window = try XCTUnwrap(button.window)
        let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
        let center = NSPoint(x: frame.midX, y: frame.midY)
        pointer = center
        controller.beginHover()
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertTrue(controller.panel.isShown)
        pointer = .zero
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertFalse(controller.panel.isShown)
        pointer = center
        controller.beginHover()
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertTrue(controller.panel.isShown)
        controller.togglePanel()
        pointer = .zero
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(controller.panel.isShown)
        controller.togglePanel()
        store.preferences.openOnHover = false
        pointer = center
        controller.beginHover()
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertFalse(controller.panel.isShown)
    }

    @MainActor
    func testSettingsAndMenu() async throws {
        _ = NSApplication.shared
        let domain = "AnyTimezone.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let store = ClockStore(defaults: defaults)
        let strip = store.strip
        XCTAssertEqual(strip.visibleCount, 2)
        XCTAssertTrue((150...300).contains(strip.width))

        let panel = WorldPanel(store: store, edit: { _ in })
        let panelSize = try render(panel.background(Color(nsColor: .windowBackgroundColor)), "Panel")
        XCTAssertEqual(panelSize.width, 344)
        XCTAssertGreaterThan(panelSize.height, 500)
        XCTAssertLessThan(panelSize.height, 570)
        _ = try render(panel.background(Color(nsColor: .windowBackgroundColor)), "PanelDark", dark: true)
        _ = try render(SettingsView(store: store, page: .calendar), "CalendarSettings")
        _ = try render(MonthView(today: CivilDay(2027, 2, 10), region: "美国西海岸", options: store.calendarOptions)
            .background(Color(nsColor: .windowBackgroundColor)), "February")
        _ = try render(MonthView(today: CivilDay(2026, 6, 19), region: "北京", options: store.calendarOptions)
            .background(Color(nsColor: .windowBackgroundColor)), "Overlap")
        let settings = SettingsView(store: store, page: .cities)
        let windowSize = try render(settings, "Cities")
        XCTAssertEqual(windowSize, CGSize(width: 748, height: 600))
        _ = try render(SettingsView(store: store, page: .appearance), "Display")
        _ = try render(SettingsView(store: store, page: .appearance), "Dark", dark: true)
        store.preferences.add(try XCTUnwrap(store.catalog["America/New_York"]))
        store.preferences.visibleCount = 3
        store.preferences.display.layout = .stacked
        store.preferences.display.weekday = true
        store.preferences.display.seconds = true
        _ = try render(SettingsView(store: store, page: .appearance), "Stacked")
        XCTAssertEqual(ClockStore(defaults: defaults).preferences, store.preferences)
        let small = ClockStrip(readings: store.barReadings, display: store.preferences.display, maxWidth: 125)
        XCTAssertEqual(small.visibleCount, 1)
        XCTAssertEqual(small.overflow, 2)
    }

    @MainActor
    private func render<V: View>(_ content: V, _ name: String, dark: Bool = false) throws -> CGSize {
        let controller = NSHostingController(rootView: content)
        let view = controller.view
        let size = view.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentViewController = controller
        window.setContentSize(size)
        view.layoutSubtreeIfNeeded()
        try savePreview(view, name)
        return size
    }

    @MainActor
    private func savePreview(_ view: NSView, _ name: String) throws {
        if let path = ProcessInfo.processInfo.environment["PREVIEW_DIR"] {
            let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let image = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            try image.write(to: URL(fileURLWithPath: path).appendingPathComponent(name + ".png"))
        }
    }
}
