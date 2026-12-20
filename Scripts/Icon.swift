import AppKit

func paintIcon() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 84, y: 84, width: 856, height: 856),
                            xRadius: 196, yRadius: 196)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = .init(width: 0, height: -12)
    shadow.set()
    NSColor.black.setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    let blue = NSColor(srgbRed: 0.15, green: 0.62, blue: 1, alpha: 1)
    let navy = NSColor(srgbRed: 0.045, green: 0.12, blue: 0.36, alpha: 1)
    NSGradient(starting: blue, ending: navy)!.draw(in: tile, angle: -70)
    NSColor.white.withAlphaComponent(0.3).setStroke()
    tile.lineWidth = 5
    tile.stroke()
    let center = NSPoint(x: 512, y: 512)
    let ring = NSBezierPath(ovalIn: NSRect(x: 198, y: 198, width: 628, height: 628))
    ring.lineWidth = 38
    NSColor.white.setStroke()
    ring.stroke()

    NSColor.white.withAlphaComponent(0.28).setStroke()
    let meridian = NSBezierPath(ovalIn: NSRect(x: 361, y: 198, width: 302, height: 628))
    meridian.lineWidth = 17
    meridian.stroke()
    let latitude = NSBezierPath(ovalIn: NSRect(x: 198, y: 395, width: 628, height: 234))
    latitude.lineWidth = 17
    latitude.stroke()
    NSColor.white.setStroke()
    let hands = NSBezierPath()
    hands.move(to: .init(x: 397, y: 610))
    hands.line(to: center)
    hands.line(to: .init(x: 682, y: 675))
    hands.lineWidth = 52
    hands.lineJoinStyle = .round
    hands.lineCapStyle = .round
    hands.stroke()
    let sun = NSBezierPath(ovalIn: NSRect(x: 665, y: 665, width: 136, height: 136))
    NSColor(srgbRed: 0.1, green: 0.35, blue: 0.68, alpha: 1).setStroke()
    sun.lineWidth = 28
    sun.stroke()
    NSColor(srgbRed: 1, green: 0.76, blue: 0.19, alpha: 1).setFill()
    sun.fill()
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(px)/1024, y: CGFloat(px)/1024)
        paintIcon()
        NSGraphicsContext.restoreGraphicsState()
        let file = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(file))
    }
}
