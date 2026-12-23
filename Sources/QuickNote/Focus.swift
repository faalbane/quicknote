import AppKit

/// While somebody types in the note, the app they were in stays in front. Settings does come to the front,
/// and so does QuickNote when it is opened from Finder. With nothing left to type in, macOS would keep it
/// there, and typing would go nowhere.
@MainActor
enum Focus {
    /// Goes back to the app that was in front before, unless one of our ordinary windows is open.
    static func giveBack() {
        guard NSApp.isActive, !NSApp.windows.contains(where: { $0.isVisible && $0.styleMask.contains(.titled) }) else { return }
        NSApp.hide(nil)
    }
}
