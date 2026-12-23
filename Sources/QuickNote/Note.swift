import Foundation

/// The one note: its words, whether they are safe on disk, and when to save them.
@MainActor
final class Note: ObservableObject {
    enum State: Equatable {
        case saved
        case saving
        /// Stays until a save works.
        case notSaved(reason: String)
        /// There is a file, but it cannot be read. Nobody can type until they choose what to do with it.
        case unreadable(reason: String, copy: URL?)

        var isUnreadable: Bool {
            if case .unreadable = self { true } else { false }
        }

        /// What went wrong, for the message in the note and for VoiceOver.
        var problem: (title: String, text: String)? {
            switch self {
            case .saved, .saving:
                nil
            case .notSaved(let reason):
                ("The note could not be saved", reason)
            case .unreadable(let reason, let copy):
                ("The note could not be read", "\(reason) The file has been left as it is\(copy == nil ? "" : ", with a copy next to it").")
            }
        }
    }

    @Published private(set) var state = State.saved {
        didSet {
            if state != oldValue, let problem = state.problem { say("\(problem.title). \(problem.text)") }
        }
    }
    @Published private(set) var isEmpty = true
    /// Goes up when the words come from the file and not from the keyboard.
    @Published private(set) var revision = 0
    /// Where another app's words went, until the person has seen it.
    @Published var otherVersion: URL?
    /// Where the words went that were here before another app emptied the note, until the person has seen it.
    @Published var earlierVersion: URL?
    private(set) var text = ""

    private var file: NoteFile
    private let say: @MainActor (String) -> Void
    private var unsavedSince: ContinuousClock.Instant?
    private(set) var nextSave: Task<Void, Never>?

    /// - Parameter say: tells people who cannot see the message what went wrong.
    init(file: NoteFile, say: @escaping @MainActor (String) -> Void = VoiceOver.say) {
        self.file = file
        self.say = say
        refresh()
    }

    var hasUnsavedText: Bool { unsavedSince != nil }
    var hasFile: Bool { file.isHere }
    var url: URL { file.url }
    var backups: Backups { file.backups }

    func edit(_ new: String) {
        set(new)
        let since = unsavedSince ?? .now
        unsavedSince = since
        if state == .saved { state = .saving }
        nextSave?.cancel()
        nextSave = Task { [weak self] in
            try? await Task.sleep(for: Self.delay(unsavedFor: .now - since))
            if !Task.isCancelled { self?.save() }
        }
    }

    /// Shortly after the last key, and never long after the first one, however fast somebody types.
    nonisolated static func delay(unsavedFor age: Duration) -> Duration {
        max(.zero, min(.milliseconds(300), .seconds(2) - age))
    }

    func save() {
        nextSave?.cancel()
        guard hasUnsavedText else { return }
        do {
            try file.write(text) { otherVersion = $0 }
            unsavedSince = nil
            state = .saved
        } catch {
            state = .notSaved(reason: error.explanation)
        }
    }

    /// Picks up what another app wrote in the meantime. Call it whenever the note comes to the front.
    func refresh() {
        guard !hasUnsavedText else { return save() }
        let reading = file.read()
        if reading.hasLostItsWords, !isEmpty {
            do {
                let copy = try file.keep(text)
                if case .text = reading { earlierVersion = copy }
            } catch {
                file.forget()
                return keepWhatIsOnScreen()
            }
        }
        switch reading {
        case .unchanged:
            break
        case .text(let new):
            state = .saved
            if new != text {
                set(new)
                revision += 1
            }
        case .gone:
            state = .saved
            keepWhatIsOnScreen()
        case .unreadable(let reason, let copy):
            state = .unreadable(reason: reason, copy: copy)
        }
    }

    /// Moves a file that cannot be read out of the way.
    func setFileAside() {
        do {
            try file.setAside()
            state = .saved
            keepWhatIsOnScreen()
        } catch {
            state = .unreadable(reason: error.explanation, copy: nil)
        }
    }

    /// This may be the only copy left, so it counts as not saved until it is in the file again.
    private func keepWhatIsOnScreen() {
        guard !isEmpty else { return }
        edit(text)
        save()
    }

    private func set(_ new: String) {
        text = new
        if isEmpty != new.isEmpty { isEmpty = new.isEmpty }
    }
}

private extension Error {
    /// What happened and, when macOS knows, what to do about it.
    var explanation: String {
        [localizedDescription, (self as NSError).localizedRecoverySuggestion].compactMap { $0 }.joined(separator: " ")
    }
}
