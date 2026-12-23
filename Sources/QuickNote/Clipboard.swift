import AppKit

extension Note {
    /// An empty note leaves the clipboard alone.
    func copyAll(to clipboard: NSPasteboard = .general) {
        guard !isEmpty else { return }
        clipboard.clearContents()
        clipboard.setString(text, forType: .string)
    }
}
