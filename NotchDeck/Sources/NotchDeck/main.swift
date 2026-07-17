import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Accessory: no Dock icon, lives in the notch panel + menu bar extra.
app.setActivationPolicy(.accessory)
app.run()
