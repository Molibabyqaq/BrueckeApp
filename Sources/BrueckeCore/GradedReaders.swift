import Foundation

public struct GradedReadersCatalog: Codable, Sendable {
    public let version: Int
    public let stories: [GradedStory]
}

public struct GradedStory: Codable, Identifiable, Sendable {
    public let id: String
    public let titleDE: String
    public let titleZH: String
    public let subtitle: String
    public let level: CEFRLevel
    public let styleTag: String
    public let iconName: String
    public let recommendedSpeed: SpeechSpeedPreset
    public let kidsMethodTip: String
    public let keyWordIds: [String]
    public let lines: [StoryLine]
}

public struct StoryLine: Codable, Identifiable, Sendable {
    public let id: String
    public let speaker: String?
    public let german: String
    public let english: String
    public let chinese: String
    public let note: String?
}

public struct GradedReadersLoader: Sendable {
    public static func loadBundledStories() throws -> [GradedStory] {
        var candidateURL: URL?
        #if SWIFT_PACKAGE
        candidateURL = Bundle.module.url(forResource: "graded_readers", withExtension: "json")
        #endif
        if candidateURL == nil {
            candidateURL = Bundle.main.url(forResource: "graded_readers", withExtension: "json")
        }
        guard let url = candidateURL else {
            throw SeedCatalogError.missingResource
        }
        let data = try Data(contentsOf: url)
        let catalog = try JSONDecoder().decode(GradedReadersCatalog.self, from: data)
        return catalog.stories
    }
}
