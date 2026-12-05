import Foundation

/// User preferences, persisted in UserDefaults.
public final class Settings {
    private let store: UserDefaults

    public init(store: UserDefaults = .standard) {
        self.store = store
        store.register(defaults: [
            "enabled": true, "releaseSounds": true,
            "volume": 0.7, "variation": 1.0, "width": 0.6, "pack": "",
        ])
    }

    public var enabled: Bool {
        get { store.bool(forKey: "enabled") }
        set { store.set(newValue, forKey: "enabled") }
    }
    public var releaseSounds: Bool {
        get { store.bool(forKey: "releaseSounds") }
        set { store.set(newValue, forKey: "releaseSounds") }
    }
    public var volume: Double {
        get { store.double(forKey: "volume") }
        set { store.set(newValue, forKey: "volume") }
    }
    /// How strongly key position changes tone, 0...1.
    public var variation: Double {
        get { store.double(forKey: "variation") }
        set { store.set(newValue, forKey: "variation") }
    }
    /// Stereo spread, 0...1.
    public var width: Double {
        get { store.double(forKey: "width") }
        set { store.set(newValue, forKey: "width") }
    }
    /// A `SoundStyle` name, or a folder in `packsDirectory`; empty means the default style.
    public var pack: String {
        get { store.string(forKey: "pack") ?? "" }
        set { store.set(newValue, forKey: "pack") }
    }

    public static var packsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BetterKeyboard/Packs", isDirectory: true)
    }

    public static func availablePacks() -> [String] {
        let items = (try? FileManager.default.contentsOfDirectory(
            at: packsDirectory, includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles)) ?? []
        return items.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .map(\.lastPathComponent).sorted()
    }

    public func loadPack() -> SoundPack {
        if pack.isEmpty { return SoundPack() }
        if let style = SoundStyle(rawValue: pack) { return SoundPack(style: style) }
        return SoundPack(directory: Self.packsDirectory.appendingPathComponent(pack))
    }
}
