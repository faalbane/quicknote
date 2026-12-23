import AppKit
import Combine
import SwiftUI

/// Shows and hides the note, and keeps all of it on screen.
@MainActor
final class NoteWindow: NSObject, ObservableObject, NSWindowDelegate {
    @Published private(set) var isOpen = false

    let panel = NotePanel()
    private let note: Note
    private let preferences: Preferences
    private let button: FloatingPanel
    private let editor: NoteEditor
    /// In seconds since the Mac started, because the date can be set back.
    private var lostKeyboard = -TimeInterval.infinity
    private var unpinning: AnyCancellable?

    /// - Parameters:
    ///   - button: the note opens above it, until somebody moves the note.
    ///   - menu: what the … button opens.
    init(note: Note, preferences: Preferences, button: FloatingPanel, menu: @escaping @MainActor () -> NSMenu) {
        self.note = note
        self.preferences = preferences
        self.button = button
        editor = NoteEditor(note: note, preferences: preferences)
        super.init()
        panel.delegate = self
        panel.dismiss = { [weak self] in self?.hide() }
        panel.contentView = FirstClickView(rootView: NoteView(
            note: note, preferences: preferences, editor: editor,
            openMenu: { [weak self] in menu().popUp(positioning: nil, at: $0, in: self?.panel.contentView) },
            hide: { [weak self] in self?.hide() },
            dropped: { [weak self] in self?.settle() }
        ))
        // Unpinned in Settings: the person has already clicked somewhere else.
        unpinning = preferences.$isPinned.sink { [weak self] isPinned in
            if !isPinned, self?.panel.isKeyWindow == false { self?.hide() }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(place), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func show(takingKeyboard: Bool = true) {
        note.refresh()
        place()
        isOpen = true
        preferences.isNoteOpen = true
        guard takingKeyboard else { return panel.orderFrontRegardless() }
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(editor.textView)
    }

    func hide() {
        guard isOpen else { return }
        let before = note.state
        note.save()
        // The first time that saving fails, somebody has to see it.
        if case .notSaved = note.state, note.state != before { return }
        isOpen = false
        preferences.isNoteOpen = false
        panel.orderOut(nil)
        Focus.giveBack()
    }

    /// For a click on the menu bar icon or the floating button.
    func toggle() {
        if isOpen {
            hide()
        } else if ProcessInfo.processInfo.systemUptime - lostKeyboard > 0.3 {
            // Otherwise this same click has just hidden the note, by taking the keyboard from it.
            show()
        }
    }

    /// For the shortcut, which is about typing: an open note that does not have the keyboard gets it.
    func toggleTyping() {
        if panel.isKeyWindow { hide() } else { show() }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        note.refresh()
    }

    func windowDidResignKey(_ notification: Notification) {
        guard isOpen, !preferences.isPinned else { return }
        lostKeyboard = ProcessInfo.processInfo.systemUptime
        hide()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        settle()
    }

    @objc private func place() {
        let areas = NSScreen.screens.map(\.visibleFrame)
        let frame = preferences.noteFrame ?? NotePlacement.first(above: button.frame, among: areas)
        panel.setFrame(NotePlacement.fit(frame, among: areas), display: true)
    }

    /// Remembers where the note was put, and brings back what went over an edge or under the Dock.
    private func settle() {
        let frame = NotePlacement.fit(panel.frame, among: NSScreen.screens.map(\.visibleFrame))
        preferences.noteFrame = frame
        panel.setFrame(frame, display: true, animate: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }
}

/// The buttons of a pinned note react to the first click, also while another app is in front.
private final class FirstClickView<Content: View>: NSHostingView<Content> {
    required init(rootView: Content) {
        super.init(rootView: rootView)
        // The person decides how big the note is. A message in it must not make the window grow.
        sizingOptions = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
