import Foundation

/// The note on disk. No words are ever thrown away: a file that cannot be read stays where it is, and
/// what another app wrote is copied before anything is written over it.
struct NoteFile {
    enum Reading: Equatable {
        /// The same as when it was last read or written.
        case unchanged
        case text(String)
        /// There was a file, and now there is none.
        case gone
        /// Nothing is written over it, until `setAside`.
        case unreadable(reason: String, copy: URL?)

        /// The file is there, but no words are in it any more.
        var hasLostItsWords: Bool {
            switch self {
            case .text(let text): text.isEmpty
            case .unreadable: true
            case .unchanged, .gone: false
            }
        }
    }

    struct WouldOverwrite: LocalizedError {
        let errorDescription: String? = "QuickNote does not write over a file that it cannot read."
    }

    struct OnlyInCloud: LocalizedError {
        let errorDescription: String? = "It is still in iCloud Drive. Download it in Finder, then open the note again."
    }

    let folder: URL
    let url: URL
    private(set) var backups: Backups
    private let now: () -> Date
    /// What the file held when it was last read or written. Nil when there was none.
    private var known: Data?
    private var isUnreadable = false

    init(folder: URL, now: @escaping () -> Date = Date.init) {
        self.folder = folder
        self.now = now
        url = folder.appendingPathComponent("note.txt")
        backups = Backups(folder: folder.appendingPathComponent("Backups", isDirectory: true))
    }

    /// Also true for a link that leads nowhere, and not for a note that is only in iCloud.
    var isHere: Bool { (try? FileManager.default.attributesOfItem(atPath: url.path)) != nil }

    mutating func read() -> Reading {
        let data: Data?
        do {
            data = try contents()
        } catch {
            isUnreadable = true
            return .unreadable(reason: error.localizedDescription, copy: nil)
        }
        guard data != known || isUnreadable else { return .unchanged }
        known = data
        let text = data.flatMap(Self.decode)
        isUnreadable = data != nil && text == nil
        if isUnreadable { return .unreadable(reason: "It is not plain text in UTF-8 or UTF-16.", copy: try? keep(as: Self.unreadable)) }
        return text.map(Reading.text) ?? .gone
    }

    /// Tells `kept` where another app's version went, if that app has changed the file in the meantime.
    mutating func write(_ text: String, kept: (URL) -> Void = { _ in }) throws {
        guard !isUnreadable else { throw WouldOverwrite() }
        let data = Data(text.utf8)
        let onDisk = try contents()
        if onDisk != nil, onDisk != known, onDisk != data {
            try kept(keep(as: "other version"))
            known = onDisk
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        backups.add(onDisk, on: FileDate.day(now()))
        // Unlike Data, String marks the file as UTF-8, so that TextEdit saves it that way too.
        try text.write(to: target, atomically: true, encoding: .utf8)
        known = data
    }

    /// Puts words that are only on screen into a file of their own.
    func keep(_ words: String) throws -> URL {
        let data = Data(words.utf8)
        let place = place(for: "earlier version") { (try? Data(contentsOf: $0)) == data }
        if !place.isCopy { try words.write(to: place.url, atomically: true, encoding: .utf8) }
        return place.url
    }

    /// Moves a file that cannot be read out of the way of a new note. It takes the place of its copy.
    mutating func setAside() throws {
        let place = place(for: Self.unreadable, isCopy: hasSameContents)
        if place.isCopy { try FileManager.default.removeItem(at: place.url) }
        try FileManager.default.moveItem(at: url, to: place.url)
        forget()
    }

    /// From here on, whatever is on disk is another app's version. The next `write` keeps a copy of it.
    mutating func forget() {
        known = nil
        isUnreadable = false
    }

    private static let unreadable = "could not be read"

    /// UTF-8, or UTF-16 that says so with a byte order mark. A crash can leave a file full of zeros, and those
    /// would pass for text.
    private static func decode(_ data: Data) -> String? {
        guard data.isEmpty || data.contains(where: { $0 != 0 }) else { return nil }
        if let text = String(data: data, encoding: .utf8) { return text }
        let isMarked = data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])
        return isMarked ? String(data: data, encoding: .utf16) : nil
    }

    /// Nil when there is no file. A link to a disk that is not connected is not a missing note, and neither is
    /// one that macOS 13 keeps only in iCloud.
    private func contents() throws -> Data? {
        do {
            return try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            if isOnlyInCloud { throw OnlyInCloud() }
            if isHere { throw error }
            return nil
        }
    }

    /// Before macOS 14, iCloud Drive left this hidden file behind when it made room on the disk.
    private var isOnlyInCloud: Bool {
        FileManager.default.fileExists(atPath: folder.appendingPathComponent(".note.txt.icloud").path)
    }

    /// Some people link the note to a folder that a sync tool watches. Writing atomically would
    /// replace the link.
    private var target: URL { url.resolvingSymlinksInPath() }

    private func keep(as reason: String) throws -> URL {
        let place = place(for: reason, isCopy: hasSameContents)
        if !place.isCopy { try FileManager.default.copyItem(at: target, to: place.url) }
        return place.url
    }

    private func hasSameContents(as copy: URL) -> Bool {
        FileManager.default.contentsEqual(atPath: target.path, andPath: copy.path)
    }

    /// Where a copy goes: one that is already there, because one of the same words is enough, or else a
    /// name that is still free.
    private func place(for reason: String, isCopy: (URL) -> Bool) -> (url: URL, isCopy: Bool) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where name.hasPrefix("note (\(reason) ") {
            let copy = folder.appendingPathComponent(name)
            if isCopy(copy) { return (copy, true) }
        }
        let first = "note (\(reason) \(FileDate.moment(now())))"
        var name = first
        var number = 1
        while names.contains("\(name).txt") {
            number += 1
            name = "\(first) \(number)"
        }
        return (folder.appendingPathComponent("\(name).txt"), false)
    }
}
