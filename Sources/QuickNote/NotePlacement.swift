import CoreGraphics

/// Where the note goes. The areas are the screens without their menu bar and Dock.
enum NotePlacement {
    static let usualSize = CGSize(width: 340, height: 360)
    static let smallestSize = CGSize(width: 280, height: 180)
    private static let gap: CGFloat = 12

    /// Above the floating button, until the note has been moved.
    static func first(above button: CGRect, among areas: [CGRect]) -> CGRect {
        let area = PanelPlacement.home(of: button, among: areas)?.insetBy(dx: gap, dy: gap)
        let frame = CGRect(origin: CGPoint(x: button.minX, y: button.maxY + gap), size: usualSize)
        return area.map { PanelPlacement.clamp(frame, into: $0) } ?? frame
    }

    /// All of the note on the screen that shows most of it, made smaller if it has to be.
    static func fit(_ frame: CGRect, among areas: [CGRect]) -> CGRect {
        guard let area = PanelPlacement.home(of: frame, among: areas) else { return frame }
        let size = CGSize(
            width: min(max(frame.width, smallestSize.width), area.width),
            height: min(max(frame.height, smallestSize.height), area.height)
        )
        return PanelPlacement.clamp(CGRect(origin: frame.origin, size: size), into: area)
    }
}
