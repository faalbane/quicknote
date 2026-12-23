import Foundation
import Testing
@testable import QuickNote

/// "Café" as an editor that still uses Latin-1 writes it.
private let latin1 = Data([0x43, 0x61, 0x66, 0xE9])

@Suite struct ReadingTests {
    let scratch = Scratch()

    @Test func noFileIsANewNoteAndCreatesNothing() {
        var file = scratch.file()
        #expect(file.read() == .unchanged)
        #expect(scratch.names().isEmpty)
    }

    @Test(arguments: [
        Data("Milk, jalapeños".utf8),
        Data([0xEF, 0xBB, 0xBF]) + Data("Milk, jalapeños".utf8),
        "Milk, jalapeños".data(using: .utf16)!,
        Data([0xFE, 0xFF]) + "Milk, jalapeños".data(using: .utf16BigEndian)!,
    ])
    func readsUTF8AndMarkedUTF16(data: Data) throws {
        try scratch.put(data)
        var file = scratch.file()
        #expect(file.read() == .text("Milk, jalapeños"))
        #expect(file.read() == .unchanged)
        #expect(try scratch.data() == data)
    }

    @Test func aFileThatCannotBeDecodedIsLeftAloneAndCopied() throws {
        try scratch.put(latin1)
        var file = scratch.file()

        guard case .unreadable(_, let copy) = file.read() else { Issue.record("read it"); return }
        #expect(copy?.lastPathComponent == "note (could not be read 2026-12-23 at 09.15.00).txt")
        #expect(try scratch.data() == latin1)
        #expect(try Data(contentsOf: #require(copy)) == latin1)

        #expect(throws: (any Error).self) { try file.write("x") }
        #expect(try scratch.data() == latin1)
    }

    @Test func oneCopyIsEnoughHoweverOftenItIsOpened() throws {
        try scratch.put(latin1)
        var file = scratch.file()
        let first = file.read()
        scratch.now += 60
        #expect(file.read() == first)
        var afterRelaunch = scratch.file()
        #expect(afterRelaunch.read() == first)
        #expect(scratch.names().count == 2)
    }

    @Test func aFileWithoutPermissionIsNeverReplaced() throws {
        try scratch.put("secret")
        try scratch.allowReadingNote(false)
        var file = scratch.file()

        guard case .unreadable(let reason, let copy) = file.read() else { Issue.record("read it"); return }
        #expect(reason.contains("permission") && copy == nil)
        #expect(throws: (any Error).self) { try file.write("x") }

        try scratch.allowReadingNote(true)
        #expect(try scratch.text() == "secret")
        #expect(file.read() == .text("secret"))
    }

    @Test func somethingElseInItsPlaceIsNeverReplaced() throws {
        try scratch.put("inside", in: "note.txt/file")
        var file = scratch.file()
        guard case .unreadable = file.read() else { Issue.record("read a folder"); return }
        #expect(throws: (any Error).self) { try file.write("x") }
        #expect(try scratch.text("note.txt/file") == "inside")
    }

    @Test func settingAsideMakesRoomForANewNote() throws {
        try scratch.put(latin1)
        var file = scratch.file()
        _ = file.read()

        try file.setAside()
        #expect(scratch.names() == ["note (could not be read 2026-12-23 at 09.15.00).txt"])
        #expect(try scratch.data(scratch.names()[0]) == latin1)

        try file.write("new")
        #expect(try scratch.text() == "new")
    }

    @Test func settingAsideWorksWithoutPermissionToRead() throws {
        try scratch.put("secret")
        try scratch.allowReadingNote(false)
        var file = scratch.file()
        _ = file.read()
        try file.setAside()
        try file.write("new")

        let aside = try #require(scratch.names().first { $0.contains("could not be read") })
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: scratch.folder.appendingPathComponent(aside).path)
        #expect(try scratch.text(aside) == "secret")
        #expect(try scratch.text() == "new")
    }

    @Test func aRepairedFileIsReadAgain() throws {
        try scratch.put(latin1)
        var file = scratch.file()
        _ = file.read()
        try scratch.put("Café")
        #expect(file.read() == .text("Café"))
        try file.write("Café au lait")
        #expect(try scratch.text() == "Café au lait")
    }

    /// The folder is a link into iCloud Drive, which left a placeholder where the note was.
    @Test func aNoteThatIsOnlyInICloudIsNotANewNote() throws {
        try scratch.put("placeholder", in: "Drive/.note.txt.icloud")
        let link = scratch.folder.appendingPathComponent("QuickNote")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: scratch.folder.appendingPathComponent("Drive"))
        var file = NoteFile(folder: link)
        guard case .unreadable(let reason, let copy) = file.read() else { Issue.record("took it for a new note"); return }
        #expect(reason.contains("iCloud") && copy == nil && !file.isHere)
        #expect(throws: (any Error).self) { try file.write("x") }
        #expect(scratch.names(in: "Drive") == [".note.txt.icloud"])

        try FileManager.default.removeItem(at: scratch.folder.appendingPathComponent("Drive/.note.txt.icloud"))
        try scratch.put("downloaded", in: "Drive/note.txt")
        #expect(file.read() == .text("downloaded"))
    }

    @Test func aFileMovedAwayByHandMakesRoomToo() throws {
        try scratch.put(latin1)
        var file = scratch.file()
        _ = file.read()
        try FileManager.default.removeItem(at: scratch.note)
        #expect(file.read() == .gone)
        try file.write("new")
        #expect(try scratch.text() == "new")
    }
}

