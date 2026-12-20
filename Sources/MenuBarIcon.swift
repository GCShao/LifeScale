import AppKit

/// 在菜单栏画一个「进度环」模板图。
/// isTemplate = true 让系统自动适配浅色/深色菜单栏，不用管配色。
enum MenuBarIcon {
    static func make(progress: Double) -> NSImage {
        let size: CGFloat = 18
        let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            let center = NSPoint(x: size / 2, y: size / 2)
            let radius: CGFloat = 6.5
            let lineWidth: CGFloat = 2.0

            // 轨道
            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
            track.lineWidth = lineWidth
            NSColor.black.withAlphaComponent(0.25).setStroke()
            track.stroke()

            // 进度弧：从 12 点方向顺时针
            let p = max(0.001, min(1, progress))
            let arc = NSBezierPath()
            arc.appendArc(withCenter: center,
                          radius: radius,
                          startAngle: 90,
                          endAngle: 90 - 360 * p,
                          clockwise: true)
            arc.lineWidth = lineWidth
            arc.lineCapStyle = .round
            NSColor.black.setStroke()
            arc.stroke()
            return true
        }
        img.isTemplate = true
        return img
    }
}
