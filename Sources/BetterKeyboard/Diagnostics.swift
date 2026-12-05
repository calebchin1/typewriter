import Foundation
import KeyboardCore

/// Command Line Tools ship without XCTest, so checks live in the binary.
func selfTest() -> Bool {
    var failures = 0
    func check(_ condition: Bool, _ name: String) {
        if !condition { failures += 1; print("FAIL: \(name)") }
    }

    let special: [UInt16: KeyCategory] = [
        49: .space, 36: .enter, 76: .enter, 51: .backspace, 117: .backspace, 53: .escape,
        56: .shift, 60: .shift, 55: .command, 54: .command, 58: .option, 61: .option, 0: .standard,
    ]
    for (code, category) in special { check(KeyMap.info(for: code).category == category, "category of \(code)") }
    check(KeyMap.all.values.allSatisfy { (0...1).contains($0.x) && (0...5).contains($0.row) }, "positions in range")

    func voicing(_ code: UInt16) -> Voicing {
        Voicing.make(for: KeyMap.info(for: code), take: 0, variation: 1, width: 0.6)
    }
    check(voicing(0) == voicing(0), "a key's voicing is stable")
    check(voicing(12).pan < voicing(35).pan, "Q is left of P")
    let letters: [UInt16] = [12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 0, 1, 2, 3, 5, 4, 38, 40, 37, 6, 7, 8, 9, 11, 45, 46]
    check(Set(letters.map { voicing($0).pitch }).count == letters.count, "every letter has its own pitch")

    check(KeyListener.modifierPhase(code: 56, flags: 0x2) == .down, "left shift down")
    check(KeyListener.modifierPhase(code: 56, flags: 0x4) == .up, "left shift up while right held")

    for category in KeyCategory.allCases {
        for phase in KeyPhase.allCases {
            let sample = Synth.sample(category, phase)
            let peak = sample.map(abs).max() ?? 0
            check(peak > 0.05 && peak <= 1, "\(category) \(phase) level \(peak)")
        }
    }
    for style in SoundStyle.allCases {
        let sounds = KeyCategory.allCases.map { Synth.sample($0, .down, style: style) }
        check(Set(sounds).count == sounds.count, "\(style) categories sound different")
        check(sounds.joined().allSatisfy { $0.isFinite && abs($0) <= 1 }, "\(style) samples in range")
    }

    // Only inside the built app, where build.sh copies Packs/ into Resources.
    if let bundled = Settings.bundledPacksDirectory,
       FileManager.default.fileExists(atPath: bundled.appendingPathComponent("Real Typewriter").path) {
        let pack = SoundPack(directory: bundled.appendingPathComponent("Real Typewriter"))
        check(pack.loadedFiles == 19 && pack.failedFiles.isEmpty, "bundled Real Typewriter loads (\(pack.loadedFiles) files)")
        check(Settings.availablePacks().contains("Real Typewriter"), "bundled pack is listed")
    }

    print(failures == 0 ? "All checks passed." : "\(failures) check(s) failed.")
    return failures == 0
}

/// Plays a scripted tour of the current sounds. Needs no permission.
func demo() throws {
    let settings = Settings()
    let audio = AudioEngine()
    // `--demo Deep` auditions one built-in style; otherwise the selected pack.
    let named = CommandLine.arguments.compactMap { SoundStyle(rawValue: $0.capitalized) }.first
    audio.load(named.map { SoundPack(style: $0) } ?? settings.loadPack(), variation: settings.variation, width: settings.width)
    audio.volume = Float(settings.volume)
    try audio.start()

    func press(_ code: UInt16, gap: Double = 0.12) {
        audio.play(code: code, phase: .down)
        RunLoop.current.run(until: Date().addingTimeInterval(0.07))
        audio.play(code: code, phase: .up)
        RunLoop.current.run(until: Date().addingTimeInterval(gap))
    }
    print("Top row, left to right"); [12, 13, 14, 15, 17, 16, 32, 34, 31, 35].forEach { press($0) }
    let specials: [(String, UInt16)] = [("Space", 49), ("Return", 36), ("Backspace", 51), ("Escape", 53),
                                        ("Shift", 56), ("Command", 55), ("Option", 58)]
    for (name, code) in specials {
        print(name)
        press(code, gap: 0.2)
        press(code, gap: 0.6)
    }
    audio.stop()
}
