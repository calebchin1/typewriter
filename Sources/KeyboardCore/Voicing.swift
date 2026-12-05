import Foundation

public enum KeyPhase: String, CaseIterable, Sendable {
    case down, up
}

/// How one key's copy of a base sample is altered.
public struct Voicing: Sendable, Equatable {
    /// Playback rate; above 1 is higher and shorter.
    public var pitch: Double
    public var gain: Double
    /// -1 is hard left, 1 is hard right.
    public var pan: Double

    /// - Parameters:
    ///   - variation: 0...1, how much position changes the tone.
    ///   - width: 0...1, how far keys spread across the stereo field.
    ///   - take: index of the repeat variant, so one key never sounds identical twice running.
    public static func make(for key: KeyInfo, take: Int, variation: Double, width: Double) -> Voicing {
        // Deterministic per-key offsets: a key always has the same character.
        let detune = noise(UInt64(key.code) &* 31 &+ 7)
        let level = noise(UInt64(key.code) &* 131 &+ 3)
        let jitter = noise(UInt64(key.code) &* 977 &+ UInt64(take) &+ 11)

        // Upper rows slightly brighter, right side slightly higher than left.
        let semitones = variation * (
            (2.5 - Double(key.row)) * 0.45
            + (key.x - 0.5) * 1.6
            + detune * 0.7
        ) + jitter * 0.15

        return Voicing(
            pitch: pow(2, semitones / 12),
            gain: 1 + level * 0.12 * variation + jitter * 0.04,
            pan: (key.x * 2 - 1) * width
        )
    }

    /// Stable pseudo-random value in -1...1 (SplitMix64).
    static func noise(_ seed: UInt64) -> Double {
        var z = seed &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(1 << 53) * 2 - 1
    }

    /// Resamples a mono source at `pitch` and places it in stereo (equal-power pan).
    public func apply(to source: [Float]) -> (left: [Float], right: [Float]) {
        let count = max(0, Int(Double(source.count) / pitch))
        let angle = (pan + 1) * .pi / 4
        let leftGain = Float(cos(angle) * gain)
        let rightGain = Float(sin(angle) * gain)
        var left = [Float](repeating: 0, count: count)
        var right = left
        for i in 0..<count {
            let position = Double(i) * pitch
            let index = Int(position)
            let fraction = Float(position - Double(index))
            let a = source[index]
            let b = index + 1 < source.count ? source[index + 1] : 0
            let sample = a + (b - a) * fraction
            left[i] = max(-1, min(1, sample * leftGain))
            right[i] = max(-1, min(1, sample * rightGain))
        }
        return (left, right)
    }
}
