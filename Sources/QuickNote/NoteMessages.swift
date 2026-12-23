import SwiftUI

/// What went wrong with the file and what to do about it, right above the words.
struct NoteMessages: View {
    @ObservedObject var note: Note

    var body: some View {
        if let problem = note.state.problem {
            Message(title: problem.title, text: problem.text) {
                if note.state.isUnreadable {
                    Button("Show in Finder") { Finder.show(note.url) }
                    // A note that is only in iCloud cannot be moved out of the way.
                    if note.hasFile {
                        Button(note.isEmpty ? "Start a new note" : "Keep this text", action: note.setFileAside)
                    }
                } else {
                    Button("Try again", action: note.save)
                }
            }
        }
        if let other = note.otherVersion {
            CopyMessage(title: "Another app changed the note too", text: "Your text was kept. The other version is in", copy: other) {
                note.otherVersion = nil
            }
        }
        if let earlier = note.earlierVersion {
            CopyMessage(title: "Another app emptied the note", text: "Your text is in", copy: earlier) {
                note.earlierVersion = nil
            }
        }
    }
}

/// Nothing is lost, and this says which file it is in.
private struct CopyMessage: View {
    let title: String
    let text: String
    let copy: URL
    let dismiss: () -> Void

    var body: some View {
        Message(title: title, symbol: "info.circle.fill", tint: .amber, text: "\(text) “\(copy.lastPathComponent)”.") {
            Button("Show in Finder") { Finder.show(copy) }
            Button("OK", action: dismiss)
        }
    }
}

private struct Message<Buttons: View>: View {
    let title: String
    var symbol = "exclamationmark.triangle.fill"
    var tint = Color.trouble
    let text: String
    @ViewBuilder let buttons: Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
            HStack { buttons }
                .controlSize(.small)
                .padding(.top, 3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.1))
    }
}
