import AppKit

let size = CGSize(width: 1024, height: 1024)
let symbolConfig = NSImage.SymbolConfiguration(pointSize: 640, weight: .regular, scale: .large)
guard let img = NSImage(systemSymbolName: "ev.charger.fill", accessibilityDescription: nil)?
    .withSymbolConfiguration(symbolConfig) else {
    fputs("Failed to load SF Symbol\n", stderr)
    exit(1)
}
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
rep.size = size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.clear.set()
NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
let aspect = min(size.width / img.size.width, size.height / img.size.height) * 0.72
let w = img.size.width * aspect
let h = img.size.height * aspect
let x = (size.width - w) / 2
let y = (size.height - h) / 2
img.draw(in: NSRect(x: x, y: y, width: w, height: h), from: .zero, operation: .sourceOver, fraction: 1.0)
NSGraphicsContext.restoreGraphicsState()
guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/AppIcon-template.png"
try data.write(to: URL(fileURLWithPath: out))
