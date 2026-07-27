import AppKit

// No storyboard and no NIB: the menu bar, windows and document controller are
// all built in code. That keeps the bundle to a single binary and a plist.
let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
