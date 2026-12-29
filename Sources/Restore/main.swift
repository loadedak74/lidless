import Foundation
import CoreGraphics
import Core

func restore() {
    do { try Displays.setInternal(enabled: true); print("Internal display restore requested.") }
    catch { print("Restore failed: \(error.localizedDescription). Close and reopen the lid, or restart.") }
}
let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "restore" {
case "list":
    for id in Displays.all() {
        print("id \(id) builtin=\(CGDisplayIsBuiltin(id)) active=\(CGDisplayIsActive(id)) vendor=\(CGDisplayVendorNumber(id)) airplay=\(Displays.isAirPlay(id)) virtual=\(Displays.isVirtual(id)) mirrors=\(CGDisplayMirrorsDisplay(id))")
    }
    print("usable externals: \(Displays.externals)")
case "test":
    do {
        try Displays.setInternal(enabled: false)
        print("Disabled. Restoring in 10 seconds...")
        sleep(10)
        restore()
    } catch { print(error.localizedDescription) }
case "watch": // Watchdog: a separate process that survives an app crash.
    guard args.count > 2, let pid = Int32(args[2]) else { exit(1) }
    var missing = 0 // wireless screens can vanish for a moment while reconnecting
    while kill(pid, 0) == 0 {
        missing = !Displays.internalActive && Displays.externals.isEmpty ? missing + 1 : 0
        if missing >= 2 { restore() }
        sleep(2)
    }
    if !Displays.internalActive { restore() }
default:
    restore()
}
