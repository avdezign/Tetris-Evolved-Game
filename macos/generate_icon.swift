import Cocoa
import CoreGraphics

// Generates a crisp, macOS-native squircle AppIcon.iconset (16x16 through 1024x1024)
let outputDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: outputDir)
try fm.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

func drawIcon(size: Int) -> NSBitmapImageRep {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext

    // Transparent canvas
    cg.clear(CGRect(x: 0, y: 0, width: s, height: s))

    // Standard macOS Big Sur / Sequoia icon inset (~8.5% margin) & squircle radius (~22.5%)
    let margin = s * 0.08
    let rect = CGRect(x: margin, y: margin, width: s - margin * 2, height: s - margin * 2)
    let radius = rect.width * 0.225
    let squircle = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Outer drop shadow
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.04, color: NSColor.black.withAlphaComponent(0.42).cgColor)
    cg.addPath(squircle)
    cg.setFillColor(NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.16, alpha: 1.0).cgColor)
    cg.fillPath()
    cg.restoreGState()

    // Clip to squircle
    cg.saveGState()
    cg.addPath(squircle)
    cg.clip()

    // Rich deep-space obsidian-indigo background gradient
    let cs = CGColorSpaceCreateDeviceRGB()
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor(calibratedRed: 0.04, green: 0.06, blue: 0.15, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.10, green: 0.11, blue: 0.28, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.06, green: 0.05, blue: 0.18, alpha: 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    cg.drawLinearGradient(bgGrad, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])

    // Subtle ambient cyan & magenta radial glow
    let glow1 = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.34).cgColor,
            NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.0).cgColor
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    cg.drawRadialGradient(glow1, startCenter: CGPoint(x: s * 0.32, y: s * 0.72), startRadius: 0, endCenter: CGPoint(x: s * 0.32, y: s * 0.72), endRadius: s * 0.45, options: [])

    let glow2 = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor(calibratedRed: 0.68, green: 0.34, blue: 0.96, alpha: 0.30).cgColor,
            NSColor(calibratedRed: 0.68, green: 0.34, blue: 0.96, alpha: 0.0).cgColor
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    cg.drawRadialGradient(glow2, startCenter: CGPoint(x: s * 0.72, y: s * 0.28), startRadius: 0, endCenter: CGPoint(x: s * 0.72, y: s * 0.28), endRadius: s * 0.45, options: [])

    // Subtle background grid lines
    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.06).cgColor)
    cg.setLineWidth(max(1.0, s * 0.0025))
    let gridStep = rect.width / 6.0
    for i in 1..<6 {
        let x = rect.minX + CGFloat(i) * gridStep
        cg.move(to: CGPoint(x: x, y: rect.minY))
        cg.addLine(to: CGPoint(x: x, y: rect.maxY))
        let y = rect.minY + CGFloat(i) * gridStep
        cg.move(to: CGPoint(x: rect.minX, y: y))
        cg.addLine(to: CGPoint(x: rect.maxX, y: y))
    }
    cg.strokePath()

    // Draw interlocking beveled Tetromino composition on a 4x4 centered grid
    let cell = rect.width * 0.165
    let gap = cell * 0.08
    let originX = rect.midX - cell * 2.0
    let originY = rect.midY - cell * 2.0

    func drawMino(col: Int, row: Int, topColor: NSColor, bottomColor: NSColor, glowColor: NSColor, star: Bool = false) {
        let bx = originX + CGFloat(col) * cell + gap * 0.5
        let by = originY + CGFloat(row) * cell + gap * 0.5
        let bs = cell - gap
        let br = bs * 0.2
        let path = CGPath(roundedRect: CGRect(x: bx, y: by, width: bs, height: bs), cornerWidth: br, cornerHeight: br, transform: nil)

        // Block glow
        cg.saveGState()
        cg.setShadow(offset: .zero, blur: s * 0.028, color: glowColor.withAlphaComponent(0.65).cgColor)
        cg.addPath(path)
        cg.setFillColor(bottomColor.cgColor)
        cg.fillPath()
        cg.restoreGState()

        // Gradient fill
        cg.saveGState()
        cg.addPath(path)
        cg.clip()
        let grad = CGGradient(colorsSpace: cs, colors: [topColor.cgColor, bottomColor.cgColor] as CFArray, locations: [0.0, 1.0])!
        cg.drawLinearGradient(grad, start: CGPoint(x: bx, y: by + bs), end: CGPoint(x: bx, y: by), options: [])

        // Specular top bevel
        let bevelH = bs * 0.26
        let bevelRect = CGRect(x: bx + bs * 0.08, y: by + bs - bevelH - bs * 0.06, width: bs * 0.84, height: bevelH)
        let bevelPath = CGPath(roundedRect: bevelRect, cornerWidth: br * 0.5, cornerHeight: br * 0.5, transform: nil)
        cg.addPath(bevelPath)
        cg.setFillColor(NSColor.white.withAlphaComponent(0.32).cgColor)
        cg.fillPath()
        cg.restoreGState()

        // Crisp rim
        cg.addPath(path)
        cg.setStrokeColor(NSColor.white.withAlphaComponent(0.35).cgColor)
        cg.setLineWidth(max(0.8, s * 0.003))
        cg.strokePath()

        // Evolved Star emblem on special golden core block
        if star && size >= 64 {
            let cx = bx + bs * 0.5
            let cy = by + bs * 0.5
            let outerR = bs * 0.27
            let innerR = bs * 0.11
            let starPath = CGMutablePath()
            for i in 0..<8 {
                let angle = CGFloat(i) * .pi / 4.0 + .pi / 2.0
                let r = (i % 2 == 0) ? outerR : innerR
                let pt = CGPoint(x: cx + cos(angle) * r, y: cy + sin(angle) * r)
                if i == 0 { starPath.move(to: pt) } else { starPath.addLine(to: pt) }
            }
            starPath.closeSubpath()
            cg.addPath(starPath)
            cg.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
            cg.fillPath()
        }
    }

    // Palette
    let cyanTop = NSColor(calibratedRed: 0.45, green: 0.93, blue: 1.0, alpha: 1.0)
    let cyanBot = NSColor(calibratedRed: 0.04, green: 0.65, blue: 0.86, alpha: 1.0)
    let purpleTop = NSColor(calibratedRed: 0.84, green: 0.55, blue: 1.0, alpha: 1.0)
    let purpleBot = NSColor(calibratedRed: 0.54, green: 0.18, blue: 0.88, alpha: 1.0)
    let goldTop = NSColor(calibratedRed: 1.0, green: 0.88, blue: 0.36, alpha: 1.0)
    let goldBot = NSColor(calibratedRed: 0.92, green: 0.56, blue: 0.05, alpha: 1.0)
    let coralTop = NSColor(calibratedRed: 1.0, green: 0.52, blue: 0.62, alpha: 1.0)
    let coralBot = NSColor(calibratedRed: 0.85, green: 0.16, blue: 0.34, alpha: 1.0)
    let greenTop = NSColor(calibratedRed: 0.42, green: 0.96, blue: 0.65, alpha: 1.0)
    let greenBot = NSColor(calibratedRed: 0.08, green: 0.66, blue: 0.38, alpha: 1.0)

    // Bottom Cyan I-piece (row 0, cols 0..3)
    for c in 0..<4 {
        drawMino(col: c, row: 0, topColor: cyanTop, bottomColor: cyanBot, glowColor: cyanTop)
    }

    // Left Emerald L/S base (row 1 col 0, row 2 col 0)
    drawMino(col: 0, row: 1, topColor: greenTop, bottomColor: greenBot, glowColor: greenTop)
    drawMino(col: 0, row: 2, topColor: greenTop, bottomColor: greenBot, glowColor: greenTop)

    // Hero Purple T-piece in center-upper (row 2 cols 1..3, row 3 col 2)
    drawMino(col: 1, row: 2, topColor: purpleTop, bottomColor: purpleBot, glowColor: purpleTop)
    drawMino(col: 2, row: 2, topColor: purpleTop, bottomColor: purpleBot, glowColor: purpleTop)
    drawMino(col: 3, row: 2, topColor: purpleTop, bottomColor: purpleBot, glowColor: purpleTop)
    drawMino(col: 2, row: 3, topColor: purpleTop, bottomColor: purpleBot, glowColor: purpleTop)

    // Radiant Golden "Evolved" Special Core (row 1, col 1 & 2)
    drawMino(col: 1, row: 1, topColor: goldTop, bottomColor: goldBot, glowColor: goldTop, star: true)
    drawMino(col: 2, row: 1, topColor: goldTop, bottomColor: goldBot, glowColor: goldTop)

    // Coral Accent Block (row 1 col 3, row 3 col 3)
    drawMino(col: 3, row: 1, topColor: coralTop, bottomColor: coralBot, glowColor: coralTop)

    // Inner glass border highlight on squircle
    cg.addPath(squircle)
    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
    cg.setLineWidth(max(1.5, s * 0.008))
    cg.strokePath()

    cg.restoreGState()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let sizes: [(String, Int, Int)] = [
    ("icon_16x16.png", 16, 16),
    ("icon_16x16@2x.png", 32, 16),
    ("icon_32x32.png", 32, 32),
    ("icon_32x32@2x.png", 64, 32),
    ("icon_128x128.png", 128, 128),
    ("icon_128x128@2x.png", 256, 128),
    ("icon_256x256.png", 256, 256),
    ("icon_256x256@2x.png", 512, 256),
    ("icon_512x512.png", 512, 512),
    ("icon_512x512@2x.png", 1024, 512)
]

