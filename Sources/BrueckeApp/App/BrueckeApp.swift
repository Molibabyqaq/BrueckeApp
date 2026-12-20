import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@main
struct BrueckeApp: App {
    let modelContainer: ModelContainer
    @State private var speechService = SpeechService()
    @State private var appSettings = AppSettings()

    init() {
        do {
            let schema = Schema([
                WordDeck.self,
                WordEntry.self,
                ReviewCard.self,
                StudyLog.self
            ])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container

            SeedImporter.importIfNeeded(into: container.mainContext)
        } catch {
            fatalError("无法初始化 SwiftData 存储：\(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(speechService)
                .environment(appSettings)
        }
        .modelContainer(modelContainer)
    }
}
