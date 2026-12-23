import AppKit
import Testing
@testable import QuickNote

@MainActor @Suite struct NoteWindowTests {
    let scratch = Scratch()
    let defaults = MemoryDefaults()

    @Test func aMessageDoesNotMakeTheNoteGrow() throws {
        try scratch.put("one")
        let note = Note(file: scratch.file())
        let button = FloatingPanel(name: "button", size: FloatingButton.size, corner: .bottomLeft, defaults: defaults)
        let panel = NoteWindow(note: note, preferences: Preferences(defaults: defaults), button: button) { NSMenu() }.panel
        panel.layoutIfNeeded()

        try scratch.put(Data([0x43, 0xE9]))
        note.refresh()
        #expect(note.state.isUnreadable)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
        panel.layoutIfNeeded()
        #expect(panel.frame.size == NotePlacement.usualSize)
    }

    @Test func aNoteThatCannotBeSavedDoesNotHideUnseen() throws {
        try scratch.put("one")
        let app = NoteApp(folder: scratch.folder, defaults: defaults), window = app.window
        window.makeUnnoticeable()
        window.show()
        app.note.edit("one two")
        try scratch.allowWriting(false)
        window.hide()
        #expect(window.isOpen && app.note.state.problem != nil)
        window.hide()
        #expect(!window.isOpen && app.note.hasUnsavedText, "the second time, they have seen it")
    }

    @Test func escapeCloseAndHideMeanTheNote() {
        let panel = NotePanel()
        var dismissed = 0
        panel.dismiss = { dismissed += 1 }
        panel.cancelOperation(nil)
        panel.performClose(nil)
        panel.hide(nil)
        #expect(dismissed == 3 && panel.canBecomeKey)
    }

    @Test func theDemoStaysAwayFromTheRealNote() {
        let app = Demo.makeApp()
        #expect(app.note.url.path.hasPrefix(FileManager.default.temporaryDirectory.path))
        #expect(app.note.text == Demo.text && app.note.state == .saved)
        #expect(app.preferences.isPinned && app.preferences.isNoteOpen && app.preferences.wasWelcomed)
    }
}
