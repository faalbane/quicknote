import AppKit

/// The keys that work while the note is open, on top of the ones every app has.
@MainActor
enum MainMenu {
    static func install(preferences: Preferences, settings: @escaping @MainActor () -> Void) {
        NextUpMenu.installMainMenu(settings: settings)
        guard let menu = NSApp.mainMenu else { return }
        menu.items.first { $0.submenu?.title == "Edit" }?.submenu?.items += [
            .separator(),
            find("Find…", .showFindInterface, "f"),
            find("Find Next", .nextMatch, "g"),
            find("Find Previous", .previousMatch, "G"),
        ]
        // Plus is on the same key as equals, and people press it without Shift.
        let equals = ActionItem("Bigger Text", key: "=") { preferences.changeTextSize(by: 1) }
        equals.isHidden = true
        equals.allowsKeyEquivalentWhenHidden = true
        let view = NSMenuItem()
        view.submenu = NSMenu(title: "View")
        view.submenu?.items = [
            ActionItem("Bigger Text", key: "+") { preferences.changeTextSize(by: 1) }, equals,
            ActionItem("Smaller Text", key: "-") { preferences.changeTextSize(by: -1) },
            ActionItem("Usual Text Size", key: "0") { preferences.resetTextSize() },
        ]
        menu.insertItem(view, at: menu.items.count - 1)
    }

    private static func find(_ title: String, _ action: NSTextFinder.Action, _ key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(NSResponder.performTextFinderAction), keyEquivalent: key)
        item.tag = action.rawValue
        return item
    }
}
