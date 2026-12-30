import Foundation

public enum SpeechSpeedPreset: String, Codable, CaseIterable, Identifiable, Sendable {
    case kidsSlow = "0.55x"
    case learningSlow = "0.72x"
    case normal = "1.0x"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .kidsSlow: return "启蒙超慢 (0.55x)"
        case .learningSlow: return "慢速跟读 (0.72x)"
        case .normal: return "标准语速 (1.0x)"
        }
    }

    public var shortLabel: String { rawValue }

    /// Maps preset to AVSpeechUtterance rate (where ~0.48 is natural German normal speed on iOS).
    public var utteranceRate: Float {
        switch self {
        case .kidsSlow: return 0.30
        case .learningSlow: return 0.38
        case .normal: return 0.48
        }
    }
}

public enum AppAppearanceMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
}

public enum ReaderFontScale: String, Codable, CaseIterable, Identifiable, Sendable {
    case standard
    case large
    case extraLarge

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .standard: return "标准"
        case .large: return "偏大"
        case .extraLarge: return "超大"
        }
    }

    public var scaleFactor: Double {
        switch self {
        case .standard: return 1.0
        case .large: return 1.16
        case .extraLarge: return 1.32
        }
    }
}

/// Splits German words into syllables for the German elementary school "Silbenmethode"
/// (alternating blue/red syllable coloring).
public struct GermanSyllabifier: Sendable {
    private static let vowels: Set<Character> = [
        "a", "e", "i", "o", "u", "ä", "ö", "ü", "y",
        "A", "E", "I", "O", "U", "Ä", "Ö", "Ü", "Y"
    ]

    private static let diphthongs: Set<String> = [
        "ei", "ai", "au", "eu", "äu", "ie"
    ]

    private static let inseparableOnsets: Set<String> = [
        "sch", "ch", "ck", "ph", "th", "pf", "sp", "st", "qu",
        "bl", "br", "dr", "fl", "fr", "gl", "gr", "kl", "kn", "kr", "pl", "pr", "tr", "zw"
    ]

    /// High-accuracy dictionary overrides for common compounds and textbook words.
    private static let overrides: [String: [String]] = [
        "vorlesung": ["Vor", "le", "sung"],
        "krankenversicherung": ["Kran", "ken", "ver", "si", "che", "rung"],
        "vorstellungsgespräch": ["Vor", "stel", "lungs", "ge", "spräch"],
        "aufenthaltstitel": ["Auf", "ent", "halts", "ti", "tel"],
        "wohnungsgeberbestätigung": ["Woh", "nungs", "ge", "ber", "be", "stä", "ti", "gung"],
        "universitätsbibliothek": ["U", "ni", "ver", "si", "täts", "bi", "blio", "thek"],
        "verantwortung": ["Ver", "ant", "wor", "tung"],
        "arbeitsvertrag": ["Ar", "beits", "ver", "trag"],
        "mietvertrag": ["Miet", "ver", "trag"],
        "stadtmusikanten": ["Stadt", "mu", "si", "kan", "ten"],
        "sprechstunde": ["Sprech", "stun", "de"],
        "nebenkosten": ["Ne", "ben", "kos", "ten"],
        "bewerbung": ["Be", "wer", "bung"],
        "lebenslauf": ["Le", "bens", "lauf"],
        "anschreiben": ["An", "schrei", "ben"],
        "überstunde": ["Ü", "ber", "stun", "de"],
        "überstunden": ["Ü", "ber", "stun", "den"],
        "verabredung": ["Ver", "ab", "re", "dung"],
        "kleinigkeit": ["Klei", "nig", "keit"],
        "gleichzeitig": ["Gleich", "zei", "tig"],
        "hausarbeit": ["Haus", "ar", "beit"],
        "anmeldung": ["An", "mel", "dung"],
        "besprechung": ["Be", "spre", "chung"],
        "abteilung": ["Ab", "tei", "lung"],
        "probezeit": ["Pro", "be", "zeit"],
        "deutschland": ["Deutsch", "land"],
        "frühstück": ["Früh", "stück"],
        "wochenende": ["Wo", "chen", "en", "de"],
        "eigentlich": ["Ei", "gent", "lich"],
        "überhaupt": ["Ü", "ber", "haupt"],
        "gemütlich": ["Ge", "müt", "lich"],
        "sympathisch": ["Sym", "pa", "thisch"],
        "handyvertrag": ["Han", "dy", "ver", "trag"],
        "prüfung": ["Prü", "fung"],
        "prüfungen": ["Prü", "fun", "gen"],
        "stipendium": ["Sti", "pen", "di", "um"],
        "bibliothek": ["Bi", "blio", "thek"],
        "gymnasium": ["Gym", "na", "si", "um"],
        "kaltmiete": ["Kalt", "mie", "te"],
        "warmmiete": ["Warm", "mie", "te"],
        "wohnungssuche": ["Woh", "nungs", "su", "che"]
    ]

