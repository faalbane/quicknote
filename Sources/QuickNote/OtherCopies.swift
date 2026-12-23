import AppKit

/// Two copies of QuickNote would write over each other's words. An older one has to make way for this
/// one. Otherwise the copy that is already running stays, and shows its note.
@MainActor
enum OtherCopies {
    /// False when this copy has to quit. Call it before anything reads the note.
    static func makeWay() -> Bool {
        let inTheWay = copies(of: OldVersion.bundleID) + copies(of: Bundle.main.bundleIdentifier).filter(hasToGo)
        guard quit(inTheWay) || askToQuitByHand(inTheWay) else { return false }
        return !SingleInstance.handOver()
    }

    private static func hasToGo(_ copy: NSRunningApplication) -> Bool {
        #if APPSTORE
        // macOS starts the app from the store only once, so the other copy is a downloaded one. It would go on
        // writing where the note was before macOS moved it into this app's sandbox.
        true
        #else
        isOlder(version(of: copy), than: NextUp.version)
        #endif
    }

    nonisolated static func isOlder(_ version: String?, than other: String) -> Bool {
        version?.compare(other, options: .numeric) == .orderedAscending
    }

    private static func copies(of bundleID: String?) -> [NSRunningApplication] {
        guard let bundleID else { return [] }
        return NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).filter { $0 != .current && !$0.isTerminated }
    }

    private static func version(of app: NSRunningApplication) -> String? {
        app.bundleURL.flatMap(Bundle.init(url:))?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    /// They save their note first, so give them a moment. In a sandbox, macOS does not even ask them.
    private static func quit(_ apps: [NSRunningApplication]) -> Bool {
        let asked = apps.filter { $0.terminate() }
        let deadline = Date(timeIntervalSinceNow: 5)
        while !areGone(asked), Date.now < deadline { wait() }
        return areGone(apps)
    }

    /// Goes on by itself as soon as they are gone. False when the person cancels.
    private static func askToQuitByHand(_ apps: [NSRunningApplication]) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Another QuickNote is still open"
        alert.informativeText = """
            Right-click its button or its icon in the menu bar and choose Quit. Otherwise the two would write over each other's words. \
            This one opens as soon as the other is gone.
            """
        alert.addButton(withTitle: "Cancel")
        alert.layout()
        alert.window.center()
        NSApp.activate(ignoringOtherApps: true)
        let session = NSApp.beginModalSession(for: alert.window)
        while !areGone(apps), NSApp.runModalSession(session) == .continue { wait() }
        NSApp.endModalSession(session)
        alert.window.orderOut(nil)
        return areGone(apps)
    }

    private static func areGone(_ apps: [NSRunningApplication]) -> Bool { apps.allSatisfy(\.isTerminated) }

    /// The other apps are only seen to quit while the run loop runs.
    private static func wait() { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05)) }
}
