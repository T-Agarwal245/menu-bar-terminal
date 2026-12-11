// Renders Resources/AppIcon.icns: a terminal popover hanging from a menu bar.
// Usage: swift scripts/make-icon.swift <output.icns> [preview.png]
import AppKit

let canvas: CGFloat = 1024

/// Draws the icon on a 1024-point canvas with a top-left origin.
func drawIcon(in ctx: CGContext) {
    ctx.translateBy(x: 0, y: canvas)
    ctx.scaleBy(x: 1, y: -1)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(colorSpace: space, components: [CGFloat((hex >> 16) & 0xff) / 255, CGFloat((hex >> 8) & 0xff) / 255,
                                                CGFloat(hex & 0xff) / 255, alpha])!
    }
    func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    // macOS icon grid: an 824-point rounded square centred on the canvas.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = rounded(tile, 185)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: color(0x000000, 0.35))
    ctx.addPath(tilePath); ctx.setFillColor(color(0x1A1B22)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(tilePath); ctx.clip()
    let background = CGGradient(colorsSpace: space, colors: [color(0x3B3F4E), color(0x16171D)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])

    // Menu bar across the top, with a few status items and one highlighted.
    ctx.setFillColor(color(0xFFFFFF, 0.10))
    ctx.fill(CGRect(x: 100, y: 100, width: 824, height: 120))
    ctx.setFillColor(color(0xFFFFFF, 0.06))
    ctx.fill(CGRect(x: 100, y: 218, width: 824, height: 2))
    for x in [636.0, 712, 788] {
        ctx.addPath(rounded(CGRect(x: x, y: 147, width: 48, height: 26), 13))
        ctx.setFillColor(color(0xFFFFFF, 0.28)); ctx.fillPath()
    }
    let item = CGRect(x: 452, y: 128, width: 120, height: 64)
    ctx.addPath(rounded(item, 18)); ctx.setFillColor(color(0xFFFFFF, 0.24)); ctx.fillPath()
    // Tiny terminal glyph in the highlighted item.
    ctx.addPath(rounded(CGRect(x: 482, y: 141, width: 60, height: 38), 8))
    ctx.setStrokeColor(color(0xFFFFFF, 0.9)); ctx.setLineWidth(5); ctx.strokePath()
    ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.move(to: CGPoint(x: 494, y: 151)); ctx.addLine(to: CGPoint(x: 503, y: 159)); ctx.addLine(to: CGPoint(x: 494, y: 167))
    ctx.strokePath()

    // The popover, with its arrow pointing at the highlighted item.
    let panel = CGRect(x: 196, y: 262, width: 632, height: 556)
    let popover = CGMutablePath()
    popover.addPath(rounded(panel, 56))
    popover.move(to: CGPoint(x: 472, y: 263)); popover.addLine(to: CGPoint(x: 512, y: 222)); popover.addLine(to: CGPoint(x: 552, y: 263))
    popover.closeSubpath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 40, color: color(0x000000, 0.45))
    ctx.addPath(popover); ctx.setFillColor(color(0x0D0E12)); ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(rounded(panel.insetBy(dx: 1.5, dy: 1.5), 55))
    ctx.setStrokeColor(color(0xFFFFFF, 0.12)); ctx.setLineWidth(3); ctx.strokePath()

    // Prompt: a green chevron and a cursor block, big enough to read at 16 px.
    ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.setStrokeColor(color(0x34C759)); ctx.setLineWidth(52)
    ctx.move(to: CGPoint(x: 342, y: 438)); ctx.addLine(to: CGPoint(x: 458, y: 540)); ctx.addLine(to: CGPoint(x: 342, y: 642))
    ctx.strokePath()
    ctx.addPath(rounded(CGRect(x: 512, y: 604, width: 196, height: 52), 14))
    ctx.setFillColor(color(0xF2F2F7)); ctx.fillPath()
    ctx.restoreGState()

    // Hairline edge so the tile holds up on dark backgrounds.
    ctx.addPath(rounded(tile.insetBy(dx: 1, dy: 1), 184))
    ctx.setStrokeColor(color(0xFFFFFF, 0.10)); ctx.setLineWidth(2); ctx.strokePath()
}

func render(_ pixels: Int) -> Data {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(pixels) / canvas, y: CGFloat(pixels) / canvas)
    drawIcon(in: ctx)
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}

let args = CommandLine.arguments
guard args.count >= 2 else { fputs("usage: make-icon.swift <output.icns> [preview.png]\n", stderr); exit(2) }
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }
for size in [16, 32, 128, 256, 512] {
    try render(size).write(to: iconset.appendingPathComponent("icon_\(size)x\(size).png"))
    try render(size * 2).write(to: iconset.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
if args.count >= 3 { try render(1024).write(to: URL(fileURLWithPath: args[2])) }
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", iconset.path, "-o", args[1]]
try tool.run(); tool.waitUntilExit()
exit(tool.terminationStatus)
