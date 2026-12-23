import AppKit
@testable import QuickNote

/// A folder that goes away with the test, and a clock that the test sets.
final class Scratch {
    let folder: URL
    var now = Scratch.date("2026-12-23 09:15:00")

    init() {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("QuickNoteTests-\(UUID().uuidString)", isDirectory: true)
    }

    deinit {
        try? allowWriting(true)
        try? FileManager.default.removeItem(at: folder)
    }

    var note: URL { folder.appendingPathComponent("note.txt") }

    func file() -> NoteFile { NoteFile(folder: folder, now: { [unowned self] in now }) }

    func put(_ data: Data, in name: String = "note.txt") throws {
        let url = folder.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
    }

    func put(_ text: String, in name: String = "note.txt") throws { try put(Data(text.utf8), in: name) }

    func data(_ name: String = "note.txt") throws -> Data { try Data(contentsOf: folder.appendingPathComponent(name)) }

    func text(_ name: String = "note.txt") throws -> String { try String(decoding: data(name), as: UTF8.self) }

    func names(in name: String = "") -> [String] {
        let all = try? FileManager.default.contentsOfDirectory(atPath: folder.appendingPathComponent(name).path)
        return (all ?? []).sorted()
    }

    func allowWriting(_ allowed: Bool) throws {
        try FileManager.default.setAttributes([.posixPermissions: allowed ? 0o755 : 0o555], ofItemAtPath: folder.path)
    }

    func allowReadingNote(_ allowed: Bool) throws {
        try FileManager.default.setAttributes([.posixPermissions: allowed ? 0o644 : 0o000], ofItemAtPath: note.path)
    }

    static func date(_ text: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: text)!
    }
}

extension NoteWindow {
    /// Opening it then neither shows anything nor takes the keyboard from whoever runs the tests.
    func makeUnnoticeable() {
        panel.alphaValue = 0
        panel.styleMask.remove(.nonactivatingPanel)
    }
}
