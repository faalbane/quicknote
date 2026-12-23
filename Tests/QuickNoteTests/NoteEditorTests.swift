import AppKit
import Testing
@testable import QuickNote

@MainActor @Suite struct NoteEditorTests {
    let scratch = Scratch()
    let note: Note
    let preferences = Preferences(defaults: MemoryDefaults())
    let editor: NoteEditor
    private var text: NoteTextView { editor.textView }

    init() throws {
        try scratch.put("one two")
        note = Note(file: scratch.file())
        editor = NoteEditor(note: note, preferences: preferences)
    }

    private func type(_ words: String) { text.insertText(words, replacementRange: text.selectedRange()) }

    @Test func startsWithTheNoteAndTheCursorAtTheEnd() {
        #expect(text.string == "one two")
        #expect(text.selectedRange() == NSRange(location: 7, length: 0))
    }

    @Test func whatIsTypedReachesTheNote() {
        type(" three")
        #expect(note.text == "one two three" && note.hasUnsavedText)
    }

    @Test func savingAndAnUnchangedFileLeaveTheCursorAlone() throws {
        text.setSelectedRange(NSRange(location: 3, length: 0))
        type("!")
        note.save()
        try scratch.put(Data([0xEF, 0xBB, 0xBF]) + Data("one! two".utf8))
        note.refresh()
        #expect(text.string == "one! two" && text.selectedRange() == NSRange(location: 4, length: 0))
        #expect(editor.undoManager(for: text)?.canUndo == true)
    }

    @Test func newWordsFromTheFileKeepTheCursorNearby() throws {
        text.setSelectedRange(NSRange(location: 5, length: 0))
        try scratch.put("one two three")
        note.refresh()
        #expect(text.string == "one two three" && text.selectedRange().location == 5)

        try scratch.put("one")
        note.refresh()
        #expect(text.selectedRange().location == 3)
        #expect(!note.hasUnsavedText, "what comes from the file is not an edit")
    }

    @Test func whatWasUndoneCanBeRedone() {
        type(" three")
        editor.undoManager(for: text)?.undo()
        #expect(text.string == "one two" && note.text == "one two")
        editor.undoManager(for: text)?.redo()
        #expect(text.string == "one two three" && note.text == "one two three")
    }

    /// Undoing an edit of words that are gone used to throw an exception.
    @Test func undoEndsWhereTheFileBegan() throws {
        type(" and much more than before")
        note.save()
        try scratch.put("x")
        note.refresh()
        #expect(editor.undoManager(for: text)?.canUndo == false)
        editor.undoManager(for: text)?.undo()
        #expect(text.string == "x")
    }

    @Test func everythingHasTheChosenSizeAlsoWhatUndoBringsBack() {
        text.setSelectedRange(NSRange(location: 3, length: 4))
        type("")
        preferences.changeTextSize(by: 6)
        editor.undoManager(for: text)?.undo()
        #expect(text.string == "one two")
        var sizes: Set<CGFloat> = []
        text.textStorage?.enumerateAttribute(.font, in: NSRange(location: 0, length: 7)) { font, _, _ in sizes.insert((font as? NSFont)?.pointSize ?? 0) }
        #expect(sizes == [20])
    }

    /// Styling all of a long note again took seconds.
    @Test func undoAndRedoLeaveTheRestOfTheNoteAlone() {
        let mark = NSAttributedString.Key("mark")
        text.textStorage?.addAttribute(mark, value: true, range: NSRange(location: 0, length: 3))
        type(" three")
        editor.undoManager(for: text)?.undo()
        editor.undoManager(for: text)?.redo()
        #expect(text.string == "one two three")
        #expect(text.textStorage?.attribute(mark, at: 0, effectiveRange: nil) != nil)
    }

    @Test func pastesWordsOnly() throws {
        let clipboard = NSPasteboard.withUniqueName()
        defer { clipboard.releaseGlobally() }
        clipboard.clearContents()
        clipboard.writeObjects([NSAttributedString(string: " bold", attributes: [.font: NSFont.boldSystemFont(ofSize: 40), .link: "https://example.com"])])
        #expect(text.readSelection(from: clipboard))
        #expect(note.text == "one two bold")
        let attributes = text.textStorage?.attributes(at: 9, effectiveRange: nil)
        #expect((attributes?[.font] as? NSFont)?.pointSize == 14 && attributes?[.link] == nil)
    }

    @Test func nobodyTypesIntoANoteThatCannotBeRead() throws {
        #expect(text.isEditable)
        try scratch.put(Data([0x43, 0xE9]))
        note.refresh()
        #expect(!text.isEditable)
        note.setFileAside()
        #expect(text.isEditable)
    }

    @Test func leavesQuotesAndDashesAlone() {
        #expect(!text.isAutomaticQuoteSubstitutionEnabled && !text.isAutomaticDashSubstitutionEnabled && !text.isAutomaticTextReplacementEnabled)
        #expect(text.isContinuousSpellCheckingEnabled && text.usesFindBar)
    }
}
