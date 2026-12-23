import AppKit
import Combine
import SwiftUI

/// Where the note is typed. It is made once and kept, so that undo, the cursor and the scroll position
/// are still there when the note opens again.
@MainActor
final class NoteEditor: NSObject, NSTextViewDelegate {
    let textView = NoteTextView.make()
    let scrollView = NSScrollView()
    private let note: Note
    private let undo = UndoManager()
    private var subscriptions: Set<AnyCancellable> = []

    init(note: Note, preferences: Preferences) {
        self.note = note
        super.init()
        textView.delegate = self
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.scrollerInsets.bottom = 12 // Above the round corner.
        scrollView.appearance = NSAppearance(named: .darkAqua)
        preferences.$textSize.sink { [weak self] in self?.textView.textSize = $0 }.store(in: &subscriptions)
        note.$revision.sink { [weak self] _ in self?.showWordsFromFile() }.store(in: &subscriptions)
        note.$state.sink { [weak self] in self?.textView.isEditable = !$0.isUnreadable }.store(in: &subscriptions)
    }

    private func showWordsFromFile() {
        let cursor = textView.selectedRange().upperBound
        let isAtEnd = cursor == (textView.string as NSString).length
        textView.string = note.text // Moves the cursor to the end.
        if !isAtEnd { textView.setSelectedRange(NSRange(location: min(cursor, (note.text as NSString).length), length: 0)) }
        // What could be undone belongs to other words, and trying would crash.
        undo.removeAllActions()
    }

    func textDidChange(_ notification: Notification) {
        note.edit(textView.string)
    }

    func undoManager(for view: NSTextView) -> UndoManager? { undo }

    /// Escape closes the find bar first. After that it goes on to the window, which hides the note.
    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(NSResponder.cancelOperation), scrollView.isFindBarVisible else { return false }
        let closeFindBar = NSMenuItem()
        closeFindBar.tag = NSTextFinder.Action.hideFindInterface.rawValue
        textView.performTextFinderAction(closeFindBar)
        return true
    }
}

/// Puts the editor into the note's SwiftUI view.
struct EditorView: NSViewRepresentable {
    let editor: NoteEditor

    func makeNSView(context: Context) -> NSScrollView { editor.scrollView }
    func updateNSView(_ view: NSScrollView, context: Context) {}

    /// The find bar asks for more width than a narrow note has, and that must not push everything aside.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}
