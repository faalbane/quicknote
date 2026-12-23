import SwiftUI

/// Everything in the note's window.
struct NoteView: View {
    @ObservedObject var note: Note
    let preferences: Preferences
    let editor: NoteEditor
    let openMenu: (CGPoint) -> Void
    let hide: () -> Void
    let dropped: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.amber.opacity(0.92), .deepAmber.opacity(0.85)], startPoint: .leading, endPoint: .trailing)
                .frame(height: 3)
            NoteHeader(note: note, preferences: preferences, openMenu: openMenu, hide: hide)
                .background(WindowHandle(dropped: dropped))
                .background(.white.opacity(0.035))
            Color.white.opacity(0.09).frame(height: 1)
            NoteMessages(note: note)
            EditorView(editor: editor)
                .overlay(alignment: .bottomTrailing) { ResizeGrip().padding(5) }
        }
        // In a very small note, a long message may cover the words but never the buttons above it.
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        .background(DarkGlass())
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(LinearGradient(colors: [.amber.opacity(0.45), .white.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .allowsHitTesting(false)
        }
        .environment(\.colorScheme, .dark)
    }
}

/// Shows that the corner can be pulled. The window does the work.
private struct ResizeGrip: View {
    var body: some View {
        Path { path in
            for inset in [2.0, 6.0] {
                path.move(to: CGPoint(x: 9, y: inset))
                path.addLine(to: CGPoint(x: inset, y: 9))
            }
        }
        .stroke(.white.opacity(0.25), lineWidth: 1.1)
        .frame(width: 11, height: 11)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
