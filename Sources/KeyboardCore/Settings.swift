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

    /// Packs shipped inside the app, in Contents/Resources/Packs.
    public static var bundledPacksDirectory: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("Packs", isDirectory: true)
    }

    private static func folders(in directory: URL?) -> [String] {
        guard let directory else { return [] }
        let items = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles)) ?? []
        return items.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .map(\.lastPathComponent)
    }

    /// Bundled and user packs; a user folder with the same name as a bundled one wins.
    public static func availablePacks() -> [String] {
        Array(Set(folders(in: bundledPacksDirectory) + folders(in: packsDirectory))).sorted()
    }

    public func loadPack() -> SoundPack {
        if pack.isEmpty { return SoundPack() }
        if let style = SoundStyle(rawValue: pack) { return SoundPack(style: style) }
        let user = Self.packsDirectory.appendingPathComponent(pack)
        if Self.folders(in: Self.packsDirectory).contains(pack) { return SoundPack(directory: user) }
        if let bundled = Self.bundledPacksDirectory?.appendingPathComponent(pack),
           Self.folders(in: Self.bundledPacksDirectory).contains(pack) {
            return SoundPack(directory: bundled)
        }
        return SoundPack(directory: user)
    }
}
