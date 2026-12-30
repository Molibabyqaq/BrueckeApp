import XCTest
@testable import BrueckeCore

final class BrueckeCoreTests: XCTestCase {

    // MARK: - FSRS-4.5 Tests

    func testFSRSNewCardIntervalsIncreaseAcrossRatings() {
        let engine = FSRSEngine(desiredRetention: 0.90)
        let card = FSRSCardState()
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let again = engine.schedule(card: card, rating: .again, now: now)
        let hard = engine.schedule(card: card, rating: .hard, now: now)
        let good = engine.schedule(card: card, rating: .good, now: now)
        let easy = engine.schedule(card: card, rating: .easy, now: now)

        XCTAssertLessThan(again.intervalSeconds, hard.intervalSeconds)
        XCTAssertLessThan(hard.intervalSeconds, good.intervalSeconds)
        XCTAssertLessThan(good.intervalSeconds, easy.intervalSeconds)
        XCTAssertEqual(again.updatedCard.lapses, 1)
        XCTAssertEqual(good.updatedCard.state, .review)
    }

    func testFSRSReviewRecallExtendsStability() {
        let engine = FSRSEngine(desiredRetention: 0.90)
        let day0 = Date(timeIntervalSince1970: 1_700_000_000)
        let first = engine.schedule(card: FSRSCardState(), rating: .good, now: day0)

        let day4 = day0.addingTimeInterval(4 * 86400)
        let second = engine.schedule(card: first.updatedCard, rating: .good, now: day4)

        XCTAssertGreaterThan(second.updatedCard.stability, first.updatedCard.stability)
        XCTAssertGreaterThan(second.intervalSeconds, first.intervalSeconds)
    }

    func testFSRSForgetMovesReviewCardToRelearning() {
        let engine = FSRSEngine(desiredRetention: 0.90)
        let day0 = Date(timeIntervalSince1970: 1_700_000_000)
        let first = engine.schedule(card: FSRSCardState(), rating: .good, now: day0)

        let day10 = day0.addingTimeInterval(10 * 86400)
        let forgotten = engine.schedule(card: first.updatedCard, rating: .again, now: day10)

        XCTAssertEqual(forgotten.updatedCard.state, .relearning)
        XCTAssertEqual(forgotten.updatedCard.lapses, 1)
        XCTAssertEqual(forgotten.formattedInterval, "10分钟")
    }

    // MARK: - SpellingChecker Tests

    func testGermanSpellingChecksExactAndArticleAndCapitalization() {
        let checker = SpellingChecker()

        XCTAssertEqual(
            checker.evaluateGerman(input: "Apfel", expectedWord: "Apfel", expectedArticle: "der", isNoun: true),
            .exact
        )
        XCTAssertEqual(
            checker.evaluateGerman(input: "der Apfel", expectedWord: "Apfel", expectedArticle: "der", isNoun: true),
            .exact
        )

        let lowerResult = checker.evaluateGerman(input: "apfel", expectedWord: "Apfel", expectedArticle: "der", isNoun: true)
        XCTAssertTrue(lowerResult.isPassing)
        if case .capitalizationReminder = lowerResult {
            // Expected
        } else {
            XCTFail("Expected capitalization reminder for lowercase German noun")
        }

        let wrongArticle = checker.evaluateGerman(input: "die Apfel", expectedWord: "Apfel", expectedArticle: "der", isNoun: true)
        XCTAssertFalse(wrongArticle.isPassing)
        if case .articleMismatch(_, let expectedArticle) = wrongArticle {
            XCTAssertEqual(expectedArticle, "der")
        } else {
            XCTFail("Expected article mismatch feedback")
        }
    }

    func testGermanUmlautReminder() {
        let checker = SpellingChecker()
        let missingUmlaut = checker.evaluateGerman(input: "Prufung", expectedWord: "Prüfung", expectedArticle: "die", isNoun: true)
        let digraphForm = checker.evaluateGerman(input: "Pruefung", expectedWord: "Prüfung", expectedArticle: "die", isNoun: true)

        if case .umlautReminder = missingUmlaut {} else {
            XCTFail("Expected umlaut reminder when omitting ü")
        }
        if case .umlautReminder = digraphForm {} else {
            XCTFail("Expected umlaut reminder when typing ue instead of ü")
        }
    }

