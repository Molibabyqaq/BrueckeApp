import Foundation

public enum FSRSState: String, Codable, Sendable {
    case new
    case learning
    case review
    case relearning
}

public enum FSRSRating: Int, Codable, CaseIterable, Identifiable, Sendable {
    case again = 1
    case hard = 2
    case good = 3
    case easy = 4

    public var id: Int { rawValue }

    public var chineseTitle: String {
        switch self {
        case .again: return "重来"
        case .hard: return "困难"
        case .good: return "良好"
        case .easy: return "简单"
        }
    }
}

public struct FSRSCardState: Codable, Equatable, Sendable {
    public var stability: Double
    public var difficulty: Double
    public var reps: Int
    public var lapses: Int
    public var state: FSRSState
    public var lastReview: Date?
    public var due: Date

    public init(
        stability: Double = 0,
        difficulty: Double = 0,
        reps: Int = 0,
        lapses: Int = 0,
        state: FSRSState = .new,
        lastReview: Date? = nil,
        due: Date = Date()
    ) {
        self.stability = stability
        self.difficulty = difficulty
        self.reps = reps
        self.lapses = lapses
        self.state = state
        self.lastReview = lastReview
        self.due = due
    }
}

public struct FSRSScheduleResult: Equatable, Sendable {
    public let rating: FSRSRating
    public let updatedCard: FSRSCardState
    public let intervalSeconds: TimeInterval
    public let formattedInterval: String

    public init(
        rating: FSRSRating,
        updatedCard: FSRSCardState,
        intervalSeconds: TimeInterval,
        formattedInterval: String
    ) {
        self.rating = rating
        self.updatedCard = updatedCard
        self.intervalSeconds = intervalSeconds
        self.formattedInterval = formattedInterval
    }
}

/// Pure Swift implementation of the FSRS-4.5 spaced repetition scheduler.
public struct FSRSEngine: Sendable {
    /// Default FSRS-4.5 parameters (17 weights).
    public static let defaultWeights: [Double] = [
        0.4872, 1.4003, 3.7145, 13.8206,
        5.1618, 1.2298, 0.8975, 0.0310,
        1.6474, 0.1367, 1.0461, 2.1072,
        0.0793, 0.3246, 1.5870, 0.2272,
        2.8755
    ]

    public let desiredRetention: Double
    public let maximumIntervalDays: Int
    public let weights: [Double]

    private let factor: Double = 19.0 / 81.0
    private let decay: Double = -0.5

    public init(
        desiredRetention: Double = 0.90,
        maximumIntervalDays: Int = 36500,
        weights: [Double] = FSRSEngine.defaultWeights
    ) {
        self.desiredRetention = min(max(desiredRetention, 0.75), 0.97)
        self.maximumIntervalDays = max(1, maximumIntervalDays)
        self.weights = weights.count == 17 ? weights : Self.defaultWeights
    }

    public func retrievability(elapsedDays: Double, stability: Double) -> Double {
        guard stability > 0 else { return 0 }
        let safeElapsed = max(0, elapsedDays)
        return pow(1.0 + factor * (safeElapsed / stability), decay)
    }

    public func previewAllRatings(for card: FSRSCardState, now: Date = Date()) -> [FSRSRating: FSRSScheduleResult] {
        var previews: [FSRSRating: FSRSScheduleResult] = [:]
        for rating in FSRSRating.allCases {
            previews[rating] = schedule(card: card, rating: rating, now: now)
        }
        return previews
    }

