import AppKit

// 生成 1024x1024 的应用图标：深色圆角底 + 绿色进度环
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let size: CGFloat = 1024

let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()

let inset = size * 0.085
let side = size - inset * 2
let rect = NSRect(x: inset, y: inset, width: side, height: side)
let radius = side * 0.225
let plate = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

let bg = NSGradient(starting: NSColor(calibratedRed: 0.16, green: 0.18, blue: 0.21, alpha: 1),
                    ending: NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.08, alpha: 1))!
bg.draw(in: plate, angle: -90)

let center = NSPoint(x: size / 2, y: size / 2)
let ringRadius = side * 0.29
let lineWidth = side * 0.085

let track = NSBezierPath()
track.appendArc(withCenter: center, radius: ringRadius, startAngle: 0, endAngle: 360)
track.lineWidth = lineWidth
NSColor(calibratedWhite: 1, alpha: 0.14).setStroke()
track.stroke()

let arc = NSBezierPath()
arc.appendArc(withCenter: center, radius: ringRadius,
              startAngle: 90, endAngle: 90 - 360 * 0.36, clockwise: true)
arc.lineWidth = lineWidth
arc.lineCapStyle = .round
NSColor(calibratedRed: 0.30, green: 0.85, blue: 0.45, alpha: 1).setStroke()
arc.stroke()

img.unlockFocus()

guard let tiff = img.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    FileHandle.standardError.write(Data("icongen: 无法生成 PNG\n".utf8))
    exit(1)
}

do {
    try png.write(to: URL(fileURLWithPath: outPath))
} catch {
    FileHandle.standardError.write(Data("icongen: 写文件失败 \(error)\n".utf8))
    exit(1)
}
