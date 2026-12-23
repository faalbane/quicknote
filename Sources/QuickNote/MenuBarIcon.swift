import AppKit

/// The icon in the menu bar. A click shows or hides the note, and a right click opens the menu.
@MainActor
final class MenuBarIcon: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let click: () -> Void
    private let menu: () -> NSMenu

    init(click: @escaping () -> Void, menu: @escaping () -> NSMenu) {
        self.click = click
        self.menu = menu
        super.init()
        guard let button = item.button else { return }
        button.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: NextUp.appName)
        button.toolTip = "Show or hide your note. Right-click for more."
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    static func opensMenu(_ type: NSEvent.EventType, _ modifiers: NSEvent.ModifierFlags) -> Bool {
        type == .rightMouseUp || !modifiers.isDisjoint(with: [.control, .option])
    }

    @objc private func clicked() {
        guard let event = NSApp.currentEvent, Self.opensMenu(event.type, event.modifierFlags) else { return click() }
        // With a menu set, a click opens it in the usual place. Without one, clicks come here again.
        item.menu = menu()
        item.button?.performClick(nil)
        item.menu = nil
    }
}
