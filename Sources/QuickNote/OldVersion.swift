import Foundation

/// QuickNote before 1.0. It had another bundle ID and its own ways to open at login and to remember
/// things. The note itself is where it always was.
enum OldVersion {
    static let bundleID = "com.local.QuickNote"

    /// Where it had the floating button. Read once, and then kept with the other settings.
    static func buttonPosition(in folder: URL, defaults: UserDefaults) -> CGPoint? {
        let key = "button.oldPosition"
        if let saved = defaults.string(forKey: key) { return saved.isEmpty ? nil : NSPointFromString(saved) }
        let state = try? JSONDecoder().decode(State.self, from: Data(contentsOf: folder.appendingPathComponent("state.json")))
        defaults.set(state.map { NSStringFromPoint(CGPoint(x: $0.widgetX, y: $0.widgetY)) } ?? "", forKey: key)
        return state.map { CGPoint(x: $0.widgetX, y: $0.widgetY) }
    }

    /// Its file for macOS would go on starting a second copy. True when there was one, so when the
    /// person wants QuickNote to open at login.
    static func stopOpeningAtLogin(launchAgents: URL) -> Bool {
        (try? FileManager.default.removeItem(at: launchAgents.appendingPathComponent("\(bundleID).plist"))) != nil
    }

    private struct State: Decodable {
        let widgetX: Double
        let widgetY: Double
    }
}
