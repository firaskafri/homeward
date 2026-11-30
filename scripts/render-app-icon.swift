#!/usr/bin/env swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

private struct AssetCatalog: Decodable {
    let images: [IconSlot]
}

private struct IconSlot: Codable, Equatable {
    let filename: String
    let idiom: String
    let scale: String
    let size: String
}

private func renderedPixelSize(for slot: IconSlot) throws -> Int {
    let prefix = "homeward-"
    let suffix = ".png"
    guard slot.filename.hasPrefix(prefix),
          slot.filename.hasSuffix(suffix),
          let size = Int(slot.filename.dropFirst(prefix.count).dropLast(
              suffix.count
          )) else {
        throw RendererError.invalidSlotFilename(slot.filename)
    }
    return size
}

private let repositoryRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
private let outputDirectory = repositoryRoot.appendingPathComponent(
    "HomewardApp/Assets.xcassets/AppIcon.appiconset",
    isDirectory: true
)

private let requiredSlots = [
    IconSlot(
        filename: "homeward-16.png",
        idiom: "mac",
        scale: "1x",
        size: "16x16"
    ),
    IconSlot(
        filename: "homeward-32.png",
        idiom: "mac",
        scale: "2x",
        size: "16x16"
    ),
    IconSlot(
        filename: "homeward-32.png",
        idiom: "mac",
        scale: "1x",
        size: "32x32"
    ),
    IconSlot(
        filename: "homeward-64.png",
        idiom: "mac",
        scale: "2x",
        size: "32x32"
    ),
    IconSlot(
        filename: "homeward-128.png",
        idiom: "mac",
        scale: "1x",
        size: "128x128"
    ),
    IconSlot(
        filename: "homeward-256.png",
        idiom: "mac",
        scale: "2x",
        size: "128x128"
    ),
    IconSlot(
        filename: "homeward-256.png",
        idiom: "mac",
        scale: "1x",
        size: "256x256"
    ),
    IconSlot(
        filename: "homeward-512.png",
        idiom: "mac",
        scale: "2x",
        size: "256x256"
    ),
    IconSlot(
        filename: "homeward-512.png",
        idiom: "mac",
        scale: "1x",
        size: "512x512"
    ),
    IconSlot(
        filename: "homeward-1024.png",
        idiom: "mac",
        scale: "2x",
        size: "512x512"
    ),
]
private let sizes = try Array(
    Set(requiredSlots.map(renderedPixelSize))
).sorted()
private let arguments = Array(CommandLine.arguments.dropFirst())
private let unsupportedArguments = arguments.filter { $0 != "--check" }
guard unsupportedArguments.isEmpty else {
    throw CocoaError(
        .fileReadUnsupportedScheme,
        userInfo: [
            NSLocalizedDescriptionKey:
                "Unsupported arguments: \(unsupportedArguments.joined(separator: ", "))"
        ]
    )
}
private let checkOnly = arguments.contains("--check")

private let manifestURL = outputDirectory.appendingPathComponent("Contents.json")
private let manifest = try JSONDecoder().decode(
    AssetCatalog.self,
    from: Data(contentsOf: manifestURL)
)
guard manifest.images == requiredSlots else {
    throw RendererError.manifestMismatch(manifestURL.path)
}

private func makeColor(
    _ red: CGFloat,
    _ green: CGFloat,
    _ blue: CGFloat,
    _ alpha: CGFloat = 1
) throws -> CGColor {
    guard let color = CGColor(
        colorSpace: CGColorSpaceCreateDeviceRGB(),
        components: [red, green, blue, alpha]
    ) else {
        throw RendererError.colorCreationFailed
    }
    return color
}

