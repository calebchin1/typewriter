import Foundation

/// Typewriter voice: dry broadband strikes and short, inharmonic metal ring.
/// No gliding or sustained low tones, which read as "bubbly".
enum Typewriter {
    private static let rate = Synth.sampleRate

    static func sample(_ category: KeyCategory, _ phase: KeyPhase) -> [Float] {
        if phase == .up {   // the typebar and key falling back: a small dry tick
            var out = Canvas(seconds: 0.04)
            out.strike(at: 0, level: 1, decay: 0.0018, brightness: 0.8, seed: 900)
            out.ring(at: 0, [2300, 3700], level: 0.25, decay: 0.004)
            return out.finish(peak: category == .space || category == .enter ? 0.22 : 0.16)
        }

        var out: Canvas
        let peak: Double
        switch category {
        case .standard:     // type slug hitting paper on the platen
            out = Canvas(seconds: 0.09)
            out.strike(at: 0, level: 1.0, decay: 0.0028, brightness: 0.9, seed: 1)
            out.strike(at: 0.007, level: 0.55, decay: 0.0045, brightness: 0.5, seed: 2)
            out.ring(at: 0, [1870, 2930, 4410, 6150], level: 0.35, decay: 0.009)
            out.ring(at: 0.007, [520, 870], level: 0.30, decay: 0.008)
            peak = 0.72
        case .space:        // wooden clunk, then the carriage escapement catching
            out = Canvas(seconds: 0.13)
            out.strike(at: 0, level: 0.9, decay: 0.007, brightness: 0.3, seed: 3)
            out.ring(at: 0, [210, 345, 590], level: 0.55, decay: 0.014)
            out.strike(at: 0.028, level: 0.5, decay: 0.002, brightness: 0.85, seed: 4)
            out.ring(at: 0.028, [2450, 3900], level: 0.2, decay: 0.007)
            peak = 0.78
        case .enter:        // return lever, ratcheting carriage, soft stop
            out = Canvas(seconds: 0.28)
            out.strike(at: 0, level: 1.0, decay: 0.005, brightness: 0.55, seed: 5)
            out.ring(at: 0, [390, 940], level: 0.2, decay: 0.008)
            for tooth in 0..<7 {
                let time = 0.032 + Double(tooth) * 0.019
                out.strike(at: time, level: 0.42, decay: 0.0018, brightness: 0.7, seed: 20 + tooth)
            }
            out.strike(at: 0.175, level: 0.8, decay: 0.008, brightness: 0.25, seed: 30)
            peak = 0.80
        case .backspace:    // double ratchet clack
            out = Canvas(seconds: 0.11)
            out.strike(at: 0, level: 0.8, decay: 0.0025, brightness: 0.65, seed: 6)
            out.strike(at: 0.032, level: 1.0, decay: 0.004, brightness: 0.45, seed: 7)
            out.ring(at: 0.032, [760, 1320, 2210], level: 0.35, decay: 0.008)
            peak = 0.70
        case .escape:       // thin metal release catch
            out = Canvas(seconds: 0.16)
            out.strike(at: 0, level: 0.8, decay: 0.0015, brightness: 1.0, seed: 8)
            out.ring(at: 0, [3150, 4720, 7030], level: 0.45, decay: 0.028)
            peak = 0.62
        case .shift:        // heavy basket shift: dull, weighty
            out = Canvas(seconds: 0.11)
            out.strike(at: 0, level: 1.0, decay: 0.009, brightness: 0.18, seed: 9)
            out.ring(at: 0, [155, 265, 710], level: 0.5, decay: 0.013)
            peak = 0.64
        case .command:      // margin stop: hard clank
            out = Canvas(seconds: 0.13)
            out.strike(at: 0, level: 1.0, decay: 0.0035, brightness: 0.6, seed: 10)
            out.ring(at: 0, [640, 1130, 1690, 2870], level: 0.45, decay: 0.020)
            peak = 0.70
        case .option:       // small lever flick
            out = Canvas(seconds: 0.07)
            out.strike(at: 0, level: 0.6, decay: 0.0015, brightness: 0.7, seed: 11)
            out.strike(at: 0.016, level: 0.9, decay: 0.002, brightness: 0.8, seed: 12)
            out.ring(at: 0.016, [1240, 2650], level: 0.3, decay: 0.006)
            peak = 0.56
        case .modifier:
            out = Canvas(seconds: 0.07)
            out.strike(at: 0, level: 1.0, decay: 0.003, brightness: 0.4, seed: 13)
            out.ring(at: 0, [480, 1480], level: 0.35, decay: 0.008)
            peak = 0.50
        }
        return out.finish(peak: peak)
    }

    private struct Canvas {
        var samples: [Double]

        init(seconds: Double) {
            samples = [Double](repeating: 0, count: Int(seconds * rate))
        }

        /// Decaying noise burst. Higher `brightness` removes more of the low end
        /// and lets more of the top through.
        mutating func strike(at time: Double, level: Double, decay: Double, brightness: Double, seed: Int) {
            let start = Int(time * rate)
            var low = 0.0, floor = 0.0
            for i in start..<samples.count {
                let t = Double(i - start) / rate
                if t > decay * 8 { break }
                let white = Voicing.noise(UInt64(seed * 100_000 + i - start))
                low += (0.08 + 0.85 * brightness) * (white - low)
                floor += (0.01 + 0.2 * brightness) * (low - floor)
                samples[i] += (low - floor) * exp(-t / decay) * level
            }
        }

        /// Damped partials; higher ones die sooner, as in struck metal.
        mutating func ring(at time: Double, _ frequencies: [Double], level: Double, decay: Double) {
            let start = Int(time * rate)
            for (n, frequency) in frequencies.enumerated() {
                let partial = level / Double(n + 1).squareRoot()
                let life = decay / (1 + 0.35 * Double(n))
                for i in start..<samples.count {
                    let t = Double(i - start) / rate
                    samples[i] += sin(2 * .pi * frequency * t) * exp(-t / life) * partial
                }
            }
        }

        func finish(peak: Double) -> [Float] {
            let top = samples.map(abs).max() ?? 1
            let length = Double(samples.count) / rate
            return samples.enumerated().map { i, value in
                let t = Double(i) / rate
                let fade = min(1, t / 0.0002) * min(1, (length - t) / 0.01)
                return Float(value / max(top, 1e-9) * peak * fade)
            }
        }
    }
}
