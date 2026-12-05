import Foundation

/// The built-in voices: a typewriter and three thocky variants.
public enum SoundStyle: String, CaseIterable, Sendable {
    case typewriter = "Typewriter"
    case creamy = "Creamy"   // balanced, smooth
    case deep = "Deep"       // lower, fuller, longer
    case poppy = "Poppy"     // higher, tighter, more "pock"
}

/// Physical-style synthesis: a short burst of noise (the impact) rings a few
/// damped resonances (the case and keycap), plus a low thump for weight.
public enum Synth {
    public static let sampleRate = 48_000.0

    private struct Recipe {
        var thump: Double        // low fundamental, Hz
        var body: Double         // main resonance, Hz
        var cap: Double          // upper resonance, Hz
        var decay: Double        // ring time of the body, seconds
        var tick: Double         // level of the contact transient
        var level: Double        // peak
        var rattle: Double = 0   // delay of a second, softer hit (stabilisers); 0 = none
    }

    private static func recipe(_ category: KeyCategory) -> Recipe {
        switch category {
        case .standard:  return Recipe(thump: 140, body: 330, cap: 1100, decay: 0.016, tick: 0.16, level: 0.62)
        case .space:     return Recipe(thump: 78, body: 190, cap: 620, decay: 0.036, tick: 0.10, level: 0.85, rattle: 0.011)
        case .enter:     return Recipe(thump: 98, body: 240, cap: 820, decay: 0.032, tick: 0.18, level: 0.85, rattle: 0.008)
        case .backspace: return Recipe(thump: 120, body: 275, cap: 900, decay: 0.022, tick: 0.14, level: 0.72, rattle: 0.006)
        case .escape:    return Recipe(thump: 190, body: 480, cap: 1550, decay: 0.020, tick: 0.20, level: 0.66)
        case .shift:     return Recipe(thump: 108, body: 255, cap: 760, decay: 0.020, tick: 0.07, level: 0.56, rattle: 0.009)
        case .command:   return Recipe(thump: 88, body: 215, cap: 980, decay: 0.026, tick: 0.12, level: 0.68)
        case .option:    return Recipe(thump: 165, body: 400, cap: 840, decay: 0.014, tick: 0.09, level: 0.54)
        case .modifier:  return Recipe(thump: 130, body: 300, cap: 950, decay: 0.014, tick: 0.09, level: 0.50)
        }
    }

    public static func sample(_ category: KeyCategory, _ phase: KeyPhase, style: SoundStyle = .typewriter) -> [Float] {
        if style == .typewriter { return Typewriter.sample(category, phase) }
        var r = recipe(category)
        switch style {
        case .creamy, .typewriter:
            break
        case .deep:
            r.thump *= 0.8; r.body *= 0.74; r.cap *= 0.7; r.decay *= 1.35; r.tick *= 0.6
        case .poppy:
            r.thump *= 1.25; r.body *= 1.4; r.cap *= 1.3; r.decay *= 0.75; r.tick *= 1.4
        }
        if phase == .up {   // release: the stem topping out; higher, shorter, quieter
            r.thump *= 1.7; r.body *= 1.55; r.cap *= 1.35
            r.decay *= 0.55
            r.tick *= 0.6
            r.level *= 0.3
            r.rattle = 0
        }

        let count = Int((r.decay * 6 + r.rattle) * sampleRate)

        // Impact: two bursts of noise, the second only for stabilised keys.
        var excitation = [Double](repeating: 0, count: count)
        var soft = 0.0
        for i in 0..<count {
            let t = Double(i) / sampleRate
            soft += 0.35 * (Voicing.noise(UInt64(i) &+ 5000) - soft)
            var envelope = exp(-t / 0.0018)
            if r.rattle > 0 && t >= r.rattle { envelope += 0.35 * exp(-(t - r.rattle) / 0.0015) }
            excitation[i] = soft * envelope
        }

        let body = normalized(resonate(excitation, frequency: r.body, decay: r.decay))
        let cap = normalized(resonate(excitation, frequency: r.cap, decay: r.decay * 0.3))
        let tick = normalized(excitation)

        var mix = [Double](repeating: 0, count: count)
        var phaseAngle = 0.0
        for i in 0..<count {
            let t = Double(i) / sampleRate
            // The thump starts slightly high and settles, like a struck plate.
            phaseAngle += 2 * .pi * r.thump * (1 + 0.5 * exp(-t / 0.004)) / sampleRate
            let thump = sin(phaseAngle) * exp(-t / (r.decay * 0.9))
            mix[i] = body[i] * 0.75 + thump * 0.7 + cap[i] * 0.22 + tick[i] * r.tick
        }

        let length = Double(count) / sampleRate
        return normalized(mix).enumerated().map { i, value in
            let t = Double(i) / sampleRate
            let fade = min(1, t / 0.0006) * min(1, (length - t) / 0.008)   // no pops
            return Float(value * fade * r.level)
        }
    }

    /// Two-pole resonator whose ring dies away with time constant `decay`.
    private static func resonate(_ input: [Double], frequency: Double, decay: Double) -> [Double] {
        let radius = exp(-1 / (decay * sampleRate))
        let a1 = 2 * radius * cos(2 * .pi * frequency / sampleRate)
        let a2 = -radius * radius
        var y1 = 0.0, y2 = 0.0
        return input.map { x in
            let y = x + a1 * y1 + a2 * y2
            y2 = y1
            y1 = y
            return y
        }
    }

    private static func normalized(_ samples: [Double]) -> [Double] {
        let peak = samples.map(abs).max() ?? 0
        return peak > 0 ? samples.map { $0 / peak } : samples
    }
}
