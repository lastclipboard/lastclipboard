// Draws a square avatar (for the GitHub organization) and writes a 1024×1024 PNG.
// Usage: swift Scripts/make_avatar.swift <output.png>
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
let px = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: px, height: px)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Full square background (GitHub crops the corners itself).
NSGradient(colors: [
    NSColor(calibratedRed: 0.36, green: 0.56, blue: 1.00, alpha: 1),
    NSColor(calibratedRed: 0.16, green: 0.27, blue: 0.86, alpha: 1),
])!.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024), angle: -90)
// Make the clipboard a little bigger, around the centre.
var t = AffineTransform(translationByX: 512, byY: 512); t.scale(1.18); t.translate(x: -512, y: -528); (t as NSAffineTransform).concat()

// Clipboard: white board with a darker clip on top.
let board = NSRect(x: 292, y: 232, width: 440, height: 540)
NSColor.white.setFill()
NSBezierPath(roundedRect: board, xRadius: 56, yRadius: 56).fill()

let clip = NSRect(x: 412, y: 712, width: 200, height: 112)
NSColor(calibratedRed: 0.10, green: 0.17, blue: 0.52, alpha: 1).setFill()
NSBezierPath(roundedRect: clip, xRadius: 40, yRadius: 40).fill()

// Three lines: the history. The top one is highlighted as "the last copy".
let lineColors = [
    NSColor(calibratedRed: 0.22, green: 0.40, blue: 0.96, alpha: 1),
    NSColor(calibratedWhite: 0.80, alpha: 1),
    NSColor(calibratedWhite: 0.80, alpha: 1),
]
let widths: [CGFloat] = [300, 300, 190]
for i in 0..<3 {
    let y = 590 - CGFloat(i) * 112
    lineColors[i].setFill()
    NSBezierPath(roundedRect: NSRect(x: 362, y: y, width: widths[i], height: 52), xRadius: 26, yRadius: 26).fill()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
