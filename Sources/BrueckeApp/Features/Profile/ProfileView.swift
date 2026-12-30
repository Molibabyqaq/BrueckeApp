import Charts
import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

private struct DailyActivityPoint: Identifiable {
    let id = UUID()
    let dayLabel: String
    let count: Int
}

struct ProfileView: View {
    @Environment(AppSettings.self) private var settings
    @Query private var words: [WordEntry]
    @Query(sort: \StudyLog.reviewedAt, order: .reverse) private var logs: [StudyLog]

    var body: some View {
        @Bindable var bindableSettings = settings

        NavigationStack {
            List {
                Section("近 7 日学习趋势") {
                    Chart(last7DaysActivity) { point in
                        BarMark(
                            x: .value("日期", point.dayLabel),
                            y: .value("次数", point.count)
                        )
                        .foregroundStyle(BrueckeTheme.masculineBlue.gradient)
                        .cornerRadius(6)
                    }
                    .frame(height: 160)
                    .padding(.vertical, 8)
                }

                Section("德语词性掌握分布") {
                    genderProgressRow(gender: .masculine)
                    genderProgressRow(gender: .feminine)
                    genderProgressRow(gender: .neuter)
                }

                Section("学习目标与 FSRS 算法") {
                    Stepper(
                        "每日新词目标：\(bindableSettings.dailyNewWordGoal) 词",
                        value: $bindableSettings.dailyNewWordGoal,
                        in: 5...50,
                        step: 5
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("FSRS 目标记忆保留率")
                            Spacer()
                            Text("\(Int(round(bindableSettings.desiredRetention * 100)))%")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(BrueckeTheme.masculineBlue)
                        }
                        Slider(value: $bindableSettings.desiredRetention, in: 0.85...0.95, step: 0.01)
                        Text("保留率越高，复习间隔越紧凑（备考 A2/C1 冲刺推荐 92%–94%）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Picker("默认学习模式", selection: $bindableSettings.defaultDirection) {
                        ForEach(StudyDirection.allCases) { dir in
                            Text(dir.title).tag(dir)
                        }
                    }

                    Picker("英语朗读口音", selection: $bindableSettings.englishAccent) {
                        ForEach(EnglishAccent.allCases) { accent in
                            Text(accent.title).tag(accent)
                        }
                    }

                    Toggle("翻卡前自动朗读", isOn: $bindableSettings.autoSpeakOnCardAppear)
                    Toggle("复习时隐藏冠词颜色（防作弊）", isOn: $bindableSettings.hideGenderColorOnReviewFront)
                }

                Section("界面外观与学习体验") {
                    Picker("外观主题", selection: $bindableSettings.appearanceMode) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }

                    Picker("文字大小", selection: $bindableSettings.readerFontScale) {
                        ForEach(ReaderFontScale.allCases) { scale in
                            Text(scale.title).tag(scale)
                        }
                    }

                    Picker("默认慢速语音", selection: $bindableSettings.preferredSlowSpeed) {
                        ForEach(SpeechSpeedPreset.allCases) { speed in
                            Text(speed.title).tag(speed)
                        }
                    }

                    Toggle("德国小学蓝红音节着色", isOn: $bindableSettings.enableSyllableColoring)
                    Toggle("闪卡左右滑动快捷手势", isOn: $bindableSettings.enableSwipeGestures)
                }

                Section("A1 → C1 路线规划") {
                    ForEach(CEFRLevel.allCases) { level in
                        HStack {
                            Text(level.title)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(level.roadmapHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
            .navigationTitle("学习统计与设置")
        }
    }

    private var last7DaysActivity: [DailyActivityPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"

        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today),
                  let nextDate = calendar.date(byAdding: .day, value: 1, to: date) else {
                return nil
            }
            let count = logs.filter { $0.reviewedAt >= date && $0.reviewedAt < nextDate }.count
            return DailyActivityPoint(dayLabel: formatter.string(from: date), count: count)
        }
    }

    private func genderProgressRow(gender: GrammaticalGender) -> some View {
        let matching = words.filter { $0.gender == gender }
        let learned = matching.filter { ($0.card(for: .deToZh)?.reps ?? 0) > 0 }.count
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                WordTagBadge(text: gender.fullChineseLabel, color: gender.themeColor)
                Spacer()
                Text("已学 \(learned) / \(matching.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(learned), total: Double(max(matching.count, 1)))
                .tint(gender.themeColor)
        }
        .padding(.vertical, 2)
    }
}
