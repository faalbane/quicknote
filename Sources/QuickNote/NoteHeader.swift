import SwiftUI

/// The bar at the top of the note: whether it is saved, and what can be done with it.
struct NoteHeader: View {
    @ObservedObject var note: Note
    @ObservedObject var preferences: Preferences
    let openMenu: (CGPoint) -> Void
    let hide: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            title.allowsHitTesting(false)
            Spacer(minLength: 4)
            SaveState(state: note.state).padding(.trailing, 4).allowsHitTesting(false)
            HeaderButton(symbol: preferences.isPinned ? "pin.fill" : "pin", label: "Keep the note open", tint: preferences.isPinned ? .amber : .white,
                         help: preferences.isPinned ? "The note stays open when you click elsewhere" : "Keep the note open when you click elsewhere") {
                preferences.isPinned.toggle()
            }
            .accessibilityAddTraits(preferences.isPinned ? .isSelected : [])
            CopyButton(note: note)
            MenuButton(openMenu: openMenu)
            HeaderButton(symbol: "xmark", label: "Hide the note", help: "Hide the note (Escape)", action: hide)
        }
        .padding(.leading, 12)
        .padding(.trailing, 8)
        .frame(height: 34)
    }

    /// Makes room when the note is narrow.
    private var title: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                icon
                Text(NextUp.appName).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(.white.opacity(0.92)).fixedSize()
            }
            icon
        }
    }

    private var icon: some View {
        Image(systemName: "note.text").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.amber).accessibilityHidden(true)
    }
}

private struct SaveState: View {
    let state: Note.State

    var body: some View {
        let (label, color): (String, Color) = switch state {
        case .saved: ("Saved", .safe)
        case .saving: ("Saving…", .amber)
        case .notSaved: ("Not saved", .trouble)
        case .unreadable: ("Not readable", .trouble)
        }
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 5.5, height: 5.5)
            Text(label).font(.system(size: 10.5, weight: .medium)).foregroundStyle(color == .trouble ? color : .white.opacity(0.6)).fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CopyButton: View {
    @ObservedObject var note: Note
    @State private var hasCopied = false

    var body: some View {
        HeaderButton(symbol: hasCopied ? "checkmark" : "doc.on.doc", label: hasCopied ? "Copied" : "Copy all", tint: hasCopied ? .safe : .white, help: "Copy the whole note") {
            note.copyAll()
            hasCopied = true
        }
        .disabled(note.isEmpty)
        .task(id: hasCopied) {
            guard hasCopied else { return }
            try? await Task.sleep(for: .seconds(1.2))
            hasCopied = false
        }
    }
}

/// An AppKit menu needs to be told where to open, which is under this button.
private struct MenuButton: View {
    let openMenu: (CGPoint) -> Void

    var body: some View {
        GeometryReader { place in
            HeaderButton(symbol: "ellipsis", label: "More", help: "More") {
                let button = place.frame(in: .global)
                openMenu(CGPoint(x: button.minX, y: button.maxY + 4))
            }
        }
        .frame(width: HeaderButton.size, height: HeaderButton.size)
    }
}

private struct HeaderButton: View {
    static let size: CGFloat = 24
    let symbol: String
    let label: String
    var tint = Color.white
    let help: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(isHovered || tint != .white ? 1 : 0.7))
                .frame(width: Self.size, height: Self.size)
                .background(.white.opacity(isHovered ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(help)
        .accessibilityLabel(label)
    }
}