    public init() {}

    public func syllabifyWord(_ word: String) -> [String] {
        guard word.count > 2 else { return [word] }

        let lowered = word.lowercased()
        if let preset = Self.overrides[lowered] {
            return matchOriginalCase(original: word, syllables: preset)
        }

        let chars = Array(word)
        let lowerChars = Array(lowered)

        // Locate vowel nucleus ranges
        var nuclei: [(start: Int, end: Int)] = []
        var i = 0
        while i < lowerChars.count {
            if Self.vowels.contains(lowerChars[i]) {
                let start = i
                if i + 1 < lowerChars.count {
                    let pair = String(lowerChars[i...i + 1])
                    if Self.diphthongs.contains(pair) {
                        i += 1
                    }
                }
                nuclei.append((start, i))
            }
            i += 1
        }

        guard nuclei.count > 1 else { return [word] }

        var splitPoints: [Int] = []
        for idx in 0..<(nuclei.count - 1) {
            let leftEnd = nuclei[idx].end
            let rightStart = nuclei[idx + 1].start
            let clusterStart = leftEnd + 1
            let clusterLen = rightStart - clusterStart

            if clusterLen <= 0 {
                splitPoints.append(rightStart)
            } else if clusterLen == 1 {
                splitPoints.append(clusterStart)
            } else {
                let cluster = String(lowerChars[clusterStart..<rightStart])
                if clusterLen == 3 && cluster == "sch" {
                    splitPoints.append(clusterStart)
                } else if clusterLen == 2 && Self.inseparableOnsets.contains(cluster) {
                    // Keep digraphs like ch, ck, sch, st together at syllable onset unless doubled
                    splitPoints.append(clusterStart)
                } else {
                    // Check if last 2 or 3 chars form a legal German onset
                    let last3 = clusterLen >= 3 ? String(lowerChars[(rightStart - 3)..<rightStart]) : ""
                    let last2 = String(lowerChars[(rightStart - 2)..<rightStart])
                    if last3 == "sch" && clusterLen > 3 {
                        splitPoints.append(rightStart - 3)
                    } else if Self.inseparableOnsets.contains(last2) && clusterLen > 2 {
                        splitPoints.append(rightStart - 2)
                    } else {
                        splitPoints.append(rightStart - 1)
                    }
                }
            }
        }

        var result: [String] = []
        var cursor = 0
        for point in splitPoints where point > cursor && point < chars.count {
            result.append(String(chars[cursor..<point]))
            cursor = point
        }
        if cursor < chars.count {
            result.append(String(chars[cursor..<chars.count]))
        }
        return result.isEmpty ? [word] : result
    }

    private func matchOriginalCase(original: String, syllables: [String]) -> [String] {
        guard let first = original.first else { return syllables }
        if first.isLowercase {
            return syllables.map { $0.lowercased() }
        }
        return syllables
    }
}
