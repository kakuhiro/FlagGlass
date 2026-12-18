// Draws the app icon into Resources/Assets.xcassets/AppIcon.appiconset.
// Run it only after changing the design:  swift scripts/make_icon.swift
//
// The icon follows the macOS grid: an 824-point rounded square centered on a
// 1024-point canvas. A red circle with あ sits on a white field (Japanese), seen
// partly through a pane of blue glass with A (English).
import AppKit

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func drawLetter(_ letter: String, size: CGFloat, center: NSPoint, alpha: CGFloat) {
    let base = NSFont.systemFont(ofSize: size, weight: .bold)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    let text = NSAttributedString(string: letter, attributes: [
        .font: font, .foregroundColor: color(0xFFFFFF, alpha),
    ])
    // Center the glyph itself rather than the line box, which has room for descenders.
    let glyph = text.boundingRect(with: .zero, options: [.usesLineFragmentOrigin, .usesDeviceMetrics])
    text.draw(at: NSPoint(x: center.x - glyph.midX, y: center.y - glyph.midY))
}

func drawIcon(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(pixels) / 1024)
    transform.concat()

    // Drop shadow under the plate, as on other Mac icons.
    let plateRect = NSRect(x: 100, y: 100, width: 824, height: 824)
    let plate = NSBezierPath(roundedRect: plateRect, xRadius: 186, yRadius: 186)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x000000, 0.30)
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowBlurRadius = 24
    shadow.set()
    color(0xFFFFFF).setFill()
    plate.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    plate.addClip()

    // White field.
    NSGradient(starting: color(0xFFFFFF), ending: color(0xE6E9EF))!.draw(in: plate, angle: -90)

    // Red circle with あ, up and to the left so the pane can cover part of it.
    let sunRect = NSRect(x: 200, y: 400, width: 410, height: 410)
    let sun = NSBezierPath(ovalIn: sunRect)
    NSGradient(starting: color(0xE0173F), ending: color(0xB3002B))!.draw(in: sun, angle: -90)
    drawLetter("あ", size: 210, center: NSPoint(x: sunRect.midX - 34, y: sunRect.midY + 30), alpha: 0.96)

    // A pane of blue glass with A, lower right. The red circle shows through it.
    let paneRect = NSRect(x: 430, y: 160, width: 434, height: 434)
    let pane = NSBezierPath(roundedRect: paneRect, xRadius: 96, yRadius: 96)
    NSGraphicsContext.saveGraphicsState()
    let paneShadow = NSShadow()
    paneShadow.shadowColor = color(0x0A1F5C, 0.30)
    paneShadow.shadowOffset = NSSize(width: 0, height: -10)
    paneShadow.shadowBlurRadius = 30
    paneShadow.set()
    color(0x1F5BEA, 0.62).setFill()
    pane.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    pane.addClip()
    NSGradient(starting: color(0x5B92FF, 0.45), ending: color(0x0B2A8F, 0.60))!.draw(in: pane, angle: -60)
    // Light catching the top of the glass.
    NSGradient(starting: color(0xFFFFFF, 0.40), ending: color(0xFFFFFF, 0))!
        .draw(in: NSRect(x: paneRect.minX, y: paneRect.maxY - 150, width: paneRect.width, height: 150), angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    let rim = NSBezierPath(roundedRect: paneRect.insetBy(dx: 3, dy: 3), xRadius: 93, yRadius: 93)
    rim.lineWidth = 6
    color(0xFFFFFF, 0.60).setStroke()
    rim.stroke()
    drawLetter("A", size: 250, center: NSPoint(x: paneRect.midX + 34, y: paneRect.midY - 34), alpha: 0.97)

    NSGraphicsContext.restoreGraphicsState()

    // A hairline around the plate keeps it distinct on a white background.
    let edge = NSBezierPath(roundedRect: plateRect.insetBy(dx: 1, dy: 1), xRadius: 185, yRadius: 185)
    edge.lineWidth = 2
    color(0x000000, 0.10).setStroke()
    edge.stroke()

    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let catalog = root.appending(path: "Resources/Assets.xcassets")
let iconSet = catalog.appending(path: "AppIcon.appiconset")
try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)

let info = #"  "info" : { "author" : "xcode", "version" : 1 }"#
try "{\n\(info)\n}\n".write(to: catalog.appending(path: "Contents.json"), atomically: true, encoding: .utf8)

// Named as in an .iconset, so scripts/build_app.sh can hand the same files to iconutil.
var images: [String] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(size)x\(size).png" : "icon_\(size)x\(size)@2x.png"
        try drawIcon(pixels: size * scale).write(to: iconSet.appending(path: name))
        images.append(
            #"    { "filename" : "\#(name)", "idiom" : "mac", "scale" : "\#(scale)x", "size" : "\#(size)x\#(size)" }"#)
    }
}
try "{\n  \"images\" : [\n\(images.joined(separator: ",\n"))\n  ],\n\(info)\n}\n"
    .write(to: iconSet.appending(path: "Contents.json"), atomically: true, encoding: .utf8)
print("Wrote \(images.count) images to \(iconSet.path)")
