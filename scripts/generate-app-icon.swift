#!/usr/bin/env swift
import AppKit

let size = 64
var pixels = [UInt32](repeating: 0, count: size * size)

func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ hex: UInt32) {
    for row in y..<(y + height) {
        for column in x..<(x + width) {
            pixels[row * size + column] = hex
        }
    }
}

// A rounded midnight-blue tile, drawn on the same pixel grid as the cup.
for y in 3..<61 {
    for x in 3..<61 {
        let dx = max(13 - x, 0, x - 50)
        let dy = max(13 - y, 0, y - 50)
        guard dx * dx + dy * dy < 121 else { continue }
        let warmth = max(0, 14 - abs(x - 32) / 2 - abs(y - 28) / 2)
        let shade = y / 8
        pixels[y * size + x] = UInt32(29 + warmth + shade) << 16
            | UInt32(39 + warmth + shade) << 8
            | UInt32(59 + warmth + shade)
    }
}

// Tiny stars, two curling trails of steam, and their muted shadow.
rect(12, 19, 1, 3, 0x769ba4)
rect(11, 20, 3, 1, 0x769ba4)
rect(51, 14, 1, 3, 0xfac889)
rect(50, 15, 3, 1, 0xfac889)
for offset in [0, 13] {
    let x = 23 + offset
    rect(x + 4, 12, 2, 4, 0xffd498)
    rect(x + 2, 16, 2, 3, 0xffd498)
    rect(x + 3, 19, 2, 2, 0xffd498)
    rect(x + 5, 21, 2, 3, 0xffd498)
    rect(x + 4, 24, 2, 3, 0xffd498)
    rect(x + 2, 27, 2, 2, 0xd79670)
}

// Saucer and handle sit behind the cup.
rect(18, 51, 29, 2, 0x111d2b)
rect(22, 50, 21, 1, 0x111d2b)
rect(20, 49, 25, 2, 0xffddb0)
rect(24, 51, 17, 1, 0xb47f69)
rect(47, 33, 5, 3, 0x131f30)
rect(51, 35, 4, 4, 0x131f30)
rect(53, 39, 3, 6, 0x131f30)
rect(51, 45, 4, 3, 0x131f30)
rect(46, 47, 6, 2, 0x131f30)
rect(47, 34, 4, 2, 0xe8b888)
rect(51, 36, 2, 3, 0xe8b888)
rect(53, 39, 2, 6, 0xe8b888)
rect(51, 45, 2, 2, 0xe8b888)
rect(46, 47, 5, 1, 0xe8b888)

// Stepped silhouette and three flat tones keep the ceramic readable at 16px.
rect(18, 33, 30, 7, 0x131f30)
rect(19, 40, 28, 4, 0x131f30)
rect(21, 44, 24, 4, 0x131f30)
rect(24, 48, 18, 2, 0x131f30)
rect(19, 33, 28, 6, 0xffe6c3)
rect(20, 39, 26, 4, 0xf5cda4)
rect(22, 43, 22, 4, 0xf5cda4)
rect(25, 47, 16, 2, 0xdca983)
rect(42, 35, 5, 4, 0xe7b58d)
rect(42, 39, 4, 4, 0xdca983)
rect(41, 43, 3, 4, 0xdca983)
rect(21, 36, 2, 8, 0xfff3d9)
rect(23, 44, 2, 2, 0xfff3d9)

// The dark coffee inset and bright ceramic lip finish the cup.
rect(18, 29, 29, 1, 0x131f30)
rect(16, 30, 33, 4, 0x131f30)
rect(18, 29, 29, 1, 0xffe7c3)
rect(17, 30, 31, 1, 0xffe7c3)
rect(16, 31, 33, 2, 0xffe7c3)
rect(18, 30, 29, 2, 0x8d574a)
rect(21, 30, 12, 1, 0xc5805e)
rect(18, 33, 29, 1, 0xefc49a)

func bitmap(_ dimension: Int) -> NSBitmapImageRep {
    NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: dimension, pixelsHigh: dimension,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    )!
}

let icon = bitmap(size)
for y in 0..<size {
    for x in 0..<size {
        let hex = pixels[y * size + x]
        icon.setColor(NSColor(
            calibratedRed: CGFloat((hex >> 16) & 255) / 255,
            green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255,
            alpha: hex == 0 ? 0 : 1
        ), atX: x, y: y)
    }
}

let fullSize = bitmap(1024)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: fullSize)
NSGraphicsContext.current!.imageInterpolation = .none
NSImage(data: icon.representation(using: .png, properties: [:])!)!
    .draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
NSGraphicsContext.restoreGraphicsState()
let png = fullSize.representation(using: .png, properties: [:])!
let folder = URL(fileURLWithPath: "resources/icons", isDirectory: true)
let iconset = URL(fileURLWithPath: "dist/Steamy.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
let source = folder.appendingPathComponent("Steamy.png")
try png.write(to: source)

for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let pixels = points * scale
    let filename = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    let output = iconset.appendingPathComponent(filename)
    let bitmap = bitmap(pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current!.imageInterpolation = pixels < 64 ? .high : .none
    NSImage(data: png)!.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: output)
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["--convert", "icns", "--output", folder.appendingPathComponent("Steamy.icns").path, iconset.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
