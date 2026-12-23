import CoreGraphics
import Testing
@testable import QuickNote

@Suite struct NotePlacementTests {
    /// Without the menu bar and the Dock.
    let laptop = CGRect(x: 0, y: 80, width: 1470, height: 840)
    let monitor = CGRect(x: 1470, y: 0, width: 2560, height: 1400)

    @Test func opensAboveTheButton() {
        let button = CGRect(x: 12, y: 92, width: 66, height: 66)
        let frame = NotePlacement.first(above: button, among: [laptop, monitor])
        #expect(frame.size == NotePlacement.usualSize)
        #expect(frame.minY >= button.maxY && laptop.contains(frame))
    }

    @Test func aButtonAtTheTopOrOnAnotherScreenWorksToo() {
        let top = CGRect(x: 1400, y: 850, width: 66, height: 66)
        #expect(laptop.contains(NotePlacement.first(above: top, among: [laptop, monitor])))
        let other = CGRect(x: 1500, y: 40, width: 66, height: 66)
        #expect(monitor.contains(NotePlacement.first(above: other, among: [laptop, monitor])))
    }

    @Test func aNoteThatFitsStaysWhereItIs() {
        let frame = CGRect(x: 400, y: 300, width: 340, height: 360)
        #expect(NotePlacement.fit(frame, among: [laptop, monitor]) == frame)
    }

    @Test(arguments: [
        CGRect(x: 1200, y: 700, width: 400, height: 400), // over the edges
        CGRect(x: 300, y: 0, width: 340, height: 360), // under the Dock
        CGRect(x: 200, y: 100, width: 1800, height: 1000), // left on a bigger monitor
        CGRect(x: 3800, y: 1300, width: 340, height: 360), // on a monitor that is gone
        CGRect(x: 100, y: 100, width: 0, height: 0), // damaged settings
    ])
    func everyNoteOpensWhollyOnScreen(saved: CGRect) {
        let frame = NotePlacement.fit(saved, among: [laptop])
        #expect(laptop.contains(frame))
        #expect(frame.width >= NotePlacement.smallestSize.width && frame.height >= NotePlacement.smallestSize.height)
    }

    @Test func withoutAScreenNothingMoves() {
        let frame = CGRect(x: 400, y: 300, width: 340, height: 360)
        #expect(NotePlacement.fit(frame, among: []) == frame)
    }
}
