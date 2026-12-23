import AppKit

/// The window of the note. It takes the keyboard while the app the person was in stays the active one,
/// so hiding it gives the keyboard straight back.
final class NotePanel: NSPanel {
    var dismiss: () -> Void = {}

    init() {
        super.init(contentRect: CGRect(origin: .zero, size: NotePlacement.usualSize), styleMask: [.borderless, .resizable, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        title = NextUp.appName
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        minSize = NotePlacement.smallestSize
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        canHide = false
        isReleasedWhenClosed = false
        allowsToolTipsWhenApplicationIsInactive = true
    }

    /// Without a title bar, macOS would say no.
    override var canBecomeKey: Bool { true }

    // Escape, Command-W and Command-H mean the note, not the rest of the app.
    override func cancelOperation(_ sender: Any?) { dismiss() }
    override func performClose(_ sender: Any?) { dismiss() }
    @objc func hide(_ sender: Any?) { dismiss() }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        item.action == #selector(performClose) || super.validateUserInterfaceItem(item)
    }
}
