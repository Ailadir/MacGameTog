// Draws all icons. The controller is our own shape on purpose: Apple does not
// allow SF Symbols in app icons. Only needed to change the icons:
//   swift icons/gen.swift icons
//   iconutil -c icns icons/AppIcon.iconset -o icons/AppIcon.icns
import AppKit

let green = NSColor(red: 0.20, green: 0.84, blue: 0.36, alpha: 1)

func writePNG(_ w: Int, _ h: Int, to path: String, draw: () -> Void) {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

// Draws a pill-shaped retro pad, designed on a 64 x 64 grid, centered on
// `center` and scaled so that grid is `size` wide.
func drawPad(center: NSPoint, size: CGFloat, color: NSColor, filled: Bool) {
    let controls = NSBezierPath()
    controls.appendRect(NSRect(x: 12, y: 29, width: 17, height: 6)) // D-pad
    controls.appendRect(NSRect(x: 17.5, y: 23.5, width: 6, height: 5.5))
    controls.appendRect(NSRect(x: 17.5, y: 35, width: 6, height: 5.5))
    controls.appendOval(in: NSRect(x: 36, y: 24, width: 8, height: 8)) // buttons
    controls.appendOval(in: NSRect(x: 45, y: 32, width: 8, height: 8))

    let shape: NSBezierPath
    if filled {
        shape = NSBezierPath(roundedRect: NSRect(x: 1, y: 13, width: 62, height: 38), xRadius: 19, yRadius: 19)
        shape.append(controls)
        shape.windingRule = .evenOdd // cut the controls out
    } else {
        shape = NSBezierPath(roundedRect: NSRect(x: 3.5, y: 15.5, width: 57, height: 33), xRadius: 16.5, yRadius: 16.5)
        shape.lineWidth = 5 * size / 64
    }
    let move = NSAffineTransform()
    move.translateX(by: center.x - size / 2, yBy: center.y - size / 2)
    move.scale(by: size / 64)
    shape.transform(using: move as AffineTransform)
    controls.transform(using: move as AffineTransform)

    color.set()
    if filled {
        shape.fill()
    } else {
        shape.stroke()
        controls.fill()
    }
}

let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

// Menu bar. off.png is a template: macOS picks black or white.
let mid = NSPoint(x: 32, y: 32)
writePNG(64, 64, to: dir + "/off.png") { drawPad(center: mid, size: 64, color: .black, filled: false) }
writePNG(64, 64, to: dir + "/on.png") { drawPad(center: mid, size: 64, color: green, filled: true) }

// README picture of both menu-bar states.
writePNG(320, 112, to: dir + "/states.png") {
    NSColor(white: 0.16, alpha: 1).set()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 320, height: 112), xRadius: 20, yRadius: 20).fill()
    drawPad(center: NSPoint(x: 90, y: 56), size: 72, color: .white, filled: false)
    drawPad(center: NSPoint(x: 230, y: 56), size: 72, color: green, filled: true)
}

// App icon, sized to Apple's icon grid (an 824 px tile on a 1024 px canvas).
func drawAppIcon(_ side: CGFloat) {
    let tile = NSRect(x: 0, y: 0, width: side, height: side)
        .insetBy(dx: side * 100 / 1024, dy: side * 100 / 1024)
    let shape = NSBezierPath(roundedRect: tile, xRadius: side * 185 / 1024, yRadius: side * 185 / 1024)
    NSGradient(starting: NSColor(red: 0.27, green: 0.88, blue: 0.45, alpha: 1),
               ending: NSColor(red: 0.04, green: 0.52, blue: 0.30, alpha: 1))!
        .draw(in: shape, angle: -90)
    drawPad(center: NSPoint(x: side / 2, y: side / 2), size: side * 580 / 1024, color: .white, filled: true)
}
let iconset = dir + "/AppIcon.iconset"
try! FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(pt)x\(pt)" + (scale == 2 ? "@2x" : "") + ".png"
        writePNG(pt * scale, pt * scale, to: iconset + "/" + name) { drawAppIcon(CGFloat(pt * scale)) }
    }
}
writePNG(256, 256, to: dir + "/app.png") { drawAppIcon(256) } // README
