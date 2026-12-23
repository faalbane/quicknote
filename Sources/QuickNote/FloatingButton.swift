import AppKit
import SwiftUI

/// The button that stays on screen while the note is hidden.
struct FloatingButton: View {
    /// The button and room for its shadow.
    static let size = CGSize(width: 66, height: 66)

    @ObservedObject var note: Note
    @ObservedObject var window: NoteWindow
    @ObservedObject var shortcut: OpenShortcut
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)

    var body: some View {
        ZStack {
            DarkGlass()
                .clipShape(shape)
                .shadow(color: window.isOpen ? .amber.opacity(0.3) : .black.opacity(0.4), radius: 4, y: 1.5)
            shape.strokeBorder(edge, lineWidth: window.isOpen ? 1.8 : 1.5)
            Circle().stroke(Color.amber.opacity(window.isOpen ? 0.42 : 0.18), lineWidth: 2).frame(width: 36, height: 36)
            Image(systemName: note.isEmpty ? "square.and.pencil" : "note.text")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(window.isOpen ? Color.amber : .white)
        }
        .frame(width: 54, height: 54)
        .scaleEffect(isHovered && !reduceMotion ? 1.03 : 1)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isHovered)
        .animation(.easeInOut(duration: 0.18), value: window.isOpen)
        .frame(width: Self.size.width, height: Self.size.height)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(window.isOpen ? "Hide your note" : "Show your note")
        .help(window.isOpen ? "Hide your note\(shortcut.hint)" : "Show your note\(shortcut.hint). Drag to move this button.")
        .environment(\.colorScheme, .dark)
    }

    private var edge: LinearGradient {
        let amber = window.isOpen ? 0.95 : isHovered ? 0.9 : 0.62
        return LinearGradient(colors: [.amber.opacity(amber), .white.opacity(window.isOpen ? 0.28 : 0.16)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
