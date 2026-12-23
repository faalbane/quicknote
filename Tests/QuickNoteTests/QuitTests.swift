import AppKit
import Testing
@testable import QuickNote

/// The last chance before words are lost.
@MainActor @Suite struct QuitTests {
    let scratch = Scratch()
    let app: NoteApp

    init() throws {
        try scratch.put("one")
        app = NoteApp(folder: scratch.folder, defaults: MemoryDefaults())
        app.window.makeUnnoticeable()
    }

    /// Whether QuickNote quits, and what is on the clipboard then. No answer means that nobody should be asked.
    private func quit(_ answer: QuitQuestion.Answer? = nil) -> (quits: Bool, clipboard: String?) {
        let clipboard = NSPasteboard.withUniqueName()
        defer { clipboard.releaseGlobally() }
        clipboard.setString("before", forType: .string)
        let quits = app.mayQuit(clipboard: clipboard) { reason in
            #expect(answer != nil && reason.contains("permission"))
            return answer ?? .cancel
        }
        return (quits, clipboard.string(forType: .string))
    }

    private func typeWhatCannotBeSaved() throws {
        app.note.edit("one two")
        try scratch.allowWriting(false)
    }

    @Test func savesWhatWasJustTypedAndAsksNothing() throws {
        app.note.edit("one two")
        #expect(quit().quits)
        #expect(try scratch.text() == "one two")
    }

    @Test func cancelShowsTheNoteAndKeepsTheWords() throws {
        try typeWhatCannotBeSaved()
        let (quits, clipboard) = quit(.cancel)
        #expect(!quits && clipboard == "before")
        #expect(app.window.isOpen && app.note.text == "one two" && app.note.hasUnsavedText)
        app.window.hide()
    }

    @Test func copyAndQuitPutsTheWordsOnTheClipboard() throws {
        try typeWhatCannotBeSaved()
        let (quits, clipboard) = quit(.copyAndQuit)
        #expect(quits && clipboard == "one two")
    }

    @Test func quitAnywayTouchesNothing() throws {
        try typeWhatCannotBeSaved()
        let (quits, clipboard) = quit(.quit)
        #expect(quits && clipboard == "before")
        #expect(try scratch.text() == "one")
    }

    @Test(arguments: NoteTests.ruins)
    func wordsThatAnotherAppRemovedWhileTheNoteWasHiddenAreKept(ruin: Data) throws {
        try scratch.put(ruin)
        #expect(quit().quits)
        #expect(scratch.names().contains { $0.hasPrefix("note (earlier version ") })
    }

    @Test func asksWhenThoseWordsHaveNowhereToGo() throws {
        try scratch.put("")
        try scratch.allowWriting(false)
        #expect(!quit(.cancel).quits && app.note.text == "one")
        app.window.hide()
    }

    @Test func aDeletedNoteStaysDeleted() throws {
        try FileManager.default.removeItem(at: scratch.note)
        #expect(quit().quits)
        #expect(scratch.names().isEmpty)
    }
}
