import AppKit

/// The menu of the menu bar icon, of the floating button and of the note's … button.
@MainActor
struct NoteMenu {
    let note: Note
    let window: NoteWindow
    let button: FloatingPanel
    let settings: @MainActor () -> Void

    func make() -> NSMenu {
        let copy = ActionItem("Copy all") { note.copyAll() }
        copy.isEnabled = !note.isEmpty
        let earlier = ActionItem("Earlier versions") { NSWorkspace.shared.open(note.backups.folder) }
        earlier.isEnabled = !note.backups.isEmpty
        earlier.toolTip = "How the note was at the start of each day that you changed it"
        let floating = ActionItem("Show floating button") { button.isShown.toggle() }
        floating.state = button.isShown ? .on : .off

        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.items = [
            ActionItem(window.isOpen ? "Hide note" : "Show note") { window.isOpen ? window.hide() : window.show() },
            copy, earlier,
            ActionItem("Show in Finder") {
                note.save()
                Finder.show(note.url)
            },
            floating, .separator(),
        ] + NextUpMenu.closingItems(settings: settings)
        return menu
    }
}
