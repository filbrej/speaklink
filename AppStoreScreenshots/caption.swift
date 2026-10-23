// Renders captioned App Store screenshots: headline + subline above a framed screenshot.
// usage: swiftc caption.swift -o caption && ./caption <inputDir> <outputDir> [width height]
import AppKit

struct Slide {
    let file: String
    let output: String
    let headline: String
    let subline: String
}

// Order puts the most distinctive features first; search results show the first few
let slides: [Slide] = [
    Slide(file: "01-quick-speak.png", output: "01-quick-speak.png",
          headline: "Speak with one tap",
          subline: "Ready-made phrases, plus your own"),
    Slide(file: "04-help-alarm.png", output: "02-help-alarm.png",
          headline: "Call for help instantly",
          subline: "Repeats out loud, even on silent"),
    Slide(file: "02-type-to-speak.png", output: "03-type-to-speak.png",
          headline: "Type it, hear it",
          subline: "Say anything, in your own words"),
    Slide(file: "03-show-mode.png", output: "04-show-mode.png",
          headline: "Show it, big and clear",
          subline: "Full-screen text for noisy rooms"),
    Slide(file: "05-draw.png", output: "05-draw.png",
          headline: "Draw to explain",
          subline: "Sketch or write, then hold it up"),
    Slide(file: "06-settings.png", output: "06-settings.png",
          headline: "Make it yours",
          subline: "Adjust speed, voice and tile size"),
]

// App palette: light sage background, the app's sage green for headlines
let background = NSColor(red: 0.91, green: 0.95, blue: 0.93, alpha: 1)
let headlineColor = NSColor(red: 0.20, green: 0.40, blue: 0.31, alpha: 1)
let sublineColor = NSColor(red: 0.30, green: 0.36, blue: 0.33, alpha: 1)

func roundedFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    if let descriptor = base.fontDescriptor.withDesign(.rounded) {
        return NSFont(descriptor: descriptor, size: size) ?? base
    }
    return base
}

func render(_ slide: Slide, inputDir: String, outputDir: String, outputSize: NSSize?) throws {
    guard let screenshot = NSImage(contentsOfFile: "\(inputDir)/\(slide.file)"),
          let shotRep = screenshot.representations.first else {
        throw NSError(domain: "caption", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing \(slide.file)"])
    }

    // Output matches the source pixel size unless a size is given; the screenshot is scaled to fit
    let sourceWidth = CGFloat(shotRep.pixelsWide)
    let sourceHeight = CGFloat(shotRep.pixelsHigh)
    let width = outputSize?.width ?? sourceWidth
    let height = outputSize?.height ?? sourceHeight
    let isPad = width / height > 0.6

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height),
        // 32-bit pixels with an unused byte: opaque output that Core Graphics can draw into
        bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: Int(width) * 4, bitsPerPixel: 32
    ) else { return }
    rep.size = NSSize(width: width, height: height)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    defer { NSGraphicsContext.restoreGraphicsState() }

    background.setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()

    // Text block at the top (AppKit's origin is bottom-left)
    let side = width * 0.08
    let headlineSize = width * (isPad ? 0.062 : 0.088)
    let sublineSize = width * (isPad ? 0.030 : 0.044)

    let centered = NSMutableParagraphStyle()
    centered.alignment = .center
    centered.lineBreakMode = .byWordWrapping

    let headline = NSAttributedString(string: slide.headline, attributes: [
        .font: roundedFont(size: headlineSize, weight: .bold),
        .foregroundColor: headlineColor,
        .paragraphStyle: centered,
    ])
    let subline = NSAttributedString(string: slide.subline, attributes: [
        .font: roundedFont(size: sublineSize, weight: .medium),
        .foregroundColor: sublineColor,
        .paragraphStyle: centered,
    ])

    let textWidth = width - side * 2
    let headlineHeight = headline.boundingRect(with: NSSize(width: textWidth, height: .greatestFiniteMagnitude),
                                               options: [.usesLineFragmentOrigin]).height
    let sublineHeight = subline.boundingRect(with: NSSize(width: textWidth, height: .greatestFiniteMagnitude),
                                             options: [.usesLineFragmentOrigin]).height

    let topMargin = height * 0.06
    let headlineTop = height - topMargin
    headline.draw(with: NSRect(x: side, y: headlineTop - headlineHeight, width: textWidth, height: headlineHeight),
                  options: [.usesLineFragmentOrigin])
    let sublineTop = headlineTop - headlineHeight - sublineSize * 0.5
    subline.draw(with: NSRect(x: side, y: sublineTop - sublineHeight, width: textWidth, height: sublineHeight),
                 options: [.usesLineFragmentOrigin])

    // Framed screenshot fills the space below the text, keeping its aspect ratio
    let textBottom = sublineTop - sublineHeight
    let gap = height * 0.04
    let bottomMargin = height * 0.04
    let availableHeight = textBottom - gap - bottomMargin
    let maxWidth = width * (isPad ? 0.80 : 0.82)
    let scale = min(maxWidth / sourceWidth, availableHeight / sourceHeight)
    let shotWidth = sourceWidth * scale
    let shotHeight = sourceHeight * scale
    let shotRect = NSRect(x: (width - shotWidth) / 2, y: bottomMargin + (availableHeight - shotHeight) / 2,
                          width: shotWidth, height: shotHeight)

    let corner = shotWidth * (isPad ? 0.035 : 0.11)
    let bezel = shotWidth * 0.022
    let frameRect = shotRect.insetBy(dx: -bezel, dy: -bezel)
    let framePath = NSBezierPath(roundedRect: frameRect, xRadius: corner + bezel, yRadius: corner + bezel)

    // Soft shadow and a dark device bezel
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.18)
    shadow.shadowBlurRadius = width * 0.03
    shadow.shadowOffset = NSSize(width: 0, height: -width * 0.01)
    shadow.set()
    NSColor(white: 0.12, alpha: 1).setFill()
    framePath.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: shotRect, xRadius: corner, yRadius: corner).addClip()
    screenshot.draw(in: shotRect, from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else { return }
    try png.write(to: URL(fileURLWithPath: "\(outputDir)/\(slide.output)"))
    print("wrote \(slide.output) \(Int(width))x\(Int(height))")
}

let args = CommandLine.arguments
guard args.count == 3 || args.count == 5 else {
    print("usage: caption <inputDir> <outputDir> [width height]")
    exit(1)
}
let outputSize = args.count == 5 ? NSSize(width: Double(args[3]) ?? 0, height: Double(args[4]) ?? 0) : nil
try FileManager.default.createDirectory(atPath: args[2], withIntermediateDirectories: true)
for slide in slides {
    try render(slide, inputDir: args[1], outputDir: args[2], outputSize: outputSize)
}
