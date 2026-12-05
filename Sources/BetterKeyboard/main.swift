import AppKit
import KeyboardCore

let arguments = CommandLine.arguments
if arguments.contains("--selftest") {
    exit(selfTest() ? 0 : 1)
}
if arguments.contains("--demo") {
    do { try demo() } catch { print("Demo failed: \(error)"); exit(1) }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