    public func schedule(card: FSRSCardState, rating: FSRSRating, now: Date = Date()) -> FSRSScheduleResult {
        var next = card
        next.reps += 1
        next.lastReview = now

        let intervalSeconds: TimeInterval

        switch card.state {
        case .new:
            let initS = initialStability(for: rating)
            let initD = initialDifficulty(for: rating)
            next.stability = initS
            next.difficulty = initD

            switch rating {
            case .again:
                next.state = .learning
                next.lapses += 1
                intervalSeconds = 10 * 60 // 10 minutes
            case .hard:
                next.state = .learning
                intervalSeconds = 12 * 3600 // 12 hours
            case .good:
                next.state = .review
                let days = nextIntervalDays(stability: initS)
                intervalSeconds = TimeInterval(days) * 86400
            case .easy:
                next.state = .review
                let days = max(nextIntervalDays(stability: initS), 4)
                intervalSeconds = TimeInterval(days) * 86400
            }

        case .learning, .relearning:
            let elapsedDays = elapsedDaysBetween(card.lastReview, and: now)
            let baseS = max(card.stability, initialStability(for: rating))
            let baseD = card.difficulty > 0 ? card.difficulty : initialDifficulty(for: rating)
            let r = retrievability(elapsedDays: elapsedDays, stability: baseS)

            next.difficulty = nextDifficulty(current: baseD, rating: rating)

            switch rating {
            case .again:
                next.state = .relearning
                next.lapses += 1
                next.stability = max(0.1, nextForgetStability(d: next.difficulty, s: baseS, r: r))
                intervalSeconds = 10 * 60
            case .hard:
                next.state = .learning
                next.stability = max(0.5, baseS)
                intervalSeconds = 12 * 3600
            case .good:
                next.state = .review
                let newS = max(baseS, nextRecallStability(d: next.difficulty, s: baseS, r: r, rating: .good))
                next.stability = newS
                let days = nextIntervalDays(stability: newS)
                intervalSeconds = TimeInterval(days) * 86400
            case .easy:
                next.state = .review
                let newS = max(baseS, nextRecallStability(d: next.difficulty, s: baseS, r: r, rating: .easy))
                next.stability = newS
                let days = max(nextIntervalDays(stability: newS), 4)
                intervalSeconds = TimeInterval(days) * 86400
            }

        case .review:
            let elapsedDays = max(0.0, elapsedDaysBetween(card.lastReview, and: now))
            let r = retrievability(elapsedDays: elapsedDays, stability: max(card.stability, 0.1))
            let updatedD = nextDifficulty(current: card.difficulty, rating: rating)
            next.difficulty = updatedD

            if rating == .again {
                next.lapses += 1
                next.state = .relearning
                next.stability = max(0.1, nextForgetStability(d: updatedD, s: card.stability, r: r))
                intervalSeconds = 10 * 60
            } else {
                next.state = .review
                let newS = nextRecallStability(d: updatedD, s: card.stability, r: r, rating: rating)
                next.stability = max(0.1, newS)
                let rawDays = nextIntervalDays(stability: next.stability)
                let adjustedDays: Int
                switch rating {
                case .hard:
                    adjustedDays = max(1, min(rawDays, max(1, Int(round(card.stability)))))
                case .good:
                    adjustedDays = max(1, rawDays)
                case .easy:
                    adjustedDays = max(rawDays, Int(round(card.stability)) + 2)
                case .again:
                    adjustedDays = 1
                }
                intervalSeconds = TimeInterval(min(adjustedDays, maximumIntervalDays)) * 86400
            }
        }

        next.due = now.addingTimeInterval(intervalSeconds)

        return FSRSScheduleResult(
            rating: rating,
            updatedCard: next,
            intervalSeconds: intervalSeconds,
            formattedInterval: Self.formatInterval(intervalSeconds)
        )
    }

    // MARK: - Internal FSRS Formulas

    private func initialStability(for rating: FSRSRating) -> Double {
        let index = max(0, min(3, rating.rawValue - 1))
        return max(0.1, weights[index])
    }

    private func initialDifficulty(for rating: FSRSRating) -> Double {
        let d = weights[4] - Double(rating.rawValue - 3) * weights[5]
        return clampDifficulty(d)
    }

    private func nextDifficulty(current d: Double, rating: FSRSRating) -> Double {
        let nextD = d - weights[6] * Double(rating.rawValue - 3)
        let meanReverted = weights[7] * initialDifficulty(for: .good) + (1.0 - weights[7]) * nextD
        return clampDifficulty(meanReverted)
    }

    private func nextRecallStability(d: Double, s: Double, r: Double, rating: FSRSRating) -> Double {
        let hardPenalty = rating == .hard ? weights[15] : 1.0
        let easyBonus = rating == .easy ? weights[16] : 1.0
        let multiplier = exp(weights[8])
            * (11.0 - d)
            * pow(max(s, 0.1), -weights[9])
            * (exp((1.0 - r) * weights[10]) - 1.0)
            * hardPenalty
            * easyBonus
        return s * (1.0 + multiplier)
    }

    private func nextForgetStability(d: Double, s: Double, r: Double) -> Double {
        let result = weights[11]
            * pow(d, -weights[12])
            * (pow(max(s, 0.1) + 1.0, weights[13]) - 1.0)
            * exp((1.0 - r) * weights[14])
        return min(result, s)
    }

    private func nextIntervalDays(stability: Double) -> Int {
        let interval = (stability / factor) * (pow(desiredRetention, 1.0 / decay) - 1.0)
        return max(1, min(maximumIntervalDays, Int(round(interval))))
    }

    private func clampDifficulty(_ value: Double) -> Double {
        min(max(value, 1.0), 10.0)
    }

    private func elapsedDaysBetween(_ previous: Date?, and now: Date) -> Double {
        guard let previous else { return 0 }
        return max(0, now.timeIntervalSince(previous) / 86400.0)
    }

    public static func formatInterval(_ seconds: TimeInterval) -> String {
        if seconds < 3600 {
            let minutes = max(1, Int(round(seconds / 60)))
            return "\(minutes)分钟"
        } else if seconds < 86400 {
            let hours = max(1, Int(round(seconds / 3600)))
            return "\(hours)小时"
        } else {
            let days = max(1, Int(round(seconds / 86400)))
            if days < 30 {
                return "\(days)天"
            } else if days < 365 {
                let months = Double(days) / 30.0
                if months < 10 {
                    return String(format: "%.1f个月", months)
                }
                return "\(Int(round(months)))个月"
            } else {
                let years = Double(days) / 365.0
                return String(format: "%.1f年", years)
            }
        }
    }
}
