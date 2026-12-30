import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct ReaderHubView: View {
    @Environment(AppSettings.self) private var settings
    @Query(sort: \WordDeck.sortOrder) private var decks: [WordDeck]
    @Query(sort: \WordEntry.sortIndex) private var words: [WordEntry]

    @State private var stories: [GradedStory] = []
    @State private var showListeningPlayer: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    listeningPlayerBanner
                    kidsMethodIntroCard

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("分级德语读本（慢速伴读 + 跟读打分）")
                                .font(.headline)
                            Spacer()
                            Text("\(stories.count) 篇")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 2)

                        ForEach(stories) { story in
                            NavigationLink {
                                StoryReaderView(story: story)
                            } label: {
                                storyCard(story)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(BrueckeTheme.groupedBackground)
            .navigationTitle("读本与磨耳朵")
            .onAppear {
                if stories.isEmpty {
                    stories = (try? GradedReadersLoader.loadBundledStories()) ?? []
                }
            }
            .sheet(isPresented: $showListeningPlayer) {
                ListeningPlayerView(decks: decks, allWords: words)
            }
        }
    }

    private var listeningPlayerBanner: some View {
        Button {
            showListeningPlayer = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 54, height: 54)
                    Image(systemName: "headphones")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("单词磨耳朵 · 随身听连播")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("0.55x 启蒙超慢 / 0.72x 慢速 · 德语→中文→英语→例句自动循环")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white)
            }
            .padding(16)
            .background(
                LinearGradient(
                    colors: [BrueckeTheme.masculineBlue, BrueckeTheme.modifierTeal],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private var kidsMethodIntroCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("德国小学语文启蒙法 · Silbenmethode", systemImage: "sparkles")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("蓝红音节")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(BrueckeTheme.feminineRed)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(BrueckeTheme.feminineRed.opacity(0.12), in: Capsule())
            }

            HStack(spacing: 10) {
                SyllableColoredText(
                    text: "Krankenversicherung",
                    enabled: true,
                    font: .title3.weight(.bold)
                )
                Text("→ 一眼拆解长词")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text("德国本地小学生通过「蓝红交替音节色」+「0.55x 超慢速朗读伴读」建立语感，点开下方任意读本即可体验。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func storyCard(_ story: GradedStory) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(storyAccent(story).opacity(0.15))
                    .frame(width: 52, height: 52)
                Image(systemName: story.iconName)
                    .font(.title2)
                    .foregroundStyle(storyAccent(story))
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    WordTagBadge(text: story.level.rawValue, color: storyAccent(story))
                    WordTagBadge(text: story.styleTag, color: .secondary)
                    Spacer()
                    Text("推荐 \(story.recommendedSpeed.shortLabel)")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Text(story.titleDE)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)

                Text(story.titleZH)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Text(story.subtitle)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func storyAccent(_ story: GradedStory) -> Color {
        switch story.level {
        case .a1: return BrueckeTheme.neuterGreen
        case .a2: return BrueckeTheme.masculineBlue
        default: return BrueckeTheme.pluralPurple
        }
    }
}
