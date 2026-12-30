import Foundation

public struct ShadowingWordToken: Identifiable, Equatable, Sendable {
    public let id: Int
    public let display: String
    public let isMatched: Bool

    public init(id: Int, display: String, isMatched: Bool) {
        self.id = id
        self.display = display
        self.isMatched = isMatched
    }
}

public struct ShadowingEvaluation: Equatable, Sendable {
    public let scorePercent: Int
    public let tokens: [ShadowingWordToken]
    public let recognizedText: String
    public let feedback: String

    public init(scorePercent: Int, tokens: [ShadowingWordToken], recognizedText: String, feedback: String) {
        self.scorePercent = scorePercent
        self.tokens = tokens
        self.recognizedText = recognizedText
        self.feedback = feedback
    }
}

/// Evaluates spoken German recognition transcripts against a target sentence or word.
public struct PronunciationScorer: Sendable {
    private let checker = SpellingChecker()

    public init() {}

    public func evaluate(target: String, recognized: String) -> ShadowingEvaluation {
        let displayWords = target
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        let spokenWords = tokenizeNormalized(recognized)
        guard !displayWords.isEmpty else {
            return ShadowingEvaluation(scorePercent: 0, tokens: [], recognizedText: recognized, feedback: "暂无目标文本")
        }

        if spokenWords.isEmpty {
            let emptyTokens = displayWords.enumerated().map {
                ShadowingWordToken(id: $0.offset, display: $0.element, isMatched: false)
            }
            return ShadowingEvaluation(
                scorePercent: 0,
                tokens: emptyTokens,
                recognizedText: recognized,
                feedback: "未检测到清晰语音，请靠近麦克风再试一次"
            )
        }

        var remainingSpoken = spokenWords
        var matchedCount = 0
        var tokens: [ShadowingWordToken] = []

        for (index, rawWord) in displayWords.enumerated() {
            let normTarget = normalizeWord(rawWord)
            if normTarget.isEmpty {
                tokens.append(ShadowingWordToken(id: index, display: rawWord, isMatched: true))
                continue
            }

            if let exactIdx = remainingSpoken.firstIndex(of: normTarget) {
                matchedCount += 1
                remainingSpoken.remove(at: exactIdx)
                tokens.append(ShadowingWordToken(id: index, display: rawWord, isMatched: true))
            } else if let fuzzyIdx = remainingSpoken.firstIndex(where: { candidate in
                let maxAllowed = normTarget.count >= 6 ? 2 : (normTarget.count >= 4 ? 1 : 0)
                return maxAllowed > 0 && checker.levenshteinDistance(candidate, normTarget) <= maxAllowed
            }) {
                matchedCount += 1
                remainingSpoken.remove(at: fuzzyIdx)
                tokens.append(ShadowingWordToken(id: index, display: rawWord, isMatched: true))
            } else {
                tokens.append(ShadowingWordToken(id: index, display: rawWord, isMatched: false))
            }
        }

        let scorableTotal = max(1, displayWords.filter { !normalizeWord($0).isEmpty }.count)
        let score = min(100, Int(round(Double(matchedCount) / Double(scorableTotal) * 100.0)))

        let feedback: String
        switch score {
        case 90...100:
            feedback = "发音非常标准！Ausgezeichnet!"
        case 70..<90:
            feedback = "很棒！再留意红色标出的个别单词重音"
        case 45..<70:
            feedback = "能听懂大意，建议先点 0.55x 超慢速听一遍再跟读"
        default:
            feedback = "再慢一点、逐个音节清晰读出来试试！"
        }

        return ShadowingEvaluation(
            scorePercent: score,
            tokens: tokens,
            recognizedText: recognized,
            feedback: feedback
        )
    }

    private func tokenizeNormalized(_ text: String) -> [String] {
        text
            .split(whereSeparator: { $0.isWhitespace })
            .map { normalizeWord(String($0)) }
            .filter { !$0.isEmpty }
    }

    private func normalizeWord(_ word: String) -> String {
        let lowered = word.lowercased()
            .replacingOccurrences(of: "ß", with: "ss")
        return String(lowered.unicodeScalars.filter { CharacterSet.letters.contains($0) || CharacterSet.decimalDigits.contains($0) })
    }
}
