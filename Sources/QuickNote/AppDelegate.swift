import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var app: NoteApp?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let byHand = !NextUp.isDemo && !isLogin
        app = NextUp.isDemo ? Demo.makeApp() : makeApp()
        guard let app else { return NSApp.terminate(nil) }
        app.start(byHand: byHand)
        #if DEBUG
        if Shots.folder != nil { Demo.takeShots(of: app) }
        #endif
    }

    /// Whether macOS opened QuickNote at login, and not a person.
    private var isLogin: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }

    /// Nil when another copy keeps the note.
    private func makeApp() -> NoteApp? {
        guard OtherCopies.makeWay() else { return nil }
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        if OldVersion.stopOpeningAtLogin(launchAgents: library.appendingPathComponent("LaunchAgents")) { try? LaunchAtLogin.set(true) }
        return NoteApp(folder: library.appendingPathComponent("Application Support/QuickNote", isDirectory: true), defaults: .standard)
    }

    /// Somebody opened QuickNote again, from Finder for example.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        app?.window.show()
        return false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        app?.mayQuit() == false ? .terminateCancel : .terminateNow
    }
}
