import Foundation
import Testing
@testable import QuickNote

@MainActor @Suite struct NoteTests {
    let scratch = Scratch()

    /// A file that another app has emptied, damaged or left full of zeros.
    nonisolated static let ruins = [Data(), Data([0x43, 0xE9]), Data(count: 64)]

    /// A note that has "one" on disk.
    private func note() throws -> Note {
        try scratch.put("one")
        return Note(file: scratch.file())
    }

    @Test func startsWithWhatIsInTheFile() throws {
        let note = try note()
        #expect(note.text == "one" && !note.isEmpty && note.state == .saved)
        #expect(Note(file: NoteFile(folder: scratch.folder.appendingPathComponent("none"))).isEmpty)
    }

    @Test func savesSoonAfterTheLastKey() async throws {
        let note = try note()
        note.edit("one two")
        #expect(note.state == .saving && note.hasUnsavedText)
        #expect(try scratch.text() == "one")
        await note.nextSave?.value
        #expect(try scratch.text() == "one two")
        #expect(note.state == .saved && !note.hasUnsavedText)
    }

    @Test func typingWithoutAPauseIsSavedToo() {
        #expect(Note.delay(unsavedFor: .zero) == .milliseconds(300))
        #expect(Note.delay(unsavedFor: .milliseconds(1700)) == .milliseconds(300))
        #expect(Note.delay(unsavedFor: .milliseconds(1900)) == .milliseconds(100))
        #expect(Note.delay(unsavedFor: .seconds(2)) == .zero)
    }

    @Test func savesAtOnceWhenAskedAndLeavesTheEditorAlone() throws {
        let note = try note()
        let revision = note.revision
        note.edit("one two")
        note.save()
        #expect(try scratch.text() == "one two")
        #expect(note.state == .saved && note.revision == revision)
    }

    @Test func aFailedSaveIsShownUntilOneWorks() throws {
        let note = try note()
        try scratch.allowWriting(false)
        note.edit("one two")
        note.save()
        guard case .notSaved(let reason) = note.state else { Issue.record("claims it is saved"); return }
        #expect(reason.contains("permission"))

        note.edit("one two three")
        #expect(note.state == .notSaved(reason: reason) && note.hasUnsavedText)
        note.save()
        #expect(note.state == .notSaved(reason: reason))

        try scratch.allowWriting(true)
        note.save()
        #expect(note.state == .saved && !note.hasUnsavedText)
        #expect(try scratch.text() == "one two three")
    }

    @Test func theNextChangeTriesAgain() async throws {
        let note = try note()
        try scratch.allowWriting(false)
        note.edit("one two")
        note.save()
        try scratch.allowWriting(true)
        note.edit("one two three")
        await note.nextSave?.value
        #expect(note.state == .saved)
        #expect(try scratch.text() == "one two three")
    }

    @Test func picksUpWhatAnotherAppWrote() throws {
        let note = try note()
        let revision = note.revision
        try scratch.put("theirs")
        note.refresh()
        #expect(note.text == "theirs" && note.revision == revision + 1)
        #expect(note.state == .saved && note.otherVersion == nil)
    }

    @Test func theSameWordsDoNotDisturbTyping() throws {
        let note = try note()
        let revision = note.revision
        try scratch.put(Data([0xEF, 0xBB, 0xBF]) + Data("one".utf8))
        note.refresh()
        #expect(note.text == "one" && note.revision == revision)
    }

    @Test func unsavedWordsWinAndTheOtherVersionIsKept() throws {
        let note = try note()
        let revision = note.revision
        note.edit("mine")
        try scratch.put("theirs")
        note.refresh()
        #expect(note.text == "mine" && note.revision == revision && note.state == .saved)
        #expect(try scratch.text() == "mine")
        #expect(try Data(contentsOf: #require(note.otherVersion)) == Data("theirs".utf8))
    }

    @Test func aFileThatVanishedIsWrittenAgain() throws {
        let note = try note()
        try FileManager.default.removeItem(at: scratch.note)
        note.refresh()
        #expect(try scratch.text() == "one")
        #expect(note.text == "one" && note.state == .saved)
    }

    @Test func anUnreadableFileIsShownAndSetAsideOnRequest() throws {
        try scratch.put(Data([0x43, 0xE9]))
        let note = Note(file: scratch.file())
        guard case .unreadable(_, let copy) = note.state else { Issue.record("no warning"); return }
        #expect(copy != nil && note.isEmpty && !note.hasUnsavedText)

        note.setFileAside()
        #expect(note.state == .saved && !scratch.names().contains("note.txt"))
        note.edit("new")
        note.save()
        #expect(try scratch.text() == "new")
        #expect(try Data(contentsOf: #require(copy)) == Data([0x43, 0xE9]))
    }

