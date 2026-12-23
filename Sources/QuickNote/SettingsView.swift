import SwiftUI

struct SettingsView: View {
    @ObservedObject var preferences: Preferences
    @ObservedObject var shortcut: OpenShortcut
    @ObservedObject var button: FloatingPanel
    let note: URL

    var body: some View {
        Form {
            Section("Opening the note") {
                LabeledContent("Shortcut") { ShortcutField(shortcut: $shortcut.shortcut, isTaken: shortcut.isRefused) }
                Toggle("Show floating button", isOn: $button.isShown)
                Toggle(isOn: $preferences.isPinned) {
                    Text("Keep the note open")
                    Text("It stays when you click somewhere else.").foregroundStyle(Color.softText)
                }
                LaunchAtLoginToggle()
            }
            Section("Writing") {
                LabeledContent("Text size") {
                    Text("\(Int(preferences.textSize)) points").foregroundStyle(.primary)
                    Stepper("Text size", value: $preferences.textSize, in: Preferences.textSizes).labelsHidden()
                }
                LabeledContent {
                    Button("Show in Finder") { Finder.show(note) }
                } label: {
                    Text("Your note is a plain text file")
                    #if !APPSTORE
                    Text(path).foregroundStyle(Color.softText).textSelection(.enabled)
                    #endif
                }
            }
            NextUpFooter()
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    #if !APPSTORE
    /// The demo names the usual place, and not its temporary folder.
    private var path: String {
        NextUp.isDemo ? "~/Library/Application Support/QuickNote/note.txt" : (note.path as NSString).abbreviatingWithTildeInPath
    }
    #endif
}
