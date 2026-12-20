import AppKit

// Finder places the two icons at (140, 175) and (420, 175) from the top left.
let width = 560, height = 324
let output = URL(fileURLWithPath: CommandLine.arguments[1])

func centered(_ string: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color
    ]
    let label = string as NSString
    let extent = label.size(withAttributes: attrs)
    label.draw(at: NSPoint(x: round((CGFloat(width) - extent.width) / 2), y: y),
               withAttributes: attrs)
}

for scale in [1, 2] {
    let pixels = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * scale, pixelsHigh: height * scale,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: pixels)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    NSColor(srgbRed: 0.965, green: 0.975, blue: 0.99, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()
    let navy = NSColor(srgbRed: 0.08, green: 0.19, blue: 0.37, alpha: 1)
    let blue = NSColor(srgbRed: 0.17, green: 0.39, blue: 0.68, alpha: 1)
    NSGradient(starting: navy, ending: blue)!.draw(in: NSRect(x: 0, y: 232, width: 560, height: 92), angle: 12)
    centered("AnyTimezone", y: 276, size: 22, weight: .semibold, color: .white)
    centered("将左侧应用拖到右侧的「应用程序」文件夹", y: 251, size: 13, weight: .regular, color: .white)
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 248, y: 149))
    arrow.line(to: NSPoint(x: 312, y: 149))
    arrow.move(to: NSPoint(x: 297, y: 164))
    arrow.line(to: NSPoint(x: 312, y: 149))
    arrow.line(to: NSPoint(x: 297, y: 134))
    arrow.lineWidth = 4
    arrow.lineJoinStyle = .round
    arrow.lineCapStyle = .round
    blue.setStroke()
    arrow.stroke()
    centered("启动后，在屏幕右上角的菜单栏查看美西和北京时间。", y: 24, size: 12,
             weight: .regular, color: navy)
    NSGraphicsContext.restoreGraphicsState()
    let file = scale == 1 ? "Installer.png" : "Installer@2x.png"
    try pixels.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
}
