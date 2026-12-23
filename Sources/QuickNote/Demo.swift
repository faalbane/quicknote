import Foundation

/// Made-up words for pictures and for App Review. They live in a temporary folder, and the settings
/// only in memory.
@MainActor
enum Demo {
    static let text = """
        Today
        - Dentist at 9:30, (415) 555-0142
        - Send the signed lease before noon
        - Pick up the cake at 4, order 218

        Packing for Lisbon
        - Passport and boarding pass
        - Charger and headphones
        - Rain jacket
        - A book for the flight

        """

    static func makeApp() -> NoteApp {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("QuickNote demo", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        var file = NoteFile(folder: folder)
        try? file.write(text)
        let app = NoteApp(folder: folder, defaults: MemoryDefaults())
        app.preferences.wasWelcomed = true
        app.preferences.isPinned = true
        app.preferences.isNoteOpen = true
        return app
    }
}
