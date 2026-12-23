import Foundation
import Testing
@testable import QuickNote

@MainActor @Suite struct UpgradeTests {
    let scratch = Scratch()
    let defaults = MemoryDefaults()

    @Test func theButtonStaysWhereTheOldVersionHadIt() throws {
        try scratch.put(#"{"isNoteOpen": true, "noteHeight": 360, "widgetX": 93, "widgetY": -3}"#, in: "state.json")
        #expect(OldVersion.buttonPosition(in: scratch.folder, defaults: defaults) == CGPoint(x: 93, y: -3))
        // It is read once. After that it is a setting like any other.
        try FileManager.default.removeItem(at: scratch.folder)
        #expect(OldVersion.buttonPosition(in: scratch.folder, defaults: defaults) == CGPoint(x: 93, y: -3))
    }

    @Test(arguments: [nil, "", "not json", #"{"noteHeight": 360}"#, #"{"widgetX": 93}"#])
    func withoutAnOldPositionThereIsNone(state: String?) throws {
        if let state { try scratch.put(state, in: "state.json") }
        #expect(OldVersion.buttonPosition(in: scratch.folder, defaults: defaults) == nil)
        try scratch.put(#"{"widgetX": 93, "widgetY": -3}"#, in: "state.json")
        #expect(OldVersion.buttonPosition(in: scratch.folder, defaults: defaults) == nil, "it is read once")
    }

    @Test func theOldVersionStopsOpeningAtLogin() throws {
        #expect(!OldVersion.stopOpeningAtLogin(launchAgents: scratch.folder))
        try scratch.put("plist", in: "com.local.QuickNote.plist")
        try scratch.put("plist", in: "com.example.other.plist")
        #expect(OldVersion.stopOpeningAtLogin(launchAgents: scratch.folder))
        #expect(scratch.names() == ["com.example.other.plist"])
        #expect(!OldVersion.stopOpeningAtLogin(launchAgents: scratch.folder))
    }

    @Test func onlyAnOlderCopyMakesWay() {
        #expect(OtherCopies.isOlder("1.0.0", than: "1.0.1"))
        #expect(OtherCopies.isOlder("1.9.0", than: "1.10.0"))
        #expect(!OtherCopies.isOlder("1.0.0", than: "1.0.0"))
        #expect(!OtherCopies.isOlder("2.0.0", than: "1.10.0"))
        #expect(!OtherCopies.isOlder(nil, than: "1.0.0"))
    }
}
