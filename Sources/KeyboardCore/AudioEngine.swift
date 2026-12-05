import AVFoundation
import CoreAudio

/// Plays pre-rendered buffers through a fixed pool of players, so a key press
/// does no synthesis, file access or allocation of audio data.
/// Use from the main thread only.
public final class AudioEngine {
    private let engine = AVAudioEngine()
    private let players: [AVAudioPlayerNode]
    private let format = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 2)!
    private var nextPlayer = 0
    private var buffers: [Int: [AVAudioPCMBuffer]] = [:]
    private var takes: [Int: Int] = [:]
    private var observer: NSObjectProtocol?

    private static let takesPerKey = 3

    public var volume: Float {
        get { engine.mainMixerNode.outputVolume }
        set { engine.mainMixerNode.outputVolume = max(0, min(1, newValue)) }
    }

    public init(voices: Int = 24) {
        players = (0..<voices).map { _ in AVAudioPlayerNode() }
        for player in players {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
        }
        // Headphones plugged in, output device switched, etc.
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in try? self?.start() }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    public func start() throws {
        requestSmallIOBuffer()
        engine.prepare()
        if !engine.isRunning { try engine.start() }
        players.forEach { $0.play() }
    }

    public func stop() {
        players.forEach { $0.stop() }
        engine.stop()
    }

    /// Renders every key's own version of the pack.
    public func load(_ pack: SoundPack, variation: Double, width: Double) {
        var rendered: [Int: [AVAudioPCMBuffer]] = [:]
        // 128 covers every key code in KeyMap plus unknown low codes.
        for code in UInt16(0)..<128 {
            let key = KeyMap.info(for: code)
            for phase in KeyPhase.allCases {
                let sources = pack.samples(for: key.category, phase)
                guard !sources.isEmpty else { continue }
                let count = max(Self.takesPerKey, sources.count)
                rendered[Self.index(code, phase)] = (0..<count).compactMap { take in
                    let voicing = Voicing.make(for: key, take: take, variation: variation * pack.variationScale, width: width)
                    return buffer(voicing.apply(to: sources[take % sources.count]))
                }
            }
        }
        buffers = rendered
        takes = [:]
    }

    public func play(code: UInt16, phase: KeyPhase) {
        let index = Self.index(code, phase)
        guard let options = buffers[index], !options.isEmpty else { return }
        if !engine.isRunning { try? start() }
        guard engine.isRunning else { return }

        let take = takes[index, default: 0]
        takes[index] = (take + 1) % options.count
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.scheduleBuffer(options[take], at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    private static func index(_ code: UInt16, _ phase: KeyPhase) -> Int {
        Int(code) * 2 + (phase == .down ? 0 : 1)
    }

    private func buffer(_ stereo: (left: [Float], right: [Float])) -> AVAudioPCMBuffer? {
        let count = stereo.left.count
        guard count > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(count)
        stereo.left.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: count) }
        stereo.right.withUnsafeBufferPointer { buffer.floatChannelData![1].update(from: $0.baseAddress!, count: count) }
        return buffer
    }

    /// Shrinks the hardware buffer to cut latency. Best effort.
    private func requestSmallIOBuffer() {
        guard let unit = engine.outputNode.audioUnit else { return }
        var frames: UInt32 = 128
        AudioUnitSetProperty(unit, kAudioDevicePropertyBufferFrameSize, kAudioUnitScope_Global, 0,
                             &frames, UInt32(MemoryLayout<UInt32>.size))
    }
}
