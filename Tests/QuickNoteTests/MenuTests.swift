import AppKit
import Carbon.HIToolbox
import Testing
@testable import QuickNote

@MainActor @Suite struct NoteMenuTests {
    let scratch = Scratch()
    let defaults = MemoryDefaults()

    private func menu(for note: Note, button: FloatingPanel) -> NSMenu {
        let window = NoteWindow(note: note, preferences: Preferences(defaults: defaults), button: button) { NSMenu() }
        return NoteMenu(note: note, window: window, button: button) {}.make()
    }

    private var button: FloatingPanel { FloatingPanel(name: "button", size: FloatingButton.size, corner: .bottomLeft, defaults: defaults) }

    @Test func listsWhatTheNoteCanDo() throws {
        try scratch.put("one")
        let titles = menu(for: Note(file: scratch.file()), button: button).items.map(\.title)
        #expect(titles.starts(with: ["Show note", "Copy all", "Earlier versions", "Show in Finder", "Show floating button", ""]))
        #expect(titles.contains("Settings…") && titles.last?.hasPrefix("Quit") == true)
    }

    @Test func offersOnlyWhatWorks() throws {
        let empty = menu(for: Note(file: scratch.file()), button: button)
        #expect(empty.item(withTitle: "Copy all")?.isEnabled == false)
        #expect(empty.item(withTitle: "Earlier versions")?.isEnabled == false)

        try scratch.put("one")
        let note = Note(file: scratch.file())
        note.edit("two")
        note.save()
        let full = menu(for: note, button: button)
        #expect(full.item(withTitle: "Copy all")?.isEnabled == true)
        #expect(full.item(withTitle: "Earlier versions")?.isEnabled == true)
    }

    @Test func theCheckMarkFollowsTheFloatingButton() {
        let note = Note(file: scratch.file())
        #expect(menu(for: note, button: button).item(withTitle: "Show floating button")?.state == .on)
        defaults.set(true, forKey: "button.hidden")
        #expect(menu(for: note, button: button).item(withTitle: "Show floating button")?.state == .off)
    }

    @Test func aPlainClickIsForTheNoteAndTheOthersAreForTheMenu() {
        #expect(!MenuBarIcon.opensMenu(.leftMouseUp, []))
        #expect(!MenuBarIcon.opensMenu(.leftMouseUp, .shift))
        #expect(MenuBarIcon.opensMenu(.rightMouseUp, []))
        #expect(MenuBarIcon.opensMenu(.leftMouseUp, .control))
        #expect(MenuBarIcon.opensMenu(.leftMouseUp, .option))
    }
}

@MainActor @Suite struct KeyTests {
    let preferences = Preferences(defaults: MemoryDefaults())

    private func press(_ characters: String, _ key: Int, _ modifiers: NSEvent.ModifierFlags = .command) throws -> Bool {
        MainMenu.install(preferences: preferences) {}
        let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0, context: nil,
                                                  characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: UInt16(key)))
        return try #require(NSApplication.shared.mainMenu).performKeyEquivalent(with: event)
    }

    @Test func commandPlusMinusAndZeroChangeTheTextSize() throws {
        #expect(try press("+", kVK_ANSI_Equal, [.command, .shift]) && preferences.textSize == 15)
        #expect(try press("=", kVK_ANSI_Equal) && preferences.textSize == 16)
        #expect(try press("-", kVK_ANSI_Minus) && preferences.textSize == 15)
        #expect(try press("0", kVK_ANSI_0) && preferences.textSize == 14)
    }

    @Test func findIsInTheEditMenu() throws {
        MainMenu.install(preferences: preferences) {}
        let edit = try #require(NSApplication.shared.mainMenu?.items.compactMap(\.submenu).first { $0.title == "Edit" })
        let find = try #require(edit.item(withTitle: "Find…"))
        #expect(find.keyEquivalent == "f" && find.tag == NSTextFinder.Action.showFindInterface.rawValue)
    }
}

@MainActor @Suite struct ClipboardTests {
    let scratch = Scratch()

    @Test func anEmptyNoteLeavesTheClipboardAlone() throws {
        let clipboard = NSPasteboard.withUniqueName()
        defer { clipboard.releaseGlobally() }
        clipboard.clearContents()
        clipboard.setString("https://example.com", forType: .string)

        let note = Note(file: scratch.file())
        note.copyAll(to: clipboard)
        #expect(clipboard.string(forType: .string) == "https://example.com")
        note.edit("one")
        note.copyAll(to: clipboard)
        #expect(clipboard.string(forType: .string) == "one")
    }
}
