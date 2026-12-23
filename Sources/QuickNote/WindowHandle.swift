import AppKit
import SwiftUI

/// Moves the window that it is in, and tells when it has been let go.
struct WindowHandle: NSViewRepresentable {
    let dropped: () -> Void

    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ view: Handle, context: Context) { view.dropped = dropped }

    final class Handle: NSView {
        var dropped: () -> Void = {}
        private var grip: (mouse: CGPoint, origin: CGPoint)?

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func mouseDown(with event: NSEvent) {
            grip = window.map { (NSEvent.mouseLocation, $0.frame.origin) }
        }

        override func mouseDragged(with event: NSEvent) {
            guard let grip else { return }
            let mouse = NSEvent.mouseLocation
            window?.setFrameOrigin(CGPoint(x: grip.origin.x + mouse.x - grip.mouse.x, y: grip.origin.y + mouse.y - grip.mouse.y))
        }

        override func mouseUp(with event: NSEvent) {
            if window?.frame.origin != grip?.origin { dropped() }
            grip = nil
        }
    }
}
