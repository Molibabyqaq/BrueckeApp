import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

private struct QuizOption: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let subtitle: String?
    let isCorrect: Bool
}

struct ActiveQuizView: View {
    let config: QuizLaunchConfig

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SpeechService.self) private var speech
    @Environment(AppSettings.self) private var settings

    @Query private var allWords: [WordEntry]

    @State private var questions: [WordEntry] = []
    @State private var currentIndex: Int = 0
    @State private var score: Int = 0
    @State private var missedWords: [WordEntry] = []

    // Interactive state
    @State private var answeredCurrent: Bool = false
    @State private var currentCorrect: Bool = false
    @State private var feedbackMessage: String = ""
    @State private var feedbackHint: String?
    @State private var selectedGender: GrammaticalGender?
    @State private var spellingInput: String = ""
    @State private var currentOptions: [QuizOption] = []
    @State private var selectedOptionId: UUID?
    @State private var successHaptic: Int = 0
    @State private var errorHaptic: Int = 0

    private let checker = SpellingChecker()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if currentIndex < questions.count {
                    let word = questions[currentIndex]
                    progressBar
                    ScrollView {
                        VStack(spacing: 20) {
                            switch config.mode {
                            case .articleBlitz:
                                articleBlitzBody(word: word)
                            case .spellingDictation:
                                spellingDictationBody(word: word)
                            case .falseFriends:
                                multipleChoiceBody(word: word, isFalseFriendMode: true)
                            case .englishSync:
                                multipleChoiceBody(word: word, isFalseFriendMode: false)
                            }

                            if answeredCurrent {
                                feedbackBanner(word: word)
                            }
                        }
                        .padding(18)
                    }

                    if answeredCurrent {
                        Button {
                            goNext()
                        } label: {
                            Text(currentIndex + 1 < questions.count ? "下一题" : "查看本局成绩")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .foregroundStyle(.white)
                                .background(BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 16)
                    }
                } else if !questions.isEmpty {
                    quizSummaryView
                } else {
                    ContentUnavailableView("暂无可用题目", systemImage: "tray")
                }
            }
            .background(BrueckeTheme.groupedBackground.ignoresSafeArea())
            .navigationTitle(config.mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        speech.stop()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(score) 分")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BrueckeTheme.neuterGreen)
                }
            }
            .onAppear {
                setupQuizIfNeeded()
            }
            .sensoryFeedback(.success, trigger: successHaptic)
            .sensoryFeedback(.error, trigger: errorHaptic)
        }
    }

    // MARK: - Setup

    private func setupQuizIfNeeded() {
        guard questions.isEmpty else { return }
        let pool: [WordEntry]
        switch config.mode {
        case .articleBlitz:
            pool = allWords.filter { $0.gender == .masculine || $0.gender == .feminine || $0.gender == .neuter }
        case .falseFriends:
            pool = allWords.filter { $0.falseFriendTrap != nil }
        case .spellingDictation, .englishSync:
            pool = allWords
        }
        questions = Array(pool.shuffled().prefix(config.questionCount))
        prepareCurrentQuestion()
    }

    private func prepareCurrentQuestion() {
        answeredCurrent = false
        currentCorrect = false
        feedbackMessage = ""
        feedbackHint = nil
        selectedGender = nil
        spellingInput = ""
        selectedOptionId = nil

        guard currentIndex < questions.count else { return }
        let word = questions[currentIndex]

        switch config.mode {
        case .spellingDictation:
            speech.speakGerman(word.german)
        case .falseFriends:
            buildFalseFriendOptions(for: word)
            speech.speakGerman(word.german)
        case .englishSync:
            buildEnglishSyncOptions(for: word)
        case .articleBlitz:
            break
        }
    }

    private func buildFalseFriendOptions(for target: WordEntry) {
        var options: [QuizOption] = [
            QuizOption(
                title: target.chineseMeaning,
                subtitle: "EN: \(target.englishAnchor)",
                isCorrect: true
            )
        ]

        if let trap = target.falseFriendTrap {
            let cleanedTrap = trap
                .replacingOccurrences(of: "≠ ", with: "")
                .components(separatedBy: "，").first ?? trap
            options.append(QuizOption(
                title: cleanedTrap,
                subtitle: "英语直觉干扰项",
                isCorrect: false
            ))
        }

        let distractors = allWords
            .filter { $0.id != target.id }
            .shuffled()
            .prefix(4 - options.count)

        for d in distractors {
            options.append(QuizOption(
                title: d.chineseMeaning,
                subtitle: "EN: \(d.englishAnchor)",
                isCorrect: false
            ))
        }
        currentOptions = options.shuffled()
    }

    private func buildEnglishSyncOptions(for target: WordEntry) {
        var options: [QuizOption] = [
            QuizOption(
                title: target.germanWithArticle,
                subtitle: "EN: \(target.englishAnchor)",
                isCorrect: true
            )
        ]

        let distractors = allWords
            .filter { $0.id != target.id }
            .shuffled()
            .prefix(3)

        for d in distractors {
            options.append(QuizOption(
                title: d.germanWithArticle,
                subtitle: "EN: \(d.englishAnchor)",
                isCorrect: false
            ))
        }
        currentOptions = options.shuffled()
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        VStack(spacing: 4) {
            ProgressView(value: Double(currentIndex), total: Double(max(questions.count, 1)))
                .tint(BrueckeTheme.masculineBlue)
            HStack {
                Text("第 \(currentIndex + 1) / \(questions.count) 题")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    // MARK: - Mode 1: Der / Die / Das Blitz

    private func articleBlitzBody(word: WordEntry) -> some View {
        let choices: [GrammaticalGender] = [.masculine, .feminine, .neuter]
        return VStack(spacing: 22) {
            VStack(spacing: 10) {
                WordTagBadge(text: word.level.rawValue, color: .secondary)

                Text(answeredCurrent ? word.germanWithArticle : "___ \(word.german)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(answeredCurrent ? word.accentColor : .primary)
                    .multilineTextAlignment(.center)

                Text(word.chineseMeaning)
                    .font(.title3.weight(.semibold))

                Text("EN: \(word.englishAnchor)")
                    .font(.subheadline)
                    .foregroundStyle(BrueckeTheme.modifierTeal)

                if let plural = word.plural, answeredCurrent {
                    Text("复数：\(plural)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            HStack(spacing: 12) {
                ForEach(choices) { gender in
                    let isSelected = selectedGender == gender
                    let isActual = word.gender == gender
                    let opacity: Double = {
                        guard answeredCurrent else { return 1.0 }
                        return (isActual || isSelected) ? 1.0 : 0.35
                    }()

                    Button {
                        submitArticle(gender, for: word)
                    } label: {
                        VStack(spacing: 4) {
                            Text(gender.article)
                                .font(.title2.weight(.bold))
                            Text(gender == .masculine ? "阳性" : (gender == .feminine ? "阴性" : "中性"))
                                .font(.caption)
                                .opacity(0.9)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .foregroundStyle(.white)
                        .background(gender.themeColor.opacity(opacity), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(answeredCurrent && isActual ? Color.white : Color.clear, lineWidth: 3)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(answeredCurrent)
                }
            }
        }
    }

    private func submitArticle(_ chosen: GrammaticalGender, for word: WordEntry) {
        guard !answeredCurrent else { return }
        selectedGender = chosen
        let correct = (word.gender == chosen)
        feedbackMessage = correct
            ? "回答正确！\(word.germanWithArticle)"
            : "应为 \(word.germanWithArticle)（\(word.gender?.fullChineseLabel ?? "")）"
        feedbackHint = word.genderRuleHint ?? word.bridgeNote
        speech.speakGerman(word.germanWithArticle)
        recordResult(isCorrect: correct, word: word)
    }

    // MARK: - Mode 2: German Dictation & Spelling

    private func spellingDictationBody(word: WordEntry) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                HStack {
                    WordTagBadge(text: word.partOfSpeech.chineseLabel, color: word.accentColor)
                    if let gender = word.gender {
                        WordTagBadge(text: "冠词提示：\(gender.article)", color: gender.themeColor)
                    }
                    Spacer()
                }

                Text(word.chineseMeaning)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                Text("EN: \(word.englishAnchor)")
                    .font(.subheadline)
                    .foregroundStyle(BrueckeTheme.modifierTeal)

                PronunciationControlRow(
                    label: "重听德语",
                    tint: BrueckeTheme.masculineBlue,
                    onNormal: { speech.speakGerman(word.german) },
                    onSlow: { speech.speakGerman(word.german, slow: true) }
                )
                .padding(.top, 6)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            VStack(spacing: 12) {
                TextField("输入德语单词（名词请大写首字母）", text: $spellingInput)
                    .textInputAutocapitalization(word.partOfSpeech == .noun ? .words : .never)
                    .autocorrectionDisabled(true)
                    .font(.title3.weight(.semibold))
                    .padding(14)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(BrueckeTheme.masculineBlue.opacity(0.35), lineWidth: 1.5)
                    )
                    .disabled(answeredCurrent)
                    .onSubmit {
                        submitSpelling(for: word)
                    }

                GermanUmlautToolbar { char in
                    guard !answeredCurrent else { return }
                    spellingInput.append(char)
                }

                if !answeredCurrent {
                    HStack(spacing: 12) {
                        Button {
                            let prefix = String(word.german.prefix(min(2, word.german.count)))
                            if spellingInput.isEmpty {
                                spellingInput = prefix
                            }
                        } label: {
                            Label("首字母提示", systemImage: "lightbulb")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            submitSpelling(for: word)
                        } label: {
                            Text("提交核对")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .foregroundStyle(.white)
                                .background(BrueckeTheme.neuterGreen, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func submitSpelling(for word: WordEntry) {
        guard !answeredCurrent else { return }
        let result = checker.evaluateGerman(
            input: spellingInput,
            expectedWord: word.german,
            expectedArticle: word.gender?.article,
            isNoun: word.partOfSpeech == .noun
        )
        feedbackMessage = result.message
        feedbackHint = word.bridgeNote
        speech.speakGerman(word.germanWithArticle)
        recordResult(isCorrect: result.isPassing, word: word)
    }

    // MARK: - Modes 3 & 4: Multiple Choice (False Friends / Bilingual Bridge)

    private func multipleChoiceBody(word: WordEntry, isFalseFriendMode: Bool) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                WordTagBadge(
                    text: isFalseFriendMode ? "⚠️ 警惕英语直觉" : "中 → 德英双语匹配",
                    color: isFalseFriendMode ? BrueckeTheme.warningRed : BrueckeTheme.modifierTeal
                )

                Text(isFalseFriendMode ? word.germanWithArticle : word.chineseMeaning)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                if isFalseFriendMode {
                    Text(word.ipa)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    PronunciationControlRow(
                        label: "德语朗读",
                        tint: BrueckeTheme.warningRed,
                        onNormal: { speech.speakGerman(word.germanWithArticle) },
                        onSlow: { speech.speakGerman(word.germanWithArticle, slow: true) }
                    )
                } else {
                    Text("请选择正确的德语与英语对应组合")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            VStack(spacing: 10) {
                ForEach(currentOptions) { option in
                    let isSelected = selectedOptionId == option.id
                    let borderColor: Color = {
                        guard answeredCurrent else { return Color.primary.opacity(0.08) }
                        if option.isCorrect { return BrueckeTheme.neuterGreen }
                        if isSelected && !option.isCorrect { return BrueckeTheme.warningRed }
                        return Color.clear
                    }()

                    Button {
                        submitOption(option, for: word)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(option.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                if let sub = option.subtitle {
                                    Text(sub)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if answeredCurrent && option.isCorrect {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(BrueckeTheme.neuterGreen)
                            } else if answeredCurrent && isSelected && !option.isCorrect {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(BrueckeTheme.warningRed)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(borderColor, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(answeredCurrent)
                }
            }
        }
    }

    private func submitOption(_ option: QuizOption, for word: WordEntry) {
        guard !answeredCurrent else { return }
        selectedOptionId = option.id
        feedbackMessage = option.isCorrect
            ? "判断精准！\(word.germanWithArticle) = \(word.chineseMeaning) (\(word.englishAnchor))"
            : "踩坑啦！正确含义：\(word.chineseMeaning) · EN: \(word.englishAnchor)"
        feedbackHint = word.falseFriendTrap.map { "\($0)｜\(word.bridgeNote)" } ?? word.bridgeNote
        speech.speakGerman(word.germanWithArticle)
        recordResult(isCorrect: option.isCorrect, word: word)
    }

    // MARK: - Feedback & Result Recording

    private func feedbackBanner(word: WordEntry) -> some View {
        let tint = currentCorrect ? BrueckeTheme.neuterGreen : BrueckeTheme.warningRed
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: currentCorrect ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(tint)
                Text(feedbackMessage)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(tint)
            }
            if let hint = feedbackHint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(.primary)
            }
            Text("例句：\(word.exampleDE)（\(word.exampleZH)）")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func recordResult(isCorrect: Bool, word: WordEntry) {
        answeredCurrent = true
        currentCorrect = isCorrect
        if isCorrect {
            score += 1
            successHaptic += 1
        } else {
            missedWords.append(word)
            errorHaptic += 1
        }

        // Feed quiz signal into FSRS logs & schedule missed words sooner
        let card = SeedImporter.ensureCard(for: word, direction: .deToZh, in: modelContext)
        let wasNew = card.state == .new
        if !isCorrect && card.state != .new {
            let scheduled = settings.fsrsEngine.schedule(card: card.fsrsState, rating: .again)
            card.apply(scheduled.updatedCard)
        }
        let log = StudyLog(
            wordId: word.id,
            direction: .deToZh,
            rating: isCorrect ? .good : .again,
            isNewCard: wasNew,
            source: "quiz"
        )
        modelContext.insert(log)
        try? modelContext.save()
    }

    private func goNext() {
        currentIndex += 1
        prepareCurrentQuestion()
    }

    // MARK: - Summary View

    private var quizSummaryView: some View {
        let accuracy = Int(round(Double(score) / Double(max(questions.count, 1)) * 100))
        return ScrollView {
            VStack(spacing: 20) {
                Image(systemName: accuracy >= 80 ? "trophy.fill" : "flame.fill")
                    .font(.system(size: 62))
                    .foregroundStyle(accuracy >= 80 ? BrueckeTheme.verbAmber : BrueckeTheme.masculineBlue)
                    .padding(.top, 24)

                Text("正确率 \(accuracy)%")
                    .font(.largeTitle.weight(.bold))

                Text("共答对 \(score) / \(questions.count) 题")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if !missedWords.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("本局错题回看（已回流 FSRS 优先复习）")
                            .font(.subheadline.weight(.semibold))
                        ForEach(missedWords) { word in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(word.germanWithArticle)
                                        .font(.headline)
                                        .foregroundStyle(word.accentColor)
                                    Text("\(word.chineseMeaning) · EN: \(word.englishAnchor)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    speech.speakGerman(word.germanWithArticle)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .foregroundStyle(BrueckeTheme.masculineBlue)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(12)
                            .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 18)
                }

                Button {
                    dismiss()
                } label: {
                    Text("完成并返回")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .foregroundStyle(.white)
                        .background(BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.top, 8)
            }
        }
    }
}
