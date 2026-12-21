import AppKit
import SwiftUI
import WorldClockCore

final class StatusController: NSObject, NSPopoverDelegate {
    private let store: ClockStore
    private let pointerLocation: () -> NSPoint
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let view = StripView()
    let panel = NSPopover()
    private var settings: NSWindow?
    private var pendingHover: DispatchWorkItem?
    private var hoverTimer: Timer?
    private var leaveTime: Date?
    private var contextMenuOpen = false

    init(store: ClockStore = ClockStore(), pointerLocation: @escaping () -> NSPoint = { NSEvent.mouseLocation }) {
        self.store = store
        self.pointerLocation = pointerLocation
        super.init()
        guard let button = item.button else { return }
        button.title = ""
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        view.frame = button.bounds
        view.autoresizingMask = [.width, .height]
        button.addSubview(view)
        let tracking = NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
                                      owner: self, userInfo: nil)
        button.addTrackingArea(tracking)
        panel.delegate = self
        panel.behavior = .transient
        panel.animates = false
        store.onTick = { [weak self] in self?.refresh() }
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                                name: NSApplication.didChangeScreenParametersNotification, object: nil)
        refresh()
    }

    deinit {
        pendingHover?.cancel()
        hoverTimer?.invalidate()
        NSStatusBar.system.removeStatusItem(item)
    }

    @objc private func refresh() {
        let strip = store.strip
        let length = strip.width + 12
        if item.length != length { item.length = length }
        view.strip = strip
        let accessible = store.preferences.clocks.prefix(strip.visibleCount).compactMap { clock -> String? in
            guard let place = store.catalog[clock.id] else { return nil }
            let date = store.text.detailDate(at: store.now, in: place.zone)
            let time = store.text.time(at: store.now, in: place.zone, display: store.preferences.display)
            return "\(clock.title(for: place)) \(date) \(time)"
        }
        item.button?.setAccessibilityLabel(accessible.joined(separator: "，"))
    }

    @objc private func clicked() {
        pendingHover?.cancel()
        if NSApp.currentEvent?.type == .rightMouseDown || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            panel.close()
            showContextMenu()
        } else {
            togglePanel()
        }
    }

    func togglePanel() {
        if hoverTimer != nil {
            // A click keeps an already open hover panel on screen until clicked away.
            stopAutoClose()
        } else if panel.isShown {
            panel.close()
        } else {
            openPanel()
        }
    }

    @objc func mouseEntered(with event: NSEvent) { beginHover() }

    func beginHover() {
        guard store.preferences.openOnHover, !panel.isShown, !contextMenuOpen else { return }
        pendingHover?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.pointerOverButton, !self.panel.isShown, self.store.preferences.openOnHover else { return }
            self.openPanel()
            if self.panel.isShown { self.startAutoClose() }
        }
        pendingHover = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    @objc func mouseExited(with event: NSEvent) { pendingHover?.cancel() }

    private var pointerOverButton: Bool {
        guard let button = item.button, let window = button.window else { return false }
        let bounds = window.convertToScreen(button.convert(button.bounds, to: nil))
        return bounds.contains(pointerLocation())
    }

    private func startAutoClose() {
        stopAutoClose()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self, let frame = self.panel.contentViewController?.view.window?.frame else { return }
            if self.pointerOverButton || frame.insetBy(dx: -5, dy: -6).contains(self.pointerLocation()) {
                self.leaveTime = nil
            } else if let left = self.leaveTime {
                if Date().timeIntervalSince(left) > 0.22 { self.panel.close() }
            } else {
                self.leaveTime = Date()
            }
        }
        hoverTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopAutoClose() {
        hoverTimer?.invalidate()
        hoverTimer = nil
        leaveTime = nil
    }

    func popoverDidClose(_ notification: Notification) {
        stopAutoClose()
        item.button?.highlight(false)
        panel.contentViewController = nil
    }

    private func openPanel() {
        guard let button = item.button else { return }
        let maxHeight = (button.window?.screen?.visibleFrame.height ?? 800) - 36
        let root = WorldPanel(store: store, maxHeight: maxHeight) { [weak self] in self?.showSettings($0) }
        let controller = NSHostingController(rootView: root)
        panel.contentViewController = controller
        panel.contentSize = controller.view.fittingSize
        panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        button.highlight(true)
    }

    private func showContextMenu() {
        guard let button = item.button else { return }
        let menu = NSMenu()
        menu.addItem(withTitle: "编辑时钟…", action: #selector(editClocks), keyEquivalent: "").target = self
        menu.addItem(withTitle: "显示设置…", action: #selector(editDisplay), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "日历设置…", action: #selector(editCalendar), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 AnyTimezone", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        contextMenuOpen = true
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 3), in: button)
        contextMenuOpen = false
    }

    @objc func editDisplay() { showSettings(.appearance) }
    @objc private func editCalendar() { showSettings(.calendar) }
    @objc private func editClocks() { showSettings(.cities) }

    func showSettings(_ page: SettingsPage) {
        pendingHover?.cancel()
        panel.close()
        let controller = NSHostingController(rootView: SettingsView(store: store, page: page))
        let size = controller.view.fittingSize
        if settings == nil {
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                                  styleMask: [.titled, .closable, .miniaturizable],
                                  backing: .buffered, defer: false)
            window.contentViewController = controller
            window.setContentSize(size)
            window.title = "AnyTimezone"
            window.isReleasedWhenClosed = false
            window.center()
            window.setFrameAutosaveName("SettingsWindow")
            settings = window
        } else {
            settings?.contentViewController = controller
            settings?.setContentSize(size)
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }
}
