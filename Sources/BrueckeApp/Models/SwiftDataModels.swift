import Foundation
import SwiftData
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@Model
final class WordDeck {
    @Attribute(.unique) var id: String
    var title: String
    var subtitle: String
    var scenarioRaw: String
    var levelRange: String
    var iconName: String
    var sortOrder: Int

    @Relationship(deleteRule: .cascade, inverse: \WordEntry.deck)
    var words: [WordEntry]

    init(
        id: String,
        title: String,
        subtitle: String,
        scenario: LearningScenario,
        levelRange: String,
        iconName: String,
        sortOrder: Int
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.scenarioRaw = scenario.rawValue
        self.levelRange = levelRange
        self.iconName = iconName
        self.sortOrder = sortOrder
        self.words = []
    }

    var scenario: LearningScenario {
        LearningScenario(rawValue: scenarioRaw) ?? .dailySpoken
    }
}

@Model
final class WordEntry {
    @Attribute(.unique) var id: String
    var german: String
    var genderRaw: String?
    var plural: String?
    var ipa: String
    var partOfSpeechRaw: String
    var levelRaw: String
    var scenarioRaw: String
    var genderRuleHint: String?
    var grammarForms: String?
    var chineseMeaning: String
    var englishAnchor: String
    var englishIPA: String
    var englishExtension: String
    var englishExtensionZH: String
    var bridgeTypeRaw: String
    var bridgeNote: String
    var falseFriendTrap: String?
    var exampleDE: String
    var exampleEN: String
    var exampleZH: String
    var isBookmarked: Bool
    var sortIndex: Int

    var deck: WordDeck?

    @Relationship(deleteRule: .cascade, inverse: \ReviewCard.word)
    var reviewCards: [ReviewCard]

    init(
        id: String,
        german: String,
        gender: GrammaticalGender?,
        plural: String?,
        ipa: String,
        partOfSpeech: PartOfSpeech,
        level: CEFRLevel,
        scenario: LearningScenario,
        genderRuleHint: String?,
        grammarForms: String?,
        chineseMeaning: String,
        englishAnchor: String,
        englishIPA: String,
        englishExtension: String,
        englishExtensionZH: String,
        bridgeType: BridgeType,
        bridgeNote: String,
        falseFriendTrap: String?,
        exampleDE: String,
        exampleEN: String,
        exampleZH: String,
        isBookmarked: Bool = false,
        sortIndex: Int = 0,
        deck: WordDeck? = nil
    ) {
        self.id = id
        self.german = german
        self.genderRaw = gender?.rawValue
        self.plural = plural
        self.ipa = ipa
        self.partOfSpeechRaw = partOfSpeech.rawValue
        self.levelRaw = level.rawValue
        self.scenarioRaw = scenario.rawValue
        self.genderRuleHint = genderRuleHint
        self.grammarForms = grammarForms
        self.chineseMeaning = chineseMeaning
        self.englishAnchor = englishAnchor
        self.englishIPA = englishIPA
        self.englishExtension = englishExtension
        self.englishExtensionZH = englishExtensionZH
        self.bridgeTypeRaw = bridgeType.rawValue
        self.bridgeNote = bridgeNote
        self.falseFriendTrap = falseFriendTrap
        self.exampleDE = exampleDE
        self.exampleEN = exampleEN
        self.exampleZH = exampleZH
        self.isBookmarked = isBookmarked
        self.sortIndex = sortIndex
        self.deck = deck
        self.reviewCards = []
    }

    var gender: GrammaticalGender? {
        guard let genderRaw else { return nil }
        return GrammaticalGender(rawValue: genderRaw)
    }

    var partOfSpeech: PartOfSpeech {
        PartOfSpeech(rawValue: partOfSpeechRaw) ?? .noun
    }

    var level: CEFRLevel {
        CEFRLevel(rawValue: levelRaw) ?? .a2
    }

    var scenario: LearningScenario {
        LearningScenario(rawValue: scenarioRaw) ?? .dailySpoken
    }

    var bridgeType: BridgeType {
        BridgeType(rawValue: bridgeTypeRaw) ?? .coreVocab
    }

    var germanWithArticle: String {
        if let gender {
            return "\(gender.article) \(german)"
        }
        return german
    }

    var maskedGerman: String {
        if gender != nil {
            return "___ \(german)"
        }
        return german
    }

    func card(for direction: StudyDirection) -> ReviewCard? {
        reviewCards.first { $0.directionRaw == direction.rawValue }
    }
}

@Model
final class ReviewCard {
    @Attribute(.unique) var id: String
    var directionRaw: String
    var stability: Double
    var difficulty: Double
    var reps: Int
    var lapses: Int
    var stateRaw: String
    var lastReviewDate: Date?
    var dueDate: Date

    var word: WordEntry?

    init(
        id: String,
        direction: StudyDirection,
        word: WordEntry?,
        dueDate: Date = Date()
    ) {
        self.id = id
        self.directionRaw = direction.rawValue
        self.stability = 0
        self.difficulty = 0
        self.reps = 0
        self.lapses = 0
        self.stateRaw = FSRSState.new.rawValue
        self.lastReviewDate = nil
        self.dueDate = dueDate
        self.word = word
    }

    var direction: StudyDirection {
        StudyDirection(rawValue: directionRaw) ?? .deToZh
    }

    var state: FSRSState {
        FSRSState(rawValue: stateRaw) ?? .new
    }

    var fsrsState: FSRSCardState {
        FSRSCardState(
            stability: stability,
            difficulty: difficulty,
            reps: reps,
            lapses: lapses,
            state: state,
            lastReview: lastReviewDate,
            due: dueDate
        )
    }

    func apply(_ updated: FSRSCardState) {
        self.stability = updated.stability
        self.difficulty = updated.difficulty
        self.reps = updated.reps
        self.lapses = updated.lapses
        self.stateRaw = updated.state.rawValue
        self.lastReviewDate = updated.lastReview
        self.dueDate = updated.due
    }

    var isMastered: Bool {
        state == .review && stability >= 14.0
    }

    var isDueNow: Bool {
        state != .new && dueDate <= Date()
    }
}

@Model
final class StudyLog {
    var id: UUID
    var wordId: String
    var directionRaw: String
    var ratingRaw: Int
    var isNewCard: Bool
    var sourceRaw: String // "flashcard" or "quiz"
    var reviewedAt: Date

    init(
        wordId: String,
        direction: StudyDirection,
        rating: FSRSRating,
        isNewCard: Bool,
        source: String = "flashcard",
        reviewedAt: Date = Date()
    ) {
        self.id = UUID()
        self.wordId = wordId
        self.directionRaw = direction.rawValue
        self.ratingRaw = rating.rawValue
        self.isNewCard = isNewCard
        self.sourceRaw = source
        self.reviewedAt = reviewedAt
    }
}
