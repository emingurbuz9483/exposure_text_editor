import AppKit
import Foundation

// Draws the app icon and writes an .iconset directory. Run at build time so no
// binary image assets need to live in the repository.

func drawIcon(size: CGFloat) -> NSBitmapImageRep {
    let scale = size / 1024.0
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size), pixelsHigh: Int(size),
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    func px(_ value: CGFloat) -> CGFloat { value * scale }

    // Rounded squircle background with a warm indigo gradient.
    let inset = px(60)
    let bounds = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
    let background = NSBezierPath(roundedRect: bounds, xRadius: px(200), yRadius: px(200))
    let gradient = NSGradient(colors: [
        NSColor(srgbRed: 0.36, green: 0.32, blue: 0.90, alpha: 1),
        NSColor(srgbRed: 0.55, green: 0.28, blue: 0.85, alpha: 1),
    ])!
    gradient.draw(in: background, angle: -90)

    // A page sitting on the gradient.
    let pageWidth = px(470)
    let pageHeight = px(560)
    let page = NSRect(x: (size - pageWidth) / 2,
                      y: (size - pageHeight) / 2 - px(10),
                      width: pageWidth, height: pageHeight)
    NSColor.white.withAlphaComponent(0.97).setFill()
    NSBezierPath(roundedRect: page, xRadius: px(34), yRadius: px(34)).fill()

    // Text lines: the first one heavier, standing in for a heading.
    let lineX = page.minX + px(62)
    let lineWidths: [CGFloat] = [px(250), px(346), px(346), px(300), px(210)]
    let lineHeights: [CGFloat] = [px(38), px(20), px(20), px(20), px(20)]
    var y = page.maxY - px(96)
    for (index, width) in lineWidths.enumerated() {
        let height = lineHeights[index]
        let color = index == 0
            ? NSColor(srgbRed: 0.20, green: 0.18, blue: 0.34, alpha: 1)
            : NSColor(srgbRed: 0.62, green: 0.62, blue: 0.70, alpha: 1)
        color.setFill()
        let rect = NSRect(x: lineX, y: y - height, width: width, height: height)
        NSBezierPath(roundedRect: rect, xRadius: height / 2, yRadius: height / 2).fill()
        y -= height + (index == 0 ? px(56) : px(44))
    }

    // Caret, to say "editor" rather than "document".
    NSColor(srgbRed: 0.36, green: 0.32, blue: 0.90, alpha: 1).setFill()
    let caret = NSRect(x: lineX + px(216), y: y - px(4), width: px(10), height: px(56))
    NSBezierPath(roundedRect: caret, xRadius: px(5), yRadius: px(5)).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "./AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outputPath, withIntermediateDirectories: true)

// Only the sizes macOS actually needs; skipping 512@2x keeps the .icns small.
let variants: [(name: String, size: CGFloat)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
]

for variant in variants {
    let rep = drawIcon(size: variant.size)
    guard let data = rep.representation(using: .png, properties: [:]) else { continue }
    try? data.write(to: URL(fileURLWithPath: outputPath).appendingPathComponent(variant.name))
}

print("Wrote \(variants.count) icon sizes to \(outputPath)")
