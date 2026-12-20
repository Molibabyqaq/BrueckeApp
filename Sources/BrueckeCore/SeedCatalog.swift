import Foundation

public struct SeedCatalog: Codable, Sendable {
    public let version: Int
    public let decks: [SeedDeckDTO]
    public let words: [SeedWordDTO]

    public init(version: Int, decks: [SeedDeckDTO], words: [SeedWordDTO]) {
        self.version = version
        self.decks = decks
        self.words = words
    }
}

public struct SeedDeckDTO: Codable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let scenario: LearningScenario
    public let levelRange: String
    public let iconName: String
    public let sortOrder: Int
}

public struct SeedWordDTO: Codable, Identifiable, Sendable {
    public let id: String
    public let deckId: String
    public let german: String
    public let gender: GrammaticalGender?
    public let plural: String?
    public let ipa: String
    public let partOfSpeech: PartOfSpeech
    public let level: CEFRLevel
    public let scenario: LearningScenario
    public let genderRuleHint: String?
    public let grammarForms: String?
    public let chineseMeaning: String
    public let englishAnchor: String
    public let englishIPA: String
    public let englishExtension: String
    public let englishExtensionZH: String
    public let bridgeType: BridgeType
    public let bridgeNote: String
    public let falseFriendTrap: String?
    public let exampleDE: String
    public let exampleEN: String
    public let exampleZH: String
}

public enum SeedCatalogError: Error, LocalizedError {
    case missingResource
    case decodingFailed(Error)

    public var errorDescription: String? {
        switch self {
        case .missingResource:
            return "未找到内置词库文件 seed_vocabulary.json"
        case .decodingFailed(let error):
            return "词库解析失败：\(error.localizedDescription)"
        }
    }
}

public struct SeedCatalogLoader: Sendable {
    public init() {}

    public static func loadBundledCatalog() throws -> SeedCatalog {
        var candidateURL: URL?

        #if SWIFT_PACKAGE
        candidateURL = Bundle.module.url(forResource: "seed_vocabulary", withExtension: "json")
        #endif

        if candidateURL == nil {
            candidateURL = Bundle.main.url(forResource: "seed_vocabulary", withExtension: "json")
        }

        guard let url = candidateURL else {
            throw SeedCatalogError.missingResource
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(SeedCatalog.self, from: data)
        } catch {
            throw SeedCatalogError.decodingFailed(error)
        }
    }
}
