/// Which family of sound a key uses. Raw values are the file names used by sound packs.
public enum KeyCategory: String, CaseIterable, Sendable {
    case standard, space, enter, backspace, escape, shift, command, option
    /// Control, fn and caps lock.
    case modifier
}

/// Physical location of a key. `x` runs 0 (left edge) to 1 (right edge);
/// `row` runs 0 (function row) to 5 (space bar row).
public struct KeyInfo: Sendable, Equatable {
    public let code: UInt16
    public let category: KeyCategory
    public let x: Double
    public let row: Int
}

/// macOS virtual key codes describe physical positions, so this works
/// the same under QWERTY, Dvorak, or any other input layout.
public enum KeyMap {
    private static let mainWidth = 15.0

    public static let all: [UInt16: KeyInfo] = {
        var map: [UInt16: KeyInfo] = [:]

        // Each entry is (key code, width in key units), laid out left to right.
        func row(_ index: Int, from start: Double = 0, _ keys: [(UInt16, Double)]) {
            var cursor = start
            for (code, width) in keys {
                let x = min(1, (cursor + width / 2) / mainWidth)
                map[code] = KeyInfo(code: code, category: category(for: code), x: x, row: index)
                cursor += width
            }
        }
        func units(_ codes: [UInt16]) -> [(UInt16, Double)] { codes.map { ($0, 1.0) } }

        row(0, [(53, 1.5)] + units([122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111]))
        row(1, units([50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24]) + [(51, 2)])
        row(2, [(48, 1.5)] + units([12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30]) + [(42, 1.5)])
        row(3, [(57, 1.75)] + units([0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39]) + [(36, 2.25)])
        row(4, [(56, 2.25)] + units([6, 7, 8, 9, 11, 45, 46, 43, 47, 44]) + [(60, 2.75)])
        row(5, [(63, 1), (59, 1), (58, 1), (55, 1.25), (49, 5), (54, 1.25), (61, 1),
                (123, 1), (125, 1), (124, 1)])
        row(4, from: 12.5, [(126, 1)])   // up arrow
        row(5, from: 10.5, [(62, 1)])    // right control (external keyboards)

        // Navigation cluster and numeric keypad sit at the far right.
        row(1, from: 14, units([114, 115, 116]))
        row(2, from: 14, units([117, 119, 121]))
        row(1, from: 14, units([71, 81, 75, 67]))
        row(2, from: 14, units([89, 91, 92, 78]))
        row(3, from: 14, units([86, 87, 88, 69]))
        row(4, from: 14, units([83, 84, 85, 76]))
        row(5, from: 14, units([82, 65]))
        return map
    }()

    public static func category(for code: UInt16) -> KeyCategory {
        switch code {
        case 49: return .space
        case 36, 76: return .enter          // return, keypad enter
        case 51, 117: return .backspace     // delete, forward delete
        case 53: return .escape
        case 56, 60: return .shift
        case 54, 55: return .command
        case 58, 61: return .option
        case 57, 59, 62, 63: return .modifier
        default: return .standard
        }
    }

    /// Unknown keys (media keys, ISO extras) get a centred standard sound.
    public static func info(for code: UInt16) -> KeyInfo {
        all[code] ?? KeyInfo(code: code, category: category(for: code), x: 0.5, row: 3)
    }
}
