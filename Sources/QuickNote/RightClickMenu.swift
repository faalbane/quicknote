import AppKit
import SwiftUI

/// Opens an AppKit menu on a right click or a Control-click. Other clicks go to the view below.
struct RightClickMenu: NSViewRepresentable {
    let menu: @MainActor () -> NSMenu

    func makeNSView(context: Context) -> Area { Area(menu) }
    func updateNSView(_ view: Area, context: Context) {}

    final class Area: NSView {
        private let makeMenu: @MainActor () -> NSMenu

        init(_ menu: @escaping @MainActor () -> NSMenu) {
            makeMenu = menu
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init(coder: NSCoder) { fatalError("not used") }

        override func hitTest(_ point: NSPoint) -> NSView? {
            guard let event = NSApp.currentEvent else { return nil }
            let isForMenu = event.type == .rightMouseDown || event.type == .leftMouseDown && event.modifierFlags.contains(.control)
            return isForMenu ? super.hitTest(point) : nil
        }

        override func menu(for event: NSEvent) -> NSMenu? { makeMenu() }
    }
}
