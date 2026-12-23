import AppKit

/// macOS's screen reader.
@MainActor
enum VoiceOver {
    static var isOn: Bool { NSWorkspace.shared.isVoiceOverEnabled }

    /// Says it right away, wherever the person is reading.
    static func say(_ text: String) {
        NSAccessibility.post(element: NSApplication.shared, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}
