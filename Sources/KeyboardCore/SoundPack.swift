import AVFoundation

/// A sound pack is a folder of audio files named `<category>-<down|up>[-anything].<ext>`,
/// e.g. `space-down.wav`, `standard-down-2.wav`, `enter-up.aiff`.
/// Several files for the same slot are alternated. Missing slots fall back as
/// described in `samples(for:_:)`.
public struct SoundPack: Sendable {
    private var slots: [String: [[Float]]] = [:]
    public private(set) var loadedFiles = 0
    /// How much of the position-based pitch shift to apply. Recordings get little,
    /// because shifting them far makes them stop sounding like the real thing.
    public private(set) var variationScale = 1.0
    public private(set) var failedFiles: [String] = []

    private static let extensions: Set<String> = ["wav", "aif", "aiff", "caf", "mp3", "m4a"]
    private static let maxSeconds = 2.0

    private var style = SoundStyle.typewriter

    /// A built-in synthesized voice.
    public init(style: SoundStyle = .typewriter) { self.style = style }

    public init(directory: URL) {
        variationScale = 0.25
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
        where Self.extensions.contains(file.pathExtension.lowercased()) {
            let parts = file.deletingPathExtension().lastPathComponent.lowercased().split(separator: "-")
            guard parts.count >= 2,
                  let category = KeyCategory(rawValue: String(parts[0])),
                  let phase = KeyPhase(rawValue: String(parts[1])),
                  let samples = try? Self.decode(file), !samples.isEmpty
            else {
                failedFiles.append(file.lastPathComponent)
                continue
            }
            slots[Self.slot(category, phase), default: []].append(samples)
            loadedFiles += 1
        }
    }

    private static func slot(_ c: KeyCategory, _ p: KeyPhase) -> String { "\(c.rawValue)-\(p.rawValue)" }

    /// Order of preference: the pack's own sound for this key family; for a missing
    /// release, silence if the pack has that family's press; then the synth.
    public func samples(for category: KeyCategory, _ phase: KeyPhase) -> [[Float]] {
        if let own = slots[Self.slot(category, phase)] { return own }
        if phase == .up, slots[Self.slot(category, .down)] != nil { return [] }
        return [Synth.sample(category, phase, style: style)]
    }

    /// Reads any supported file into mono samples at the engine's rate.
    private static func decode(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let source = file.processingFormat
        let frames = AVAudioFrameCount(min(Double(file.length), source.sampleRate * maxSeconds))
        guard frames > 0,
              let input = AVAudioPCMBuffer(pcmFormat: source, frameCapacity: frames) else { return [] }
        try file.read(into: input, frameCount: frames)

        guard let channels = input.floatChannelData else { return [] }
        let length = Int(input.frameLength)
        let channelCount = Int(source.channelCount)
        var mono = [Float](repeating: 0, count: length)
        for c in 0..<channelCount {
            for i in 0..<length { mono[i] += channels[c][i] / Float(channelCount) }
        }
        if source.sampleRate == Synth.sampleRate { return mono }

        guard let from = AVAudioFormat(standardFormatWithSampleRate: source.sampleRate, channels: 1),
              let to = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 1),
              let converter = AVAudioConverter(from: from, to: to),
              let monoBuffer = AVAudioPCMBuffer(pcmFormat: from, frameCapacity: AVAudioFrameCount(length)),
              let output = AVAudioPCMBuffer(
                pcmFormat: to,
                frameCapacity: AVAudioFrameCount(Double(length) * Synth.sampleRate / source.sampleRate) + 64)
        else { return [] }
        monoBuffer.frameLength = AVAudioFrameCount(length)
        mono.withUnsafeBufferPointer { monoBuffer.floatChannelData![0].update(from: $0.baseAddress!, count: length) }

        var supplied = false
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            if supplied { status.pointee = .endOfStream; return nil }
            supplied = true
            status.pointee = .haveData
            return monoBuffer
        }
        if let error { throw error }
        return Array(UnsafeBufferPointer(start: output.floatChannelData![0], count: Int(output.frameLength)))
    }
}
