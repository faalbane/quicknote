import SwiftUI

extension Color {
    // The note is dark in both of macOS's looks, so these are only used on a dark ground.
    static let amber = Color(red: 0.98, green: 0.78, blue: 0.28)
    static let deepAmber = Color(red: 0.96, green: 0.68, blue: 0.20)
    static let safe = Color(red: 0.30, green: 0.85, blue: 0.55)
    static let trouble = Color(red: 1.00, green: 0.56, blue: 0.51)
}

extension NSColor {
    static let amber = NSColor(Color.amber)
}

/// What is behind the window, blurred and darkened.
struct DarkGlass: View {
    var body: some View {
        ZStack {
            Blur()
            Color(red: 0.11, green: 0.11, blue: 0.12).opacity(0.78)
        }
    }

    private struct Blur: NSViewRepresentable {
        func makeNSView(context: Context) -> NSVisualEffectView {
            let view = NSVisualEffectView()
            view.material = .hudWindow
            view.state = .active
            view.appearance = NSAppearance(named: .darkAqua)
            return view
        }

        func updateNSView(_ view: NSVisualEffectView, context: Context) {}
    }
}
