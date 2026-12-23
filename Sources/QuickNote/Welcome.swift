import SwiftUI

/// What people see the first time.
struct Welcome: View {
    @ObservedObject var shortcut: OpenShortcut
    let start: () -> Void

    var body: some View {
        WelcomeView(title: "A note that is always one key press away", points: points, button: "Open my note", start: start) { LaunchAtLoginToggle() }
    }

    private var points: [WelcomeView<LaunchAtLoginToggle>.Point] {
        [
            open,
            .init(symbol: "doc.plaintext", title: "Saved as you type", text: "It is a plain text file on this Mac. There is nothing to name and nothing to organize."),
            .init(symbol: "lock", title: "Nothing is sent anywhere", text: "No account, no sync, no tracking."),
        ]
    }

    private var open: WelcomeView<LaunchAtLoginToggle>.Point {
        if let keys = shortcut.working?.title {
            .init(symbol: "keyboard", title: "Press \(keys) in any app", text: """
                Your note opens on top of what you are doing. Press Escape to go back to it. The button in the corner and the icon in \
                the menu bar open it too. Right-click either one for Settings and Quit.
                """)
        } else {
            .init(symbol: "menubar.arrow.up.rectangle", title: "Click the note in the menu bar", text: """
                Your note opens on top of what you are doing. The button in the corner opens it too. Right-click either one for Quit and \
                for Settings, where you can choose a shortcut.
                """)
        }
    }
}
