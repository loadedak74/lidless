import Foundation
import CoreGraphics

public enum Displays {
    private typealias SetEnabled = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError
    private typealias GetList = @convention(c) (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError
    private typealias Info = @convention(c) (CGDirectDisplayID) -> Unmanaged<CFDictionary>?

    private static func symbol<T>(_ name: String, _ type: T.Type) -> T? {
        guard let p = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil } // RTLD_DEFAULT
        return unsafeBitCast(p, to: type)
    }
    private static var idFile: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".lidless-display-id")
    }

    /// The private list also includes disabled displays.
    public static func all() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n: UInt32 = 0
        if let get = symbol("CGSGetDisplayList", GetList.self), get(16, &ids, &n) == .success {
            return Array(ids.prefix(Int(n)))
        }
        CGGetOnlineDisplayList(16, &ids, &n)
        return Array(ids.prefix(Int(n)))
    }
    private static func online() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n: UInt32 = 0
        CGGetOnlineDisplayList(16, &ids, &n)
        return Array(ids.prefix(Int(n)))
    }
    public static var builtin: CGDirectDisplayID? { all().first { CGDisplayIsBuiltin($0) != 0 } }

    private static func lit(_ id: CGDirectDisplayID) -> Bool {
        CGDisplayIsActive(id) != 0 || CGDisplayIsInMirrorSet(id) != 0
    }
    private static func info(_ id: CGDirectDisplayID) -> [String: Any] {
        symbol("CoreDisplay_DisplayCreateInfoDictionary", Info.self)?(id)?.takeRetainedValue() as? [String: Any] ?? [:]
    }
    public static func isAirPlay(_ id: CGDirectDisplayID) -> Bool {
        (info(id)["kCGDisplayIsAirPlay"] as? Bool) ?? false
    }
    /// macOS can create a placeholder screen when the last monitor is unplugged; it must not count.
    /// Wireless AirPlay screens can look virtual too, but they are real screens.
    public static func isVirtual(_ id: CGDirectDisplayID) -> Bool {
        if isAirPlay(id) { return false }
        let vendor = CGDisplayVendorNumber(id)
        if vendor == 0 || vendor == 0x756E6B6E { return true }
        return (info(id)["kCGDisplayIsVirtualDevice"] as? Bool) ?? false
    }
    public static var externals: [CGDirectDisplayID] {
        online().filter { CGDisplayIsBuiltin($0) == 0 && lit($0) && !isVirtual($0) }
    }
    public static var internalActive: Bool {
        guard let id = builtin else { return false }
        return online().contains(id) && lit(id)
    }

    public static func setInternal(enabled: Bool) throws {
        func fail(_ m: String) -> NSError { NSError(domain: "LIDLESS", code: 1, userInfo: [NSLocalizedDescriptionKey: m]) }
        guard let set = symbol("CGSConfigureDisplayEnabled", SetEnabled.self) else {
            throw fail("This macOS version lacks the private display function.")
        }
        let saved = (try? String(contentsOf: idFile, encoding: .utf8)).flatMap { UInt32($0) }
        // When restoring, fall back to the saved ID, then 1 (the usual built-in ID).
        guard let id = builtin ?? (enabled ? saved ?? 1 : nil) else { throw fail("No built-in display found.") }
        if !enabled {
            guard !externals.isEmpty else { throw fail("Connect an external monitor first.") }
            try String(id).write(to: idFile, atomically: true, encoding: .utf8)
        }
        // Stop mirroring first, in its own step: doing both at once can fail with error 1001.
        if !enabled {
            let mirrors = online().filter { CGDisplayMirrorsDisplay($0) != kCGNullDirectDisplay }
            if !mirrors.isEmpty {
                try apply("Ending screen mirroring") { config in
                    for d in mirrors { CGConfigureDisplayMirrorOfDisplay(config, d, kCGNullDirectDisplay) }
                    return .success
                }
                usleep(1_500_000) // wireless screens need a moment to settle
            }
        }
        try apply(enabled ? "Turning the display on" : "Turning the display off") { set($0, id, enabled) }
    }

    private static func apply(_ step: String, _ change: (CGDisplayConfigRef?) -> CGError) throws {
        func fail(_ e: CGError) -> NSError {
            NSError(domain: "LIDLESS", code: 1, userInfo: [NSLocalizedDescriptionKey: "\(step) failed (error \(e.rawValue))."])
        }
        var config: CGDisplayConfigRef?
        let begun = CGBeginDisplayConfiguration(&config)
        guard begun == .success else { throw fail(begun) }
        let result = change(config)
        guard result == .success else {
            CGCancelDisplayConfiguration(config)
            throw fail(result)
        }
        // Session only: logging out or rebooting undoes it.
        let done = CGCompleteDisplayConfiguration(config, .forSession)
        guard done == .success else { throw fail(done) }
    }
}
