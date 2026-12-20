import Foundation
import SwiftData
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@MainActor
enum SeedImporter {
    private static let importedVersionKey = "bruecke.seedCatalogVersion"

    static func importIfNeeded(into context: ModelContext) {
        do {
            let catalog = try SeedCatalogLoader.loadBundledCatalog()
            let existingWords = try context.fetch(FetchDescriptor<WordEntry>())
            let storedVersion = UserDefaults.standard.integer(forKey: importedVersionKey)

            if storedVersion >= catalog.version && !existingWords.isEmpty {
                return
            }

            let existingDecks = try context.fetch(FetchDescriptor<WordDeck>())
            var deckMap = Dictionary(uniqueKeysWithValues: existingDecks.map { ($0.id, $0) })
            let existingWordIds = Set(existingWords.map { $0.id })

            for dto in catalog.decks {
                if let existing = deckMap[dto.id] {
                    existing.title = dto.title
                    existing.subtitle = dto.subtitle
                    existing.levelRange = dto.levelRange
                    existing.sortOrder = dto.sortOrder
                } else {
                    let deck = WordDeck(
                        id: dto.id,
                        title: dto.title,
                        subtitle: dto.subtitle,
                        scenario: dto.scenario,
                        levelRange: dto.levelRange,
                        iconName: dto.iconName,
                        sortOrder: dto.sortOrder
                    )
                    context.insert(deck)
                    deckMap[dto.id] = deck
                }
            }

            for (index, dto) in catalog.words.enumerated() where !existingWordIds.contains(dto.id) {
                let word = WordEntry(
                    id: dto.id,
                    german: dto.german,
                    gender: dto.gender,
                    plural: dto.plural,
                    ipa: dto.ipa,
                    partOfSpeech: dto.partOfSpeech,
                    level: dto.level,
                    scenario: dto.scenario,
                    genderRuleHint: dto.genderRuleHint,
                    grammarForms: dto.grammarForms,
                    chineseMeaning: dto.chineseMeaning,
                    englishAnchor: dto.englishAnchor,
                    englishIPA: dto.englishIPA,
                    englishExtension: dto.englishExtension,
                    englishExtensionZH: dto.englishExtensionZH,
                    bridgeType: dto.bridgeType,
                    bridgeNote: dto.bridgeNote,
                    falseFriendTrap: dto.falseFriendTrap,
                    exampleDE: dto.exampleDE,
                    exampleEN: dto.exampleEN,
                    exampleZH: dto.exampleZH,
                    sortIndex: index,
                    deck: deckMap[dto.deckId]
                )
                context.insert(word)

                // Create primary German review card + secondary English review card
                let deCard = ReviewCard(id: "\(dto.id)_deToZh", direction: .deToZh, word: word)
                let enCard = ReviewCard(id: "\(dto.id)_zhToEn", direction: .zhToEn, word: word)
                context.insert(deCard)
                context.insert(enCard)
            }

            try context.save()
            UserDefaults.standard.set(catalog.version, forKey: importedVersionKey)
        } catch {
            print("[SeedImporter] Failed to import seed vocabulary: \(error)")
        }
    }

    static func ensureCard(
        for word: WordEntry,
        direction: StudyDirection,
        in context: ModelContext
    ) -> ReviewCard {
        if let existing = word.card(for: direction) {
            return existing
        }
        let card = ReviewCard(
            id: "\(word.id)_\(direction.rawValue)",
            direction: direction,
            word: word
        )
        context.insert(card)
        return card
    }
}