@Suite struct WritingTests {
    let scratch = Scratch()

    @Test func createsTheFolder() throws {
        var file = scratch.file()
        try file.write("Hi ñ")
        #expect(try scratch.text() == "Hi ñ")
        #expect(file.read() == .unchanged)
        #expect(scratch.names() == ["note.txt"])
    }

    @Test func aFailedWriteChangesNothingAndCanBeRepeated() throws {
        var file = scratch.file()
        try file.write("one")
        try scratch.allowWriting(false)
        #expect(throws: (any Error).self) { try file.write("two") }
        #expect(try scratch.text() == "one")
        try scratch.allowWriting(true)
        try file.write("two")
        #expect(try scratch.text() == "two")
        #expect(scratch.names() == ["note.txt"])
    }

    @Test func aFileThatVanishedIsWrittenAgain() throws {
        var file = scratch.file()
        try file.write("one")
        try FileManager.default.removeItem(at: scratch.folder)
        #expect(file.read() == .gone)
        #expect(file.read() == .unchanged)
        try file.write("one")
        #expect(try scratch.text() == "one")
    }

    @Test func keepsPermissionsAndWritesThroughALink() throws {
        try scratch.put("one", in: "Synced/real.txt")
        let real = scratch.folder.appendingPathComponent("Synced/real.txt")
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: real.path)
        try FileManager.default.createSymbolicLink(at: scratch.note, withDestinationURL: real)

        var file = scratch.file()
        #expect(file.read() == .text("one"))
        try file.write("two")
        #expect(try scratch.text("Synced/real.txt") == "two")
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: scratch.note.path) == real.path)
        #expect(try FileManager.default.attributesOfItem(atPath: real.path)[.posixPermissions] as? Int == 0o600)
    }

    @Test func aLinkToADiskThatIsNotThereIsNotReplaced() throws {
        try FileManager.default.createDirectory(at: scratch.folder, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: scratch.note.path, withDestinationPath: "/Volumes/None/note.txt")
        var file = scratch.file()
        guard case .unreadable = file.read() else { Issue.record("took it for a new note"); return }
        #expect(throws: (any Error).self) { try file.write("x") }
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: scratch.note.path) == "/Volumes/None/note.txt")
    }
}

@Suite struct OtherVersionTests {
    let scratch = Scratch()
    let kept = "note (other version 2026-12-23 at 09.15.00).txt"

    /// A note that this app has read and that another app has changed since.
    private func changed(to data: Data) throws -> NoteFile {
        try scratch.put("mine")
        var file = scratch.file()
        #expect(file.read() == .text("mine"))
        try scratch.put(data)
        return file
    }

    @Test func aChangeByAnotherAppIsRead() throws {
        var file = try changed(to: Data("theirs".utf8))
        #expect(file.read() == .text("theirs"))
        #expect(file.read() == .unchanged)
    }

    @Test func savingTheSameWordsAgainIsNotAChange() throws {
        var file = try changed(to: Data("mine".utf8))
        #expect(file.read() == .unchanged)
    }

    @Test(arguments: [Data("theirs".utf8), latin1, Data()])
    func itsVersionIsKeptByteForByte(theirs: Data) throws {
        var file = try changed(to: theirs)
        var reported: URL?
        try file.write("mine too") { reported = $0 }
        #expect(try scratch.text() == "mine too")
        #expect(reported?.lastPathComponent == kept)
        #expect(try scratch.data(kept) == theirs)

        reported = nil
        try file.write("mine three") { reported = $0 }
        #expect(reported == nil)
    }

    @Test func nothingIsKeptWhenBothWroteTheSame() throws {
        var file = try changed(to: Data("same".utf8))
        try file.write("same")
        #expect(!scratch.names().contains(kept))
    }

    @Test func twoVersionsInOneSecondGetTwoFiles() throws {
        var file = try changed(to: Data("theirs 1".utf8))
        try file.write("mine 1")
        try scratch.put("theirs 2")
        try file.write("mine 2")
        #expect(try scratch.text(kept) == "theirs 1")
        #expect(try scratch.text("note (other version 2026-12-23 at 09.15.00) 2.txt") == "theirs 2")

        // A tool that keeps putting the same old version back does not fill the folder.
        try scratch.put("theirs 1")
        try file.write("mine 3")
        #expect(scratch.names().filter { $0.contains("other version") }.count == 2)
    }

