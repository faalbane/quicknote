import AppKit

@MainActor
enum Finder {
    /// Selects the file. A note that has never been saved has none yet, and then this shows its folder.
    static func show(_ file: URL) {
        let folder = file.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([FileManager.default.fileExists(atPath: file.path) ? file : folder])
    }
}