    func testEnglishSpellingAcceptsSlashVariants() {
        let checker = SpellingChecker()
        XCTAssertEqual(checker.evaluateEnglish(input: "receive", expectedAnchor: "get / receive"), .exact)
        XCTAssertEqual(checker.evaluateEnglish(input: "GET", expectedAnchor: "get / receive"), .exact)
    }

    // MARK: - Seed Catalog Integrity Tests

    func testBundledSeedCatalogIntegrity() throws {
        let catalog = try SeedCatalogLoader.loadBundledCatalog()
        XCTAssertEqual(catalog.decks.count, 5)
        XCTAssertEqual(catalog.words.count, 100)

        let deckIds = Set(catalog.decks.map(\.id))
        let wordIds = Set(catalog.words.map(\.id))
        XCTAssertEqual(wordIds.count, catalog.words.count, "Word IDs must be unique")

        for word in catalog.words {
            XCTAssertTrue(deckIds.contains(word.deckId), "Unknown deckId: \(word.deckId)")
            XCTAssertFalse(word.chineseMeaning.isEmpty)
            XCTAssertFalse(word.englishAnchor.isEmpty)
            XCTAssertFalse(word.exampleDE.isEmpty)

            if word.partOfSpeech == .noun {
                XCTAssertNotNil(word.gender, "Noun \(word.german) must declare a grammatical gender")
            }
            if word.bridgeType == .falseFriend {
                XCTAssertNotNil(word.falseFriendTrap, "False friend \(word.german) must explain its trap")
            }
        }
    }

    // MARK: - German Silbenmethode Syllabifier Tests

    func testGermanSyllabifierSplitsCompoundsAndStandardWords() {
        let syllabifier = GermanSyllabifier()
        XCTAssertEqual(
            syllabifier.syllabifyWord("Krankenversicherung"),
            ["Kran", "ken", "ver", "si", "che", "rung"]
        )
        XCTAssertEqual(
            syllabifier.syllabifyWord("Vorlesung"),
            ["Vor", "le", "sung"]
        )
        XCTAssertEqual(
            syllabifier.syllabifyWord("wasser"),
            ["was", "ser"]
        )
        XCTAssertEqual(syllabifier.syllabifyWord("Tag"), ["Tag"])
    }

    // MARK: - Pronunciation Scorer Tests

    func testPronunciationScorerEvaluatesGermanShadowing() {
        let scorer = PronunciationScorer()
        let exact = scorer.evaluate(
            target: "Guten Morgen! Ich trinke Wasser.",
            recognized: "guten morgen ich trinke wasser"
        )
        XCTAssertEqual(exact.scorePercent, 100)
        XCTAssertTrue(exact.tokens.allSatisfy(\.isMatched))

        let partial = scorer.evaluate(
            target: "Ich freue mich sehr auf das Wochenende.",
            recognized: "Ich freue mich"
        )
        XCTAssertGreaterThan(partial.scorePercent, 30)
        XCTAssertLessThan(partial.scorePercent, 70)
    }

    // MARK: - Graded Readers Integrity Tests

    func testBundledGradedReadersIntegrity() throws {
        let stories = try GradedReadersLoader.loadBundledStories()
        let catalog = try SeedCatalogLoader.loadBundledCatalog()
        let validWordIds = Set(catalog.words.map(\.id))

        XCTAssertEqual(stories.count, 6)
        for story in stories {
            XCTAssertFalse(story.lines.isEmpty, "Story \(story.id) must have lines")
            for wid in story.keyWordIds {
                XCTAssertTrue(validWordIds.contains(wid), "Story \(story.id) references missing wordId \(wid)")
            }
        }
    }
}
