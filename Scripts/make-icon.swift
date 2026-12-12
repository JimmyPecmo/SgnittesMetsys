import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else { exit(1) }
let target = URL(fileURLWithPath: CommandLine.arguments[1])
let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let folder = root.appendingPathComponent("AppIcon.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: root) }
func draw(_ size: Int) throws -> Data {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    let s = CGFloat(size)
    let inset = s * 0.10
    let shape = NSBezierPath(roundedRect: CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2), xRadius: s * 0.19, yRadius: s * 0.19)
    NSGradient(starting: NSColor(calibratedRed: 0.32, green: 0.37, blue: 0.62, alpha: 1), ending: NSColor(calibratedRed: 0.14, green: 0.18, blue: 0.34, alpha: 1))?.draw(in: shape, angle: 90)
    if let gear = NSImage(systemSymbolName: "gearshape.2.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: s * 0.42, weight: .regular)) {
        let rect = CGRect(x: s * 0.21, y: s * 0.21, width: s * 0.58, height: s * 0.58)
        NSColor.white.set()
        gear.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
    }
    image.unlockFocus()
    guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    return png
}
for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: folder.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: folder.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", folder.path, "-o", target.path]
try p.run()
p.waitUntilExit()
guard p.terminationStatus == 0 else { exit(1) }