for (name, px, pt) in sizes {
    let rep = drawIcon(size: px)
    rep.size = NSSize(width: pt, height: pt)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: "\(outputDir)/\(name)"))
}

// Also build a spec-compliant Apple .icns file directly if a second argument is passed
if CommandLine.arguments.count > 2 {
    let icnsPath = CommandLine.arguments[2]
    let icnsEntries: [(String, String)] = [
        ("icp4", "icon_16x16.png"),
        ("ic11", "icon_16x16@2x.png"),
        ("icp5", "icon_32x32.png"),
        ("ic12", "icon_32x32@2x.png"),
        ("ic07", "icon_128x128.png"),
        ("ic13", "icon_128x128@2x.png"),
        ("ic08", "icon_256x256.png"),
        ("ic14", "icon_256x256@2x.png"),
        ("ic09", "icon_512x512.png"),
        ("ic10", "icon_512x512@2x.png")
    ]
    var body = Data()
    for (fourCC, filename) in icnsEntries {
        let png = try Data(contentsOf: URL(fileURLWithPath: "\(outputDir)/\(filename)"))
        body.append(fourCC.data(using: .ascii)!)
        var chunkLen = UInt32(png.count + 8).bigEndian
        body.append(Data(bytes: &chunkLen, count: 4))
        body.append(png)
    }
    var icns = Data("icns".utf8)
    var totalLen = UInt32(body.count + 8).bigEndian
    icns.append(Data(bytes: &totalLen, count: 4))
    icns.append(body)
    try icns.write(to: URL(fileURLWithPath: icnsPath))
    print("Generated ICNS at \(icnsPath) (\(icns.count) bytes)")
}

print("Generated iconset in \(outputDir)")