    @Test func wordsOnScreenOutliveAFileThatWentBad() throws {
        let note = try note()
        try scratch.put(Data([0x43, 0xE9]))
        note.refresh()
        guard case .unreadable = note.state else { Issue.record("no warning"); return }
        #expect(note.text == "one")

        note.setFileAside()
        #expect(note.state == .saved)
        #expect(try scratch.text() == "one")
    }

    @Test(arguments: ruins)
    func theLastCopyOfTheWordsGoesToDiskFirst(ruin: Data) throws {
        let kept = "note (earlier version 2026-12-23 at 09.15.00).txt"
        var note: Note? = try note()
        try scratch.put(ruin)
        note?.refresh()
        #expect(note?.earlierVersion?.lastPathComponent == (ruin.isEmpty ? kept : nil), "words that left the screen need a message")
        #expect(note?.isEmpty == ruin.isEmpty && note?.hasUnsavedText == false)

        note = nil
        let afterRelaunch = Note(file: scratch.file())
        #expect(afterRelaunch.isEmpty)
        #expect(try scratch.text(kept) == "one" && scratch.data() == ruin)
    }

    @Test func oneCopyOfTheSameWordsIsEnough() throws {
        let note = try note()
        for _ in 1...3 {
            try scratch.put("")
            note.refresh()
            #expect(note.isEmpty)
            scratch.now += 60
            try scratch.put("one")
            note.refresh()
            #expect(note.text == "one")
        }
        #expect(scratch.names().filter { $0.contains("earlier version") }.count == 1)
    }

    @Test(arguments: ruins)
    func wordsWithoutAPlaceToGoCountAsUnsaved(ruin: Data) throws {
        let note = try note()
        try scratch.put(ruin)
        try scratch.allowWriting(false)
        for _ in 1...2 {
            note.refresh()
            guard case .notSaved = note.state else { Issue.record("claims they are safe"); return }
            #expect(note.text == "one" && note.hasUnsavedText)
        }

        try scratch.allowWriting(true)
        note.save()
        #expect(note.state == .saved)
        #expect(try scratch.text() == "one")
        #expect(try Data(contentsOf: #require(note.otherVersion)) == ruin)
    }

    /// The copy next to the damaged file has been deleted since, and there is no room for another.
    @Test func aDamagedFileThatWasSeenBeforeIsNoDeadEnd() throws {
        let note = try note()
        try scratch.put(Data([0x43, 0xE9]))
        note.refresh()
        for name in scratch.names() where name != "note.txt" { try FileManager.default.removeItem(at: scratch.folder.appendingPathComponent(name)) }
        try scratch.allowWriting(false)
        note.refresh()
        guard case .notSaved = note.state else { Issue.record("claims they are safe"); return }

        try scratch.allowWriting(true)
        note.save()
        #expect(note.state == .saved)
        #expect(try scratch.text() == "one")
    }

    @Test func voiceOverSaysWhatWentWrongOnce() throws {
        var said: [String] = []
        try scratch.put("one")
        let note = Note(file: scratch.file()) { said.append($0) }
        note.edit("one two")
        try scratch.allowWriting(false)
        note.save()
        note.save()
        #expect(said.count == 1 && said[0].hasPrefix("The note could not be saved. ") && said[0].contains("permission"))

        try scratch.allowWriting(true)
        note.save()
        #expect(said.count == 1)
        try scratch.put(Data([0x43, 0xE9]))
        note.refresh()
        #expect(said.count == 2 && said[1].hasPrefix("The note could not be read. It is not plain text"))
    }

    @Test func aRepairedFileIsPickedUp() throws {
        try scratch.put(Data([0x43, 0xE9]))
        let note = Note(file: scratch.file())
        try scratch.put("Cé")
        note.refresh()
        #expect(note.text == "Cé" && note.state == .saved)
    }

    @Test func aFileThatCannotBeMovedSaysWhy() throws {
        try scratch.put(Data([0x43, 0xE9]))
        let note = Note(file: scratch.file())
        try scratch.allowWriting(false)
        note.setFileAside()
        guard case .unreadable(let reason, _) = note.state else { Issue.record("claims it worked"); return }
        #expect(reason.contains("permission"))
        #expect(try scratch.data() == Data([0x43, 0xE9]))
    }
}
