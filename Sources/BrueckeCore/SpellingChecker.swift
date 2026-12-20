import Foundation

public enum SpellingFeedback: Equatable, Sendable {
    case exact
    case capitalizationReminder(expected: String)
    case umlautReminder(expected: String, hint: String)
    case articleMismatch(expectedFull: String, expectedArticle: String)
    case incorrect(expected: String, distance: Int)

    public var isPassing: Bool {
        switch self {
        case .exact, .capitalizationReminder:
            return true
        case .umlautReminder, .articleMismatch, .incorrect:
            return false
        }
    }

    public var message: String {
        switch self {
        case .exact:
            return "完全正确！"
        case .capitalizationReminder(let expected):
            return "拼写正确！记得德语名词首字母必须大写：\(expected)"
        case .umlautReminder(let expected, let hint):
            return "非常接近！注意变音或 ß 拼写：\(expected)（\(hint)）"
        case .articleMismatch(let expectedFull, let expectedArticle):
            return "词干拼对了，但冠词应为 \(expectedArticle)：\(expectedFull)"
        case .incorrect(let expected, let distance):
            if distance <= 2 {
                return "差一点点！正确拼写为：\(expected)"
            }
            return "正确拼写为：\(expected)"
        }
    }
}

public struct SpellingChecker: Sendable {
    public init() {}

    /// Evaluates a user's German spelling input against the expected target word.
    /// Accepts either bare word ("Apfel") or article + word ("der Apfel") for nouns.
    public func evaluateGerman(
        input: String,
        expectedWord: String,
        expectedArticle: String?,
        isNoun: Bool
    ) -> SpellingFeedback {
        let trimmedInput = normalizeSpaces(input)
        let trimmedTarget = normalizeSpaces(expectedWord)
        let expectedFull = expectedArticle.map { "\($0) \(trimmedTarget)" } ?? trimmedTarget

        guard !trimmedInput.isEmpty else {
            return .incorrect(expected: expectedFull, distance: trimmedTarget.count)
        }

        let (inputArticle, inputBody) = splitArticleIfPresent(trimmedInput)

        // Check article mismatch if user explicitly typed a German article for a noun
        if isNoun, let expectedArticle, let inputArticle {
            if inputArticle.lowercased() != expectedArticle.lowercased() {
                if inputBody.lowercased() == trimmedTarget.lowercased() {
                    return .articleMismatch(expectedFull: expectedFull, expectedArticle: expectedArticle)
                }
            }
        }

        let candidate = (isNoun && inputArticle != nil) ? inputBody : trimmedInput

        // 1. Exact match
        if candidate == trimmedTarget {
            return .exact
        }

        // 2. Case-only difference
        if candidate.lowercased() == trimmedTarget.lowercased() {
            if isNoun {
                return .capitalizationReminder(expected: expectedFull)
            } else {
                return .exact
            }
        }

        // 3. Umlaut / Eszett mismatch (e.g., "Apfel" vs "Äpfel" or "Aepfel" vs "Äpfel" or "ss" vs "ß")
        if foldGermanDiacritics(candidate).lowercased() == foldGermanDiacritics(trimmedTarget).lowercased()
            || expandGermanUmlauts(candidate).lowercased() == expandGermanUmlauts(trimmedTarget).lowercased() {
            return .umlautReminder(
                expected: expectedFull,
                hint: "善用输入框上方 ä ö ü ß 快捷按键"
            )
        }

        let dist = levenshteinDistance(candidate.lowercased(), trimmedTarget.lowercased())
        return .incorrect(expected: expectedFull, distance: dist)
    }

    /// Evaluates English spelling (case-insensitive, supports multiple slash-separated accepted meanings).
    public func evaluateEnglish(input: String, expectedAnchor: String) -> SpellingFeedback {
        let normalizedInput = normalizeSpaces(input).lowercased()
        let accepted = expectedAnchor
            .split(separator: "/")
            .map { normalizeSpaces(String($0)).lowercased() }

        guard !normalizedInput.isEmpty else {
            return .incorrect(expected: expectedAnchor, distance: expectedAnchor.count)
        }

        if accepted.contains(normalizedInput) {
            return .exact
        }

        let minDist = accepted
            .map { levenshteinDistance(normalizedInput, $0) }
            .min() ?? normalizedInput.count

        return .incorrect(expected: expectedAnchor, distance: minDist)
    }

    // MARK: - Helpers

    private func normalizeSpaces(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    private func splitArticleIfPresent(_ text: String) -> (String?, String) {
        let parts = text.split(separator: " ", maxSplits: 1)
        guard parts.count == 2 else { return (nil, text) }
        let first = String(parts[0])
        let knownArticles: Set<String> = ["der", "die", "das"]
        if knownArticles.contains(first.lowercased()) {
            return (first, String(parts[1]))
        }
        return (nil, text)
    }

    private func foldGermanDiacritics(_ text: String) -> String {
        text
            .replacingOccurrences(of: "ä", with: "a")
            .replacingOccurrences(of: "ö", with: "o")
            .replacingOccurrences(of: "ü", with: "u")
            .replacingOccurrences(of: "Ä", with: "A")
            .replacingOccurrences(of: "Ö", with: "O")
            .replacingOccurrences(of: "Ü", with: "U")
            .replacingOccurrences(of: "ß", with: "ss")
    }

    private func expandGermanUmlauts(_ text: String) -> String {
        text
            .replacingOccurrences(of: "ä", with: "ae")
            .replacingOccurrences(of: "ö", with: "oe")
            .replacingOccurrences(of: "ü", with: "ue")
            .replacingOccurrences(of: "Ä", with: "Ae")
            .replacingOccurrences(of: "Ö", with: "Oe")
            .replacingOccurrences(of: "Ü", with: "Ue")
            .replacingOccurrences(of: "ß", with: "ss")
    }

    public func levenshteinDistance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }

        var previous = Array(0...b.count)
        var current = Array(repeating: 0, count: b.count + 1)

        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(
                    previous[j] + 1,
                    current[j - 1] + 1,
                    previous[j - 1] + cost
                )
            }
            swap(&previous, &current)
        }
        return previous[b.count]
    }
}
