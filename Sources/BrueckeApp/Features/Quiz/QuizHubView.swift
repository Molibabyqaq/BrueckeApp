import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct QuizLaunchConfig: Identifiable {
    let id = UUID()
    let mode: QuizMode
    let questionCount: Int
}

struct QuizHubView: View {
    @Query private var words: [WordEntry]
    @State private var activeQuiz: QuizLaunchConfig?
    @State private var questionCount: Int = 10

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("单局题量")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Picker("题量", selection: $questionCount) {
                                Text("8 题").tag(8)
                                Text("10 题").tag(10)
                                Text("15 题").tag(15)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 210)
                        }
                        Text("通过高频主动输出巩固德语词性、变音拼写与英语对照，错题会自动记录到复习统计中。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    ForEach(QuizMode.allCases) { mode in
                        quizModeCard(mode)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(BrueckeTheme.groupedBackground)
            .navigationTitle("输出强化测验")
            .fullScreenCover(item: $activeQuiz) { config in
                ActiveQuizView(config: config)
            }
        }
    }

    private func quizModeCard(_ mode: QuizMode) -> some View {
        let accent = modeAccent(mode)
        let poolCount = eligibleCount(for: mode)

        return Button {
            activeQuiz = QuizLaunchConfig(mode: mode, questionCount: min(questionCount, max(poolCount, 1)))
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accent.opacity(0.15))
                        .frame(width: 54, height: 54)
                    Image(systemName: mode.iconName)
                        .font(.title2)
                        .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(mode.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(poolCount) 词可用")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(accent.opacity(0.12), in: Capsule())
                    }
                    Text(mode.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(16)
            .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(poolCount == 0)
    }

    private func eligibleCount(for mode: QuizMode) -> Int {
        switch mode {
        case .articleBlitz:
            return words.filter { $0.gender == .masculine || $0.gender == .feminine || $0.gender == .neuter }.count
        case .spellingDictation, .englishSync:
            return words.count
        case .falseFriends:
            return words.filter { $0.falseFriendTrap != nil }.count
        }
    }

    private func modeAccent(_ mode: QuizMode) -> Color {
        switch mode {
        case .articleBlitz: return BrueckeTheme.masculineBlue
        case .spellingDictation: return BrueckeTheme.neuterGreen
        case .falseFriends: return BrueckeTheme.warningRed
        case .englishSync: return BrueckeTheme.modifierTeal
        }
    }
}
