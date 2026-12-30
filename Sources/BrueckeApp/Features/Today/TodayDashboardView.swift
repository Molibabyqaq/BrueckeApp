import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct StudySessionConfig: Identifiable {
    let id = UUID()
    let title: String
    let direction: StudyDirection
    let wordIds: [String]
}

struct TodayDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings

    @Query(sort: \WordDeck.sortOrder) private var decks: [WordDeck]
    @Query(sort: \WordEntry.sortIndex) private var words: [WordEntry]
    @Query(sort: \StudyLog.reviewedAt, order: .reverse) private var logs: [StudyLog]

    @State private var selectedDirection: StudyDirection = .deToZh
    @State private var activeSession: StudySessionConfig?
    @State private var showListeningPlayer: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerBanner
                    directionPickerCard
                    dailyProgressCard
                    quickToolsStrip
                    cefrRoadmapCard
                    scenarioQuickLaunchSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(BrueckeTheme.groupedBackground)
            .navigationTitle("Brücke 桥词")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                selectedDirection = settings.defaultDirection
            }
            .fullScreenCover(item: $activeSession) { config in
                FlashcardSessionView(config: config)
            }
            .sheet(isPresented: $showListeningPlayer) {
                ListeningPlayerView(decks: decks, allWords: words)
            }
        }
    }

    // MARK: - Derived Stats

    private var greeting: (german: String, chinese: String) {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11:
            return ("Guten Morgen", "早上好，用 10 分钟激活德英词库")
        case 11..<18:
            return ("Guten Tag", "你好，保持每天进步一点点")
        default:
            return ("Guten Abend", "晚上好，睡前巩固记忆效果最佳")
        }
    }

    private var todayLogs: [StudyLog] {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        return logs.filter { $0.reviewedAt >= startOfDay }
    }

    private var reviewedTodayCount: Int {
        todayLogs.filter { !$0.isNewCard }.count
    }

    private var newLearnedTodayCount: Int {
        todayLogs.filter { $0.isNewCard }.count
    }

    private var currentStreakDays: Int {
        let calendar = Calendar.current
        let uniqueDays = Set(logs.map { calendar.startOfDay(for: $0.reviewedAt) })
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())

        if !uniqueDays.contains(checkDate) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checkDate),
                  uniqueDays.contains(yesterday) else {
                return 0
            }
            checkDate = yesterday
        }

        while uniqueDays.contains(checkDate) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = prev
        }
        return streak
    }

    private var dueWordsForSelectedDirection: [WordEntry] {
        let now = Date()
        return words.filter { word in
            guard let card = word.card(for: selectedDirection) else { return false }
            return card.state != .new && card.dueDate <= now
        }
    }

    private var newWordsForSelectedDirection: [WordEntry] {
        words.filter { word in
            guard let card = word.card(for: selectedDirection) else { return true }
            return card.state == .new
        }
    }

    private var remainingNewGoalToday: Int {
        max(0, settings.dailyNewWordGoal - newLearnedTodayCount)
    }

    private var plannedSessionWordIds: [String] {
        let due = dueWordsForSelectedDirection.map(\.id)
        let newSlice = newWordsForSelectedDirection.prefix(max(remainingNewGoalToday, due.isEmpty ? 10 : 0)).map(\.id)
        return due + newSlice
    }

    // MARK: - Subviews

    private var headerBanner: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting.german)
                    .font(.title3.weight(.bold))
                Text(greeting.chinese)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(currentStreakDays > 0 ? BrueckeTheme.verbAmber : .secondary)
                Text("\(currentStreakDays) 天")
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(BrueckeTheme.surfaceCard, in: Capsule())
        }
    }

    private var directionPickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("学习模式")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(selectedDirection.isEnglishFocus ? "兼顾英语进阶" : "德语主线学习")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(selectedDirection.isEnglishFocus ? BrueckeTheme.modifierTeal : BrueckeTheme.masculineBlue)
            }

            Picker("学习方向", selection: $selectedDirection) {
                ForEach(StudyDirection.allCases) { dir in
                    Text(dir.title).tag(dir)
                }
            }
            .pickerStyle(.segmented)

            Text(selectedDirection.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var dailyProgressCard: some View {
        let dueCount = dueWordsForSelectedDirection.count
        let reviewDenominator = max(dueCount + reviewedTodayCount, 1)
        let reviewProgress = Double(reviewedTodayCount) / Double(reviewDenominator)
        let newProgress = Double(newLearnedTodayCount) / Double(max(settings.dailyNewWordGoal, 1))

        return VStack(spacing: 16) {
            HStack(spacing: 20) {
                DualActivityRing(
                    outerProgress: dueCount == 0 && reviewedTodayCount > 0 ? 1.0 : reviewProgress,
                    innerProgress: newProgress,
                    outerColor: BrueckeTheme.masculineBlue,
                    innerColor: BrueckeTheme.neuterGreen
                )

                VStack(alignment: .leading, spacing: 10) {
                    metricRow(
                        dotColor: BrueckeTheme.masculineBlue,
                        label: "智能待复习",
                        value: "\(dueCount) 词",
                        sub: "今日已复习 \(reviewedTodayCount)"
                    )
                    metricRow(
                        dotColor: BrueckeTheme.neuterGreen,
                        label: "今日新词目标",
                        value: "\(newLearnedTodayCount) / \(settings.dailyNewWordGoal)",
                        sub: "剩余 \(newWordsForSelectedDirection.count) 未学"
                    )
                }
                Spacer()
            }

            Button {
                startTodaySession()
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text(dueCount > 0 ? "开始今日学习（\(plannedSessionWordIds.count) 词）" : "学习新词（\(min(10, newWordsForSelectedDirection.count)) 词）")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(words.isEmpty)
        }
        .padding(16)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func metricRow(dotColor: Color, label: String, value: String, sub: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(dotColor)
                .frame(width: 9, height: 9)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(.subheadline.weight(.bold))
                }
                Text(sub)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var mistakeWords: [WordEntry] {
        words.filter { word in
            word.reviewCards.contains { $0.lapses > 0 }
        }
    }

    private var quickToolsStrip: some View {
        HStack(spacing: 12) {
            Button {
                startMistakeSession()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                        .font(.title2)
                        .foregroundStyle(BrueckeTheme.warningRed)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("错词一键专练")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(mistakeWords.isEmpty ? "暂无错词，继续保持" : "待消灭 \(mistakeWords.count) 个难词")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(mistakeWords.isEmpty)

            Button {
                showListeningPlayer = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "headphones.circle.fill")
                        .font(.title2)
                        .foregroundStyle(BrueckeTheme.modifierTeal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("磨耳朵随身听")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("0.55x 慢速连播")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var cefrRoadmapCard: some View {
        let learnedDE = words.filter { ($0.card(for: .deToZh)?.reps ?? 0) > 0 }.count
        let totalWords = max(words.count, 1)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("考级进阶路线：A2 → C1", systemImage: "flag.checkered")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("A1–A2 已学 \(learnedDE)/\(totalWords)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                ForEach(CEFRLevel.allCases) { level in
                    VStack(spacing: 4) {
                        Text(level.rawValue)
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .foregroundStyle(level.isIncludedInV1 ? .white : .secondary)
                            .background(
                                level == .a2
                                    ? BrueckeTheme.masculineBlue
                                    : (level == .a1 ? BrueckeTheme.neuterGreen : Color.primary.opacity(0.08)),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                        Text(level == .a2 ? "当前主攻" : (level == .c1 ? "终极目标" : (level == .a1 ? "已覆盖" : "待解锁")))
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(14)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var scenarioQuickLaunchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("高频场景专练")
                .font(.headline)
                .padding(.horizontal, 2)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(decks) { deck in
                    Button {
                        startDeckSession(deck)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: deck.iconName)
                                    .font(.title3)
                                    .foregroundStyle(deckAccent(deck.scenario))
                                Spacer()
                                Text(deck.levelRange)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.primary.opacity(0.07), in: Capsule())
                            }

                            Text(deck.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)

                            let learned = deck.words.filter { ($0.card(for: selectedDirection)?.reps ?? 0) > 0 }.count
                            Text("\(learned) / \(deck.words.count) 词已学")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func deckAccent(_ scenario: LearningScenario) -> Color {
        switch scenario {
        case .cognates: return BrueckeTheme.masculineBlue
        case .dailySpoken: return BrueckeTheme.neuterGreen
        case .studyGermany: return BrueckeTheme.pluralPurple
        case .workGermany: return BrueckeTheme.verbAmber
        case .falseFriends: return BrueckeTheme.warningRed
        }
    }

    private func startTodaySession() {
        var ids = plannedSessionWordIds
        if ids.isEmpty {
            ids = Array(words.shuffled().prefix(15).map(\.id))
        }
        guard !ids.isEmpty else { return }
        activeSession = StudySessionConfig(
            title: "今日智能队列",
            direction: selectedDirection,
            wordIds: ids
        )
    }

    private func startMistakeSession() {
        let ids = mistakeWords.map(\.id)
        guard !ids.isEmpty else { return }
        activeSession = StudySessionConfig(
            title: "错词强化专练",
            direction: selectedDirection,
            wordIds: ids
        )
    }

    private func startDeckSession(_ deck: WordDeck) {
        let sorted = deck.words.sorted { $0.sortIndex < $1.sortIndex }
        let due = sorted.filter { ($0.card(for: selectedDirection)?.isDueNow) == true }
        let fresh = sorted.filter { ($0.card(for: selectedDirection)?.state ?? .new) == .new }
        var queue = (due + fresh).prefix(15).map(\.id)
        if queue.isEmpty {
            queue = Array(sorted.prefix(15).map(\.id))
        }
        guard !queue.isEmpty else { return }
        activeSession = StudySessionConfig(
            title: deck.title,
            direction: selectedDirection,
            wordIds: queue
        )
    }
}