    @Test func whenItCannotBeKeptItIsNotOverwritten() throws {
        var file = try changed(to: Data("theirs".utf8))
        try scratch.allowWriting(false)
        #expect(throws: (any Error).self) { try file.write("mine too") }
        #expect(try scratch.text() == "theirs")

        try scratch.allowWriting(true)
        try file.write("mine too")
        #expect(try scratch.text(kept) == "theirs")
        #expect(try scratch.text() == "mine too")
    }

    @Test func aNoteThatAppearedAfterLaunchIsKeptToo() throws {
        var file = scratch.file()
        #expect(file.read() == .unchanged)
        try scratch.put("theirs")
        try file.write("mine")
        #expect(try scratch.text(kept) == "theirs")
    }
}

@Suite struct BackupTests {
    let scratch = Scratch()

    @Test func theFirstSaveOfADayKeepsHowTheNoteWas() throws {
        var file = scratch.file()
        try file.write("Wednesday")
        try file.write("Wednesday, later")
        #expect(scratch.names(in: "Backups").isEmpty, "there was nothing to keep yet")

        scratch.now = Scratch.date("2026-12-24 00:00:01")
        try file.write("Thursday")
        try file.write("Thursday, later")
        #expect(scratch.names(in: "Backups") == ["note 2026-12-24.txt"])
        #expect(try scratch.text("Backups/note 2026-12-24.txt") == "Wednesday, later")
    }

    @Test func aRelaunchKeepsTheFirstCopyOfTheDay() throws {
        try scratch.put("morning")
        var file = scratch.file()
        _ = file.read()
        try file.write("noon")
        var afterRelaunch = scratch.file()
        _ = afterRelaunch.read()
        try afterRelaunch.write("evening")
        #expect(try scratch.text("Backups/note 2026-12-23.txt") == "morning")
    }

    @Test func keepsTheNewestFourteenAndNothingElseIsDeleted() throws {
        for day in 1...20 { try scratch.put("old", in: "Backups/note 2026-11-\(day < 10 ? "0" : "")\(day).txt") }
        try scratch.put("mine", in: "Backups/note for later.txt")
        try scratch.put("mine", in: "Backups/note 2026-11-01 copy.txt")
        try scratch.put("today")
        var file = scratch.file()
        _ = file.read()
        try file.write("changed")

        let names = scratch.names(in: "Backups")
        #expect(names.contains("note for later.txt") && names.contains("note 2026-11-01 copy.txt"))
        let dated = names.filter { $0 != "note for later.txt" && $0 != "note 2026-11-01 copy.txt" }
        #expect(dated.count == 14 && dated.first == "note 2026-11-08.txt" && dated.last == "note 2026-12-23.txt")
    }

    @Test func aClockThatWasAheadDoesNotCostTheNewCopy() throws {
        var file = scratch.file()
        try file.write("before")
        for day in 1...14 {
            scratch.now = Scratch.date("2027-05-\(day < 10 ? "0" : "")\(day) 09:00:00")
            try file.write("day \(day)")
        }
        #expect(scratch.names(in: "Backups").count == 14)

        scratch.now = Scratch.date("2026-12-24 09:00:00")
        try file.write("the clock is right again")
        #expect(try scratch.text("Backups/note 2026-12-24.txt") == "day 14")
        #expect(scratch.names(in: "Backups").count == 14 && !scratch.names(in: "Backups").contains("note 2027-05-01.txt"))

        for day in 25...31 {
            scratch.now = Scratch.date("2026-12-\(day) 09:00:00")
            try file.write("day \(day)")
        }
        let names = scratch.names(in: "Backups")
        #expect(names.count == 14 && names.filter { $0.contains("2026-12") }.count == 8, "only those from the future went")
    }

    @Test func anEmptyNoteIsNotWorthACopy() throws {
        try scratch.put("")
        var file = scratch.file()
        _ = file.read()
        try file.write("something")
        #expect(scratch.names(in: "Backups").isEmpty)
    }

    @Test func aBackupThatFailsDoesNotStopTheSave() throws {
        try scratch.put("in the way", in: "Backups")
        try scratch.put("before")
        var file = scratch.file()
        _ = file.read()
        try file.write("after")
        #expect(try scratch.text() == "after")
        #expect(try scratch.text("Backups") == "in the way")

        // The next save tries again.
        try FileManager.default.removeItem(at: scratch.folder.appendingPathComponent("Backups"))
        try file.write("after that")
        #expect(try scratch.text("Backups/note 2026-12-23.txt") == "after")
    }
}
