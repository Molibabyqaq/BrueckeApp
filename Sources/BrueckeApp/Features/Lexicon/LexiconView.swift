import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

private enum LexiconFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case mistakes = "错词本"
    case bookmarked = "生词本"
    case falseFriends = "假朋友"
    case dailySpoken = "日常口语"
    case studyGermany = "德国留学"
    case workGermany = "德国职场"
    case cognates = "英德同源"

    var id: String { rawValue }
}

struct LexiconView: View {
    @Query(sort: \WordDeck.sortOrder) private var decks: [WordDeck]
    @Query(sort: \WordEntry.sortIndex) private var words: [WordEntry]

    @State private var searchText: String = ""
    @State private var selectedFilter: LexiconFilter = .all
    @State private var activeSession: StudySessionConfig?

    var body: some View {
        NavigationStack {
            List {
                if searchText.isEmpty && selectedFilter == .all {
                    Section("A1–A2 核心词书（持续扩充至 C1）") {
                        ForEach(decks) { deck in
                            deckRow(deck)
                        }
                    }
                }

                Section {
                    filterChipsRow
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowBackground(Color.clear)

                    ForEach(filteredWords) { word in
                        NavigationLink {
                            WordDetailView(word: word)
                        } label: {
                            wordRow(word)
                        }
                    }
                } header: {
                    HStack {
                        Text("词条列表（\(filteredWords.count)）")
                        Spacer()
                        if (selectedFilter == .mistakes || selectedFilter == .bookmarked) && !filteredWords.isEmpty {
                            Button("一键专练") {
                                activeSession = StudySessionConfig(
                                    title: selectedFilter.rawValue + "专练",
                                    direction: .deToZh,
                                    wordIds: filteredWords.map(\.id)
                                )
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("词库")
            .searchable(text: $searchText, prompt: "搜德语、英语或中文释义...")
            .fullScreenCover(item: $activeSession) { config in
                FlashcardSessionView(config: config)
            }
        }
    }

    private var filteredWords: [WordEntry] {
        let base: [WordEntry]
        switch selectedFilter {
        case .all:
            base = words
        case .mistakes:
            base = words.filter { word in word.reviewCards.contains { $0.lapses > 0 } }
        case .bookmarked:
            base = words.filter { $0.isBookmarked }
        case .falseFriends:
            base = words.filter { $0.falseFriendTrap != nil }
        case .dailySpoken:
            base = words.filter { $0.scenario == .dailySpoken }
        case .studyGermany:
            base = words.filter { $0.scenario == .studyGermany }
        case .workGermany:
            base = words.filter { $0.scenario == .workGermany }
        case .cognates:
            base = words.filter { $0.scenario == .cognates }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.german.lowercased().contains(query)
                || $0.germanWithArticle.lowercased().contains(query)
                || $0.englishAnchor.lowercased().contains(query)
                || $0.chineseMeaning.lowercased().contains(query)
        }
    }

    private var filterChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LexiconFilter.allCases) { filter in
                    let isSelected = selectedFilter == filter
                    Button {
                        selectedFilter = filter
                    } label: {
                        Text(filter.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .foregroundStyle(isSelected ? .white : .primary)
                            .background(
                                isSelected ? BrueckeTheme.masculineBlue : BrueckeTheme.surfaceCard,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func deckRow(_ deck: WordDeck) -> some View {
        let learned = deck.words.filter { ($0.card(for: .deToZh)?.reps ?? 0) > 0 }.count
        return HStack(spacing: 12) {
            Image(systemName: deck.iconName)
                .font(.title3)
                .foregroundStyle(BrueckeTheme.masculineBlue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(deck.title)
                        .font(.subheadline.weight(.semibold))
                    Text(deck.levelRange)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }
                Text(deck.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                ProgressView(value: Double(learned), total: Double(max(deck.words.count, 1)))
                    .tint(BrueckeTheme.neuterGreen)
            }

            Button("学习") {
                let ids = deck.words.sorted { $0.sortIndex < $1.sortIndex }.map(\.id)
                activeSession = StudySessionConfig(title: deck.title, direction: .deToZh, wordIds: ids)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
    }

    private func wordRow(_ word: WordEntry) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 3)
                .fill(word.accentColor)
                .frame(width: 4, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(word.germanWithArticle)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(word.accentColor)
                    if word.falseFriendTrap != nil {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(BrueckeTheme.warningRed)
                    }
                    if word.isBookmarked {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(BrueckeTheme.verbAmber)
                    }
                }
                Text("\(word.chineseMeaning) · EN: \(word.englishAnchor)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(word.level.rawValue)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}
