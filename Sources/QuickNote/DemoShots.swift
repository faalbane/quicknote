#if DEBUG
import AppKit

extension Demo {
    /// Saves a picture of every window and quits. Failures are made to happen for real, in the demo's folder.
    static func takeShots(of app: NoteApp) {
        Task {
            do {
                for dark in [false, true] { try await shootWindows(of: app, dark: dark) }
                try await shootProblems(of: app)
            } catch {
                print("Could not take the pictures: \(error)")
            }
            NSApp.terminate(nil)
        }
    }

    private static func shootWindows(of app: NoteApp, dark: Bool) async throws {
        let look = dark ? "dark" : "light"
        try await Shots.save(app.window.panel, as: "note-\(look)", dark: dark)
        try await Shots.save(app.button, as: "button-\(look)", dark: dark)
        for (name, host) in [("settings", app.makeSettings()), ("welcome", app.makeWelcome())] {
            try await Shots.save(host.window, as: "\(name)-\(look)", dark: dark)
            host.close()
        }
    }

    private static func shootProblems(of app: NoteApp) async throws {
        let note = app.note, folder = note.url.deletingLastPathComponent(), panel = app.window.panel
        func allowWriting(_ allowed: Bool) throws {
            try FileManager.default.setAttributes([.posixPermissions: allowed ? 0o755 : 0o555], ofItemAtPath: folder.path)
        }

        try allowWriting(false)
        note.edit(text)
        note.save()
        try await Shots.save(panel, as: "problem-not-saved", dark: true)

        try allowWriting(true)
        try "Buy stamps".write(to: note.url, atomically: true, encoding: .utf8)
        note.save()
        try await Shots.save(panel, as: "problem-other-version", dark: true)

        note.otherVersion = nil
        try Data([0x43, 0x61, 0x66, 0xE9]).write(to: note.url)
        note.refresh()
        try await Shots.save(panel, as: "problem-not-readable", dark: true)

        note.setFileAside()
        try Data().write(to: note.url)
        note.refresh()
        try await Shots.save(panel, as: "problem-emptied", dark: true)
    }
}
#endif
