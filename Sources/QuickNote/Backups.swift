import Foundation

/// A copy of how the note was at the start of every day on which it was changed.
struct Backups {
    private static let count = 14
    let folder: URL
    private var lastDay: String?

    init(folder: URL) { self.folder = folder }

    var isEmpty: Bool { names.isEmpty }

    /// Call it before every save. Only the first one of a day needs a copy.
    mutating func add(_ note: Data?, on day: String) {
        guard day != lastDay else { return }
        do {
            if let note, !note.isEmpty { try write(note, to: folder.appendingPathComponent("note \(day).txt")) }
            lastDay = day
        } catch {
            // Saving what somebody just wrote matters more. The next save tries again.
        }
    }

    private func write(_ note: Data, to copy: URL) throws {
        guard !FileManager.default.fileExists(atPath: copy.path) else { return }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try note.write(to: copy, options: .atomic)
        // The new copy always stays. After a clock that was ahead, it is not the last one by name, and those
        // from the future go first.
        let names = names, new = copy.lastPathComponent
        let others = names.filter { $0 > new } + names.filter { $0 < new }
        for name in others.dropLast(Self.count - 1) { try FileManager.default.removeItem(at: folder.appendingPathComponent(name)) }
    }

    /// Oldest first. People may put files of their own in the folder, and those are not ours to delete.
    private var names: [String] {
        let all = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return all.filter { $0.wholeMatch(of: /note \d{4}-\d{2}-\d{2}\.txt/) != nil }.sorted()
    }
}
