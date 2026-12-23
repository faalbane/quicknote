import AppKit

let app = NSApplication.shared
// Info.plist says the same. This is for `swift run`, which has none.
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
