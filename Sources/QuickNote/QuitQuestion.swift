import AppKit

/// Asked when QuickNote is about to quit with words that could not be saved.
@MainActor
enum QuitQuestion {
    enum Answer { case cancel, copyAndQuit, quit }

    static func ask(reason: String) -> Answer {
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "Your last changes are not saved"
        alert.informativeText = "\(reason)\n\nIf you quit now, they are lost, unless you copy the text and paste it somewhere else."
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Copy text and quit")
        alert.addButton(withTitle: "Quit anyway").hasDestructiveAction = true
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertSecondButtonReturn: return .copyAndQuit
        case .alertThirdButtonReturn: return .quit
        default: return .cancel
        }
    }
}
