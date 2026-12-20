import SwiftUI
import WorldClockCore

/// Shared layout for the real NSStatusItem and its settings preview. Coordinates
/// are in points relative to the centre line of a non-flipped AppKit view.
struct ClockStrip {
    private struct Run {
        let string: String
        let font: NSFont
        let x: CGFloat
        let midY: CGFloat
        let opacity: CGFloat
    }

    private var runs: [Run] = []
    private var lines: [CGFloat] = []
    private(set) var width: CGFloat = 0
    private(set) var visibleCount = 0
    private(set) var overflow = 0

    init(readings: [Reading], display: Display, maxWidth: CGFloat) {
        let size = CGFloat(display.fontSize)
        let regular = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
        let weight: NSFont.Weight = display.boldTime ? .semibold : .regular
        let bold = NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        let caption = NSFont.systemFont(ofSize: size)
        let small = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .medium)
        let stacked = NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: weight)

        for (index, reading) in readings.enumerated() {
            let start = width
            let count = runs.count
            let lineCount = lines.count
            if index > 0 {
                switch display.separator {
                case .space: width += 14
                case .line:
                    lines.append(width + 9)
                    width += 19
                case .dot:
                    width += 6
                    append("·", font: bold, opacity: 0.72)
                    width += 6
                }
            }
            if !reading.caption.isEmpty {
                append(reading.caption, font: caption)
                width += 5
            }
            if reading.date.isEmpty {
                append(reading.time, font: bold)
            } else {
                switch display.layout {
                case .dateFirst:
                    append(reading.date, font: regular)
                    width += 5
                    append(reading.time, font: bold)
                case .timeFirst:
                    append(reading.time, font: bold)
                    width += 5
                    append(reading.date, font: regular)
                case .stacked:
                    let top = Self.measure(reading.date, small)
                    let bottom = Self.measure(reading.time, stacked)
                    let column = max(top, bottom)
                    let left = width
                    width = left + floor((column - top) / 2)
                    append(reading.date, font: small, y: 5.25)
                    width = left + floor((column - bottom) / 2)
                    append(reading.time, font: stacked, y: -5)
                    width = left + column
                }
            }
            // Keep a usable menu item even when a very long format or many regions are selected.
            let reserve: CGFloat = index + 1 < readings.count ? 40 : 0
            if index > 0 && width + reserve > maxWidth {
                runs.removeSubrange(count...)
                lines.removeSubrange(lineCount...)
                width = start + 10
                overflow = readings.count - index
                append("+\(overflow)", font: regular)
                break
            }
            visibleCount += 1
        }
    }

    private static func measure(_ text: String, _ font: NSFont) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    private mutating func append(_ string: String, font: NSFont, y: CGFloat = 0, opacity: CGFloat = 1) {
        runs.append(Run(string: string, font: font, x: width, midY: y, opacity: opacity))
        width += Self.measure(string, font)
    }

    func draw(in bounds: NSRect, color: NSColor) {
        let left = floor(bounds.midX - width / 2)
        for run in runs {
            let font = run.font
            let y = (bounds.midY + run.midY - (font.ascender + font.descender) / 2 + font.descender).rounded()
            (run.string as NSString).draw(at: NSPoint(x: left + run.x, y: y), withAttributes: [
                .font: font, .foregroundColor: color.withAlphaComponent(run.opacity)
            ])
        }
        color.withAlphaComponent(0.36).setFill()
        for x in lines {
            NSRect(x: left + x, y: bounds.midY - 6, width: 1, height: 12).fill()
        }
    }
}

final class StripView: NSView {
    var strip: ClockStrip? { didSet { needsDisplay = true } }
    var preview = false
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }
    override func draw(_ dirtyRect: NSRect) {
        strip?.draw(in: bounds, color: preview ? .white : .labelColor)
    }
}

struct StripPreview: NSViewRepresentable {
    let strip: ClockStrip
    func makeNSView(context: Context) -> StripView {
        let view = StripView()
        view.preview = true
        return view
    }
    func updateNSView(_ view: StripView, context: Context) { view.strip = strip }
}

extension ClockStore {
    var strip: ClockStrip {
        let screen = NSScreen.screens.first
        let available = screen?.auxiliaryTopRightArea?.width ?? (screen?.frame.width ?? 1440) * 0.42
        let limit = max(240, available - 145)
        return ClockStrip(readings: barReadings, display: preferences.display, maxWidth: limit)
    }
}
