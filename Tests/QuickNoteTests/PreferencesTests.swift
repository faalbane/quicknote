import AppKit
import Carbon.HIToolbox
import Testing
@testable import QuickNote

@MainActor @Suite struct PreferencesTests {
    let defaults = MemoryDefaults()

    @Test func startsWithTheUsualChoices() {
        let preferences = Preferences(defaults: defaults)
        #expect(!preferences.isPinned && preferences.textSize == 14)
        #expect(preferences.noteFrame == nil && !preferences.isNoteOpen && !preferences.wasWelcomed)
    }

    @Test func remembersEverything() {
        let first = Preferences(defaults: defaults)
        first.isPinned = true
        first.textSize = 18
        first.noteFrame = CGRect(x: -1200, y: 40.5, width: 400, height: 500)
        first.isNoteOpen = true
        first.wasWelcomed = true

        let second = Preferences(defaults: defaults)
        #expect(second.isPinned && second.textSize == 18 && second.isNoteOpen && second.wasWelcomed)
        #expect(second.noteFrame == CGRect(x: -1200, y: 40.5, width: 400, height: 500))
    }

    @Test func textSizeStaysReadable() {
        let preferences = Preferences(defaults: defaults)
        for _ in 1...40 { preferences.changeTextSize(by: 1) }
        #expect(preferences.textSize == 28)
        for _ in 1...40 { preferences.changeTextSize(by: -1) }
        #expect(preferences.textSize == 11)
        preferences.resetTextSize()
        #expect(preferences.textSize == 14)

        defaults.set(400.0, forKey: "note.textSize")
        #expect(Preferences(defaults: defaults).textSize == 28)
    }
}

@MainActor @Suite struct OpenShortcutTests {
    let defaults = MemoryDefaults()
    private final class Registered {}

    private func shortcut(macOSAgrees: Bool = true, isVoiceOverOn: Bool = false) -> OpenShortcut {
        OpenShortcut(defaults: defaults, register: { _, _ in macOSAgrees ? Registered() : nil }, isVoiceOverOn: { isVoiceOverOn }, action: {})
    }

    @Test func isControlOptionNUntilItIsChanged() {
        #expect(shortcut().shortcut == Shortcut(keyCode: kVK_ANSI_N, [.control, .option]))
        #expect(shortcut().hint == " (⌃⌥N)")
        #expect(defaults.data(forKey: "shortcut") == nil, "only a choice is saved")
    }

    @Test func aChangeAndTurningItOffAreRemembered() {
        let space = Shortcut(keyCode: kVK_Space, [.command, .shift])
        shortcut().shortcut = space
        #expect(shortcut().shortcut == space && shortcut().hint == " (⇧⌘Space)")

        shortcut().shortcut = nil
        let off = shortcut()
        #expect(off.shortcut == nil && off.working == nil && off.hint == "" && !off.isRefused)
    }

    @Test func aRefusedShortcutIsNotAdvertised() {
        let refused = shortcut(macOSAgrees: false)
        #expect(refused.isRefused && refused.working == nil && refused.hint == "")
        #expect(refused.shortcut != nil, "Settings still shows what was asked for")
    }

    @Test func controlAndOptionAloneBelongToVoiceOver() {
        let open = shortcut(isVoiceOverOn: true)
        #expect(open.working == nil && open.hint == "" && !open.isRefused)
        for others: NSEvent.ModifierFlags in [[.control, .option, .shift], [.control, .option, .command], .option] {
            open.shortcut = Shortcut(keyCode: kVK_ANSI_N, others)
            #expect(open.working == open.shortcut)
        }
    }

    @Test func theOldKeysAreGivenBackBeforeNewOnesAreTaken() {
        var held: [Weak] = []
        let open = OpenShortcut(defaults: defaults, register: { _, _ in
            #expect(held.allSatisfy { $0.object == nil })
            let key = Registered()
            held.append(Weak(object: key))
            return key
        }, action: {})
        open.shortcut = Shortcut(keyCode: kVK_ANSI_M, [.control, .option])
        open.shortcut = nil
        #expect(held.count == 2 && held.allSatisfy { $0.object == nil })
    }

    private struct Weak { weak var object: AnyObject? }
}
