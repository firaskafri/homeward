#!/usr/bin/env swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Run on macOS: swift scripts/render-app-icon.swift [--check]
// Render the geometry afresh for every size. The page, its turned corner and
// the single ink rule all fit a 16-unit grid; none depends on fine outlines.
private struct Catalog: Decodable { let images: [Slot] }
private struct Slot: Equatable, Decodable {
    let filename: String
    let idiom: String
    let scale: String
    let size: String
}
private enum RenderError: Error {
    case usage, invalidCatalog, graphicsContext, pngEncoding, stale(String)
}

private let sizes = [16, 32, 128, 256, 512]
private let pixelSizes = Set(sizes.flatMap { [$0, $0 * 2] }).sorted()
private func filename(_ pixels: Int) -> String { "till-tomorrow-\(pixels).png" }
private let directory = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("TillTomorrowApp/Assets.xcassets/AppIcon.appiconset", isDirectory: true)
private let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

private func color(_ rgb: UInt32) -> CGColor {
    let components = [16, 8, 0].map { CGFloat((rgb >> $0) & 255) / 255 } + [1]
    return CGColor(colorSpace: srgb, components: components)!
}

private func icon(_ pixels: Int) throws -> Data {
    guard let ctx = CGContext(data: nil, width: pixels, height: pixels,
                              bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw RenderError.graphicsContext }
    // Draw in top-left coordinates like the companion SVG in site/assets/.
    ctx.translateBy(x: 0, y: CGFloat(pixels))
    let scale = CGFloat(pixels) / 16
    ctx.scaleBy(x: scale, y: -scale)
    ctx.setShouldAntialias(true)

    let ink = color(0x21352F)
    let tile = CGPath(roundedRect: CGRect(x: 1, y: 1, width: 14, height: 14),
                      cornerWidth: 3.25, cornerHeight: 3.25, transform: nil)
    ctx.setFillColor(ink)
    ctx.addPath(tile)
    ctx.fillPath()

    let page = CGMutablePath()
    page.move(to: CGPoint(x: 4, y: 3))
    page.addLine(to: CGPoint(x: 8, y: 3))
    page.addLine(to: CGPoint(x: 12, y: 7))
    page.addLine(to: CGPoint(x: 12, y: 13))
    page.addLine(to: CGPoint(x: 4, y: 13))
    page.closeSubpath()
    ctx.addPath(page)
    ctx.setFillColor(color(0xF6F3E9))
    ctx.fillPath()

    ctx.move(to: CGPoint(x: 8, y: 3))
    ctx.addLine(to: CGPoint(x: 12, y: 7))
    ctx.addLine(to: CGPoint(x: 8, y: 7))
    ctx.closePath()
    ctx.setFillColor(color(0x9E442E))
    ctx.fillPath()

    ctx.setFillColor(ink)
    ctx.fill(CGRect(x: 6, y: 10, width: 4, height: 1))

    let data = NSMutableData()
    guard let image = ctx.makeImage(), let png = CGImageDestinationCreateWithData(
        data, UTType.png.identifier as CFString, 1, nil
    ) else { throw RenderError.pngEncoding }
    CGImageDestinationAddImage(png, image, nil)
    guard CGImageDestinationFinalize(png) else { throw RenderError.pngEncoding }
    return data as Data
}

private func run() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    guard args.isEmpty || args == ["--check"] else { throw RenderError.usage }
    let expected = sizes.flatMap { size in
        [1, 2].map { Slot(filename: filename(size * $0), idiom: "mac",
                          scale: "\($0)x", size: "\(size)x\(size)") }
    }
    let catalog = try JSONDecoder().decode(Catalog.self, from: Data(
        contentsOf: directory.appendingPathComponent("Contents.json")
    ))
    guard catalog.images == expected else { throw RenderError.invalidCatalog }
    for pixels in pixelSizes {
        let url = directory.appendingPathComponent(filename(pixels))
        let png = try icon(pixels)
        if args.isEmpty {
            try png.write(to: url, options: .atomic)
        } else if try Data(contentsOf: url) != png {
            throw RenderError.stale(url.path)
        }
    }
    print("\(args.isEmpty ? "Rendered" : "Verified") \(pixelSizes.count) Till Tomorrow icons for \(expected.count) macOS slots.")
}
do { try run() } catch {
    FileHandle.standardError.write(Data("Icon renderer: \(error)\n".utf8))
    exit(1)
}