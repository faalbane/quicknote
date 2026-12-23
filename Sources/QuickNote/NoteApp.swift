import AppKit

/// The parts of QuickNote, and how they work together.
@MainActor
final class NoteApp {
    let note: Note
    let preferences: Preferences
    let button: FloatingPanel
    private(set) lazy var window: NoteWindow = .init(note: note, preferences: preferences, button: button) { [unowned self] in menu.make() }
    private(set) lazy var shortcut: OpenShortcut = .init(defaults: defaults) { [unowned self] in window.toggleTyping() }
    private lazy var menu: NoteMenu = .init(note: note, window: window, button: button) { [unowned self] in showSettings() }
    private lazy var settings: HostWindow = makeSettings()
    private lazy var welcome: HostWindow = makeWelcome()
    private var menuBarIcon: MenuBarIcon?
    private let defaults: UserDefaults

    init(folder: URL, defaults: UserDefaults) {
        self.defaults = defaults
        note = Note(file: NoteFile(folder: folder))
        preferences = Preferences(defaults: defaults)
        button = FloatingPanel(name: "button", size: FloatingButton.size, corner: .bottomLeft,
                               oldHome: OldVersion.buttonPosition(in: folder, defaults: defaults), defaults: defaults)
    }

    /// - Parameter byHand: somebody opened QuickNote and wants to write. At login it stays out of the way.
    func start(byHand: Bool) {
        MainMenu.install(preferences: preferences) { [unowned self] in showSettings() }
        menuBarIcon = MenuBarIcon(click: { [unowned self] in window.toggle() }, menu: { [unowned self] in menu.make() })
        button.showsOverFullScreenApps = false
        button.canHide = false
        button.setContent(FloatingButton(note: note, window: window, shortcut: shortcut)
            .dragsPanel(button) { [unowned self] in window.toggle() }
            .overlay(RightClickMenu { [unowned self] in menu.make() }))
        button.showIfWanted()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(macWillSleep), name: NSWorkspace.willSleepNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(windowWillClose), name: NSWindow.willCloseNotification, object: nil)
        if !preferences.wasWelcomed {
            showWelcome()
        } else if byHand {
            window.show()
        } else if preferences.isPinned, preferences.isNoteOpen {
            window.show(takingKeyboard: false)
        }
    }

    func showSettings() { settings.show() }

    func showWelcome() {
        preferences.wasWelcomed = true
        welcome.show()
    }

    func makeSettings() -> HostWindow {
        HostWindow(title: "QuickNote settings") {
            SettingsView(preferences: preferences, shortcut: shortcut, button: button, note: note.url)
        }
    }

    func makeWelcome() -> HostWindow {
        HostWindow(title: "Welcome to QuickNote") {
            Welcome(shortcut: shortcut) { [unowned self] in
                window.show()
                welcome.close()
            }
        }
    }

    /// Asks first when words would be lost.
    func mayQuit(clipboard: NSPasteboard = .general, ask: @MainActor (String) -> QuitQuestion.Answer = QuitQuestion.ask) -> Bool {
        // Another app may have emptied or damaged the file since the note was last open. A deleted one stays deleted.
        if note.hasFile { note.refresh() } else { note.save() }
        guard case .notSaved(let reason) = note.state else { return true }
        switch ask(reason) {
        case .quit:
            return true
        case .copyAndQuit:
            note.copyAll(to: clipboard)
            return true
        case .cancel:
            window.show()
            return false
        }
    }

    @objc private func macWillSleep() { note.save() }

    /// Closing Settings goes back to the app before it. The welcome window closes with the note already open
    /// and ready to type in, and that has to stay.
    @objc private func windowWillClose(_ notification: Notification) {
        guard (notification.object as? NSWindow)?.isKeyWindow == true else { return }
        Task { Focus.giveBack() }
    }
}
