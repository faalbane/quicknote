import AppKit
import Carbon.HIToolbox

/// The shortcut that opens the note from any app. Whatever names it asks for `working` or `hint`, so
/// that nothing promises keys that macOS did not give us.
@MainActor
final class OpenShortcut: ObservableObject {
    typealias Register = @MainActor (Shortcut, @escaping @MainActor () -> Void) -> AnyObject?

    @Published var shortcut: Shortcut? {
        didSet {
            // An empty list means that somebody turned it off.
            defaults.set(try? JSONEncoder().encode(shortcut.map { [$0] } ?? []), forKey: Self.key)
            takeKeys()
        }
    }
    @Published private(set) var isRefused = false

    private static let key = "shortcut"
    private let defaults: UserDefaults
    private let register: Register
    private let isVoiceOverOn: @MainActor () -> Bool
    private let action: @MainActor () -> Void
    private var hotKey: AnyObject?

    init(defaults: UserDefaults, register: @escaping Register = { HotKey($0, action: $1) },
         isVoiceOverOn: @escaping @MainActor () -> Bool = { VoiceOver.isOn }, action: @escaping @MainActor () -> Void) {
        self.defaults = defaults
        self.register = register
        self.isVoiceOverOn = isVoiceOverOn
        self.action = action
        let saved = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([Shortcut].self, from: $0) }
        _shortcut = Published(initialValue: (saved ?? [Shortcut(keyCode: kVK_ANSI_N, [.control, .option])]).first)
        takeKeys()
    }

    /// Nil when pressing it would not open the note. Control and Option alone are VoiceOver's own keys.
    var working: Shortcut? {
        let isForVoiceOver = shortcut?.modifiers == UInt32(controlKey | optionKey) && isVoiceOverOn()
        return isRefused || isForVoiceOver ? nil : shortcut
    }

    /// To put after the words for opening the note: " (⌃⌥N)", or nothing.
    var hint: String { working.map { " (\($0.title))" } ?? "" }

    private func takeKeys() {
        hotKey = nil
        hotKey = shortcut.flatMap { register($0, action) }
        isRefused = shortcut != nil && hotKey == nil
    }
}
