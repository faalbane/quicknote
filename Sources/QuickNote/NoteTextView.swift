import AppKit

/// Plain text in one style, whatever is pasted into it.
final class NoteTextView: NSTextView {
    private static let placeholder = "Write a quick note"

    var textSize = 0.0 { didSet { applyStyle() } }

    static func make() -> NoteTextView {
        // TextKit 2 guesses the height of text that it has not laid out, and long notes jump while they scroll.
        let view = NoteTextView(usingTextLayoutManager: false)
        view.isRichText = false
        view.usesFontPanel = false
        view.allowsUndo = true
        view.usesFindBar = true
        view.isIncrementalSearchingEnabled = true
        view.isContinuousSpellCheckingEnabled = true
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.drawsBackground = false
        view.insertionPointColor = .amber
        view.selectedTextAttributes = [.backgroundColor: NSColor.amber.withAlphaComponent(0.3)]
        view.textContainerInset = CGSize(width: 12, height: 12)
        view.isVerticallyResizable = true
        view.maxSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        view.autoresizingMask = .width
        view.setAccessibilityLabel("Note")
        view.setAccessibilityPlaceholderValue(placeholder)
        return view
    }

    /// The first click on a pinned note already puts the cursor where it landed.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func didChangeText() {
        super.didChangeText()
        if undoManager?.isUndoing == true || undoManager?.isRedoing == true { restyleOtherSizes() }
        needsDisplay = true
    }

    /// Letters that an input method is still putting together. They take the place of the placeholder too.
    override func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) {
        super.setMarkedText(string, selectedRange: selectedRange, replacementRange: replacementRange)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard string.isEmpty, let textContainer else { return }
        let origin = CGPoint(x: textContainerOrigin.x + textContainer.lineFragmentPadding, y: textContainerOrigin.y)
        let faint = typingAttributes.merging([.foregroundColor: NSColor(white: 1, alpha: 0.55)]) { _, new in new }
        Self.placeholder.draw(at: origin, withAttributes: faint)
    }

    private func applyStyle() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = (textSize * 0.28).rounded()
        defaultParagraphStyle = paragraph
        typingAttributes = [.font: NSFont.systemFont(ofSize: textSize), .foregroundColor: NSColor(white: 0.95, alpha: 1), .paragraphStyle: paragraph]
        textStorage?.setAttributes(typingAttributes, range: everything)
    }

    /// Undo brings words back in the size they had when they were deleted. Only those get the style again,
    /// because all of a long note takes seconds.
    private func restyleOtherSizes() {
        guard let textStorage else { return }
        textStorage.beginEditing()
        textStorage.enumerateAttribute(.font, in: everything) { font, range, _ in
            if (font as? NSFont)?.pointSize != CGFloat(textSize) { textStorage.setAttributes(typingAttributes, range: range) }
        }
        textStorage.endEditing()
    }

    private var everything: NSRange { NSRange(location: 0, length: textStorage?.length ?? 0) }
}
