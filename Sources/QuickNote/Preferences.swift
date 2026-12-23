import Foundation

/// What people choose in Settings, and how they left the note.
@MainActor
final class Preferences: ObservableObject {
    static let textSizes = 11.0...28.0
    private static let usualTextSize = 14.0

    /// Keeps the note open when the person clicks somewhere else.
    @Published var isPinned: Bool { didSet { defaults.set(isPinned, forKey: Key.isPinned) } }
    @Published var textSize: Double { didSet { defaults.set(textSize, forKey: Key.textSize) } }
    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        isPinned = defaults.bool(forKey: Key.isPinned)
        textSize = Self.readable(defaults.object(forKey: Key.textSize) as? Double ?? Self.usualTextSize)
    }

    func changeTextSize(by points: Double) { textSize = Self.readable(textSize + points) }

    func resetTextSize() { textSize = Self.usualTextSize }

    var noteFrame: CGRect? {
        get { defaults.string(forKey: Key.noteFrame).map(NSRectFromString) }
        set { defaults.set(newValue.map(NSStringFromRect), forKey: Key.noteFrame) }
    }

    var isNoteOpen: Bool {
        get { defaults.bool(forKey: Key.isNoteOpen) }
        set { defaults.set(newValue, forKey: Key.isNoteOpen) }
    }

    var wasWelcomed: Bool {
        get { defaults.bool(forKey: Key.wasWelcomed) }
        set { defaults.set(newValue, forKey: Key.wasWelcomed) }
    }

    private static func readable(_ size: Double) -> Double { min(max(size, textSizes.lowerBound), textSizes.upperBound) }

    private enum Key {
        static let isPinned = "note.pinned"
        static let textSize = "note.textSize"
        static let noteFrame = "note.frame"
        static let isNoteOpen = "note.open"
        static let wasWelcomed = "welcomed"
    }
}
