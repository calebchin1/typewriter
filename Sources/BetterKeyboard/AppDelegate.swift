import AppKit
import KeyboardCore
import ServiceManagement

/// Wires the backend together. The menu is deliberately minimal for now.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings()
    private let audio = AudioEngine()
    private let listener = KeyListener()
    private var statusItem: NSStatusItem!
    private var permissionTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        try? FileManager.default.createDirectory(at: Settings.packsDirectory, withIntermediateDirectories: true)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Better Keyboard")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        reloadSounds()
        audio.volume = Float(settings.volume)
        do { try audio.start() } catch { NSLog("Audio failed to start: \(error)") }

        listener.onKey = { [weak self] code, phase in
            guard let self, self.settings.enabled else { return }
            if phase == .up && !self.settings.releaseSounds { return }
            self.audio.play(code: code, phase: phase)
        }
        startListening()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in try? self?.audio.start() }
    }

    private func startListening() {
        if KeyListener.hasPermission && listener.start() { return }
        KeyListener.requestPermission()
        // Pick the permission up as soon as it is granted.
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            if KeyListener.hasPermission && self?.listener.start() == true { timer.invalidate() }
        }
    }

    private func reloadSounds() {
        audio.load(settings.loadPack(), variation: settings.variation, width: settings.width)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !listener.isRunning {
            add(menu, "Grant Input Monitoring…", #selector(openPrivacySettings))
            menu.addItem(.separator())
        }
        add(menu, "Sounds On", #selector(toggleEnabled), on: settings.enabled)
        add(menu, "Key Release Sounds", #selector(toggleRelease), on: settings.releaseSounds)

        menu.addItem(submenu("Volume", [0.25, 0.5, 0.7, 0.85, 1.0].map { value in
            item("\(Int(value * 100))%", #selector(setVolume), on: abs(settings.volume - value) < 0.01, value: value)
        }))
        let builtIn = SoundStyle.allCases.map(\.rawValue)
        let packs = builtIn + Settings.availablePacks().filter { !builtIn.contains($0) }
        let selected = settings.pack.isEmpty ? SoundStyle.typewriter.rawValue : settings.pack
        menu.addItem(submenu("Sound Pack", packs.map { name in
            item(name, #selector(setPack), on: selected == name, value: name)
        }))
        add(menu, "Open Sound Packs Folder", #selector(openPacks))
        add(menu, "Reload Sounds", #selector(reload))
        add(menu, "Launch at Login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        add(menu, "Quit Better Keyboard", #selector(NSApplication.terminate(_:)), target: NSApp)
    }

    private func item(_ title: String, _ action: Selector, on: Bool = false, value: Any? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        item.representedObject = value
        return item
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, on: Bool = false, target: AnyObject? = nil) {
        let entry = item(title, action, on: on)
        if let target { entry.target = target }
        menu.addItem(entry)
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu()
        items.forEach(menu.addItem)
        parent.submenu = menu
        return parent
    }

    @objc private func toggleEnabled() { settings.enabled.toggle() }
    @objc private func toggleRelease() { settings.releaseSounds.toggle() }
    @objc private func setVolume(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? Double else { return }
        settings.volume = value
        audio.volume = Float(value)
    }
    @objc private func setPack(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        settings.pack = name
        reloadSounds()
    }
    @objc private func reload() { reloadSounds() }
    @objc private func openPacks() { NSWorkspace.shared.open(Settings.packsDirectory) }
    @objc private func openPrivacySettings() {
        KeyListener.requestPermission()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }
    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSLog("Launch at login failed: \(error)")
        }
    }
}
