import SwiftUI
import Carbon.HIToolbox
import Core

@MainActor final class Model: ObservableObject {
    static weak var shared: Model?
    @Published var active = true
    @Published var connected = false
    @Published var message: String?
    @Published var auto = UserDefaults.standard.bool(forKey: "auto") {
        didSet { UserDefaults.standard.set(auto, forKey: "auto"); held = false }
    }
    private var held = false // stops auto mode re-disabling after a manual restore
    private var watchdog: Process?
    private var missing = 0 // seconds without a monitor

    init() {
        Model.shared = self
        startWatchdog()
        registerHotKeys()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in Model.shared?.tick() }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in
            try? Displays.setInternal(enabled: true)
        }
    }
    private func startWatchdog() {
        guard watchdog?.isRunning != true,
              let url = Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("lidless-restore") else { return }
        let p = Process()
        p.executableURL = url
        p.arguments = ["watch", String(getpid())]
        do { try p.run(); watchdog = p } catch { message = "Recovery helper missing." }
    }
    func tick() {
        active = Displays.internalActive
        connected = !Displays.externals.isEmpty
        missing = connected ? 0 : missing + 1
        if missing >= 3 {
            held = false
            if !active { restore(manual: false) }
        } else if connected && auto && active && !held {
            disable()
        }
    }
    func disable() {
        startWatchdog()
        guard watchdog?.isRunning == true else { message = "Recovery helper not running."; return }
        do {
            try Displays.setInternal(enabled: false)
            active = false
            message = nil
        } catch { message = error.localizedDescription; held = true }
    }
    func restore(manual: Bool) {
        if manual { held = true }
        do { try Displays.setInternal(enabled: true); message = nil }
        catch { message = error.localizedDescription }
        active = Displays.internalActive
    }
    func toggle() { if Displays.internalActive { disable() } else { restore(manual: true) } }

    /// Control-Option-Command-L toggles the internal display.
    private func registerHotKeys() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            Task { @MainActor in Model.shared?.toggle() }
            return noErr
        }, 1, &spec, nil, nil)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_L), UInt32(controlKey | optionKey | cmdKey),
            EventHotKeyID(signature: 0x4C44_4C53, id: 1), GetApplicationEventTarget(), 0, &ref)
        if status != noErr { message = "The keyboard shortcut is unavailable." }
    }
}

@main struct LidlessApp: App {
    @StateObject private var model = Model()
    var body: some Scene {
        MenuBarExtra {
            Text("External display: \(model.connected ? "Connected" : "Not connected")")
            Text("Internal display: \(model.active ? "ACTIVE" : "DISABLED")")
            if let m = model.message { Text(m) }
            Divider()
            Button(model.active ? "Turn Internal Display OFF" : "Turn Internal Display ON") { model.toggle() }
                .disabled(model.active && !model.connected)
            Toggle("Automatic Mode", isOn: $model.auto)
            Divider()
            Button("Emergency Restore") { model.restore(manual: true) }
            Button("Quit LIDLESS") { NSApplication.shared.terminate(nil) }
        } label: {
            Image(systemName: model.active ? "laptopcomputer" : "laptopcomputer.slash")
        }
    }
}