private func renderIcon(size: Int) throws -> Data {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw CocoaError(.fileWriteUnknown)
    }

    let scale = CGFloat(size) / 1024
    context.scaleBy(x: scale, y: scale)
    context.setAllowsAntialiasing(true)
    context.setShouldAntialias(true)

    // Apple's macOS icon grid: an 824-point continuous-corner tile centered
    // on the 1024 canvas, leaving room for the system drop shadow.
    let tileRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tile = CGPath(
        roundedRect: tileRect,
        cornerWidth: 185,
        cornerHeight: 185,
        transform: nil
    )

    // Soft contact shadow beneath the tile.
    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -12),
        blur: 28,
        color: try makeColor(0, 0, 0, 0.3)
    )
    context.addPath(tile)
    context.setFillColor(try makeColor(0.2, 0.18, 0.4))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(tile)
    context.clip()

    // Dusk sky: deep indigo at the top easing into warm violet at the
    // horizon, the moment work gives way to home.
    guard let sky = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            try makeColor(38 / 255, 36 / 255, 104 / 255),
            try makeColor(84 / 255, 64 / 255, 168 / 255),
            try makeColor(196 / 255, 110 / 255, 150 / 255),
        ] as CFArray,
        locations: [0, 0.62, 1]
    ) else {
        throw RendererError.gradientCreationFailed
    }
    context.drawLinearGradient(
        sky,
        start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 100),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )

    // Warm light spilling from the doorway across the lower half.
    guard let glow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            try makeColor(255 / 255, 196 / 255, 120 / 255, 0.55),
            try makeColor(255 / 255, 160 / 255, 96 / 255, 0),
        ] as CFArray,
        locations: [0, 1]
    ) else {
        throw RendererError.gradientCreationFailed
    }
    context.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: 512, y: 300),
        startRadius: 8,
        endCenter: CGPoint(x: 512, y: 300),
        endRadius: 420,
        options: []
    )

    // Evening star.
    let star = CGPath(
        ellipseIn: CGRect(x: 690, y: 742, width: 34, height: 34),
        transform: nil
    )
    context.addPath(star)
    context.setFillColor(try makeColor(1, 0.95, 0.86, 0.95))
    context.fillPath()

    // House silhouette: a single solid form reads cleanly at 16 px.
    let house = CGMutablePath()
    house.move(to: CGPoint(x: 512, y: 720))
    house.addLine(to: CGPoint(x: 752, y: 520))
    house.addLine(to: CGPoint(x: 712, y: 520))
    house.addLine(to: CGPoint(x: 712, y: 236))
    house.addLine(to: CGPoint(x: 312, y: 236))
    house.addLine(to: CGPoint(x: 312, y: 520))
    house.addLine(to: CGPoint(x: 272, y: 520))
    house.closeSubpath()

    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -10),
        blur: 24,
        color: try makeColor(20 / 255, 12 / 255, 60 / 255, 0.45)
    )
    context.addPath(house)
    context.setFillColor(try makeColor(250 / 255, 248 / 255, 255 / 255))
    context.fillPath()
    context.restoreGState()

    // Subtle top-to-bottom shading on the house body for depth.
    context.saveGState()
    context.addPath(house)
    context.clip()
    guard let houseShade = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            try makeColor(1, 1, 1, 0),
            try makeColor(214 / 255, 206 / 255, 240 / 255, 0.55),
        ] as CFArray,
        locations: [0, 1]
    ) else {
        throw RendererError.gradientCreationFailed
    }
    context.drawLinearGradient(
        houseShade,
        start: CGPoint(x: 512, y: 720),
        end: CGPoint(x: 512, y: 236),
        options: []
    )
    context.restoreGState()

    // Lit doorway: the threshold Homeward helps you cross.
    let door = CGMutablePath()
    door.move(to: CGPoint(x: 448, y: 236))
    door.addLine(to: CGPoint(x: 448, y: 368))
    door.addArc(
        center: CGPoint(x: 512, y: 368),
        radius: 64,
        startAngle: .pi,
        endAngle: 0,
        clockwise: true
    )
    door.addLine(to: CGPoint(x: 576, y: 236))
    door.closeSubpath()
    context.saveGState()
    context.addPath(door)
    context.clip()
    guard let doorLight = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            try makeColor(255 / 255, 214 / 255, 140 / 255),
            try makeColor(255 / 255, 150 / 255, 72 / 255),
        ] as CFArray,
        locations: [0, 1]
    ) else {
        throw RendererError.gradientCreationFailed
    }
    context.drawLinearGradient(
        doorLight,
        start: CGPoint(x: 512, y: 432),
        end: CGPoint(x: 512, y: 236),
        options: []
    )
    context.restoreGState()

    // Glass-like top highlight and hairline edge, matching current macOS
    // icon lighting.
    guard let highlight = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            try makeColor(1, 1, 1, 0.22),
            try makeColor(1, 1, 1, 0),
        ] as CFArray,
        locations: [0, 1]
    ) else {
        throw RendererError.gradientCreationFailed
    }
    context.drawLinearGradient(
        highlight,
        start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 640),
        options: []
    )
    context.restoreGState()

    let edge = CGPath(
        roundedRect: tileRect.insetBy(dx: 2, dy: 2),
        cornerWidth: 183,
        cornerHeight: 183,
        transform: nil
    )
    context.addPath(edge)
    context.setStrokeColor(try makeColor(1, 1, 1, 0.18))
    context.setLineWidth(4)
    context.strokePath()

    let output = NSMutableData()
    guard let image = context.makeImage(),
          let destination = CGImageDestinationCreateWithData(
              output,
              UTType.png.identifier as CFString,
              1,
              nil
          ) else {
        throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return output as Data
}

for size in sizes {
    let outputURL = outputDirectory.appendingPathComponent("homeward-\(size).png")
    let renderedIcon = try renderIcon(size: size)
    if checkOnly {
        guard FileManager.default.fileExists(atPath: outputURL.path) else {
            throw RendererError.missingIcon(outputURL.path)
        }
        let existingIcon = try Data(contentsOf: outputURL)
        guard existingIcon == renderedIcon else {
            throw RendererError.staleIcon(outputURL.path)
        }
    } else {
        try FileManager.default.createDirectory(
            at: outputDirectory,
            withIntermediateDirectories: true
        )
        try renderedIcon.write(to: outputURL, options: .atomic)
    }
}

private enum RendererError: Error {
    case colorCreationFailed
    case gradientCreationFailed
    case invalidSlotFilename(String)
    case manifestMismatch(String)
    case missingIcon(String)
    case staleIcon(String)
}
