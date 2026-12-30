import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct FlashcardSessionView: View {
    let config: StudySessionConfig

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SpeechService.self) private var speech
    @Environment(AppSettings.self) private var settings

    @Query private var allWords: [WordEntry]

    @State private var queue: [WordEntry] = []
    @State private var currentIndex: Int = 0
    @State private var isFlipped: Bool = false
    @State private var showEnglishHintOnFront: Bool = false
    @State private var direction: StudyDirection = .deToZh
    @State private var completedCount: Int = 0
    @State private var againCount: Int = 0
    @State private var flipHapticTrigger: Int = 0
    @State private var rateHapticTrigger: Int = 0
    @State private var dragOffset: CGSize = .zero
    @State private var shadowingWord: WordEntry?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if currentIndex < queue.count {
                    let word = queue[currentIndex]
                    let card = SeedImporter.ensureCard(for: word, direction: direction, in: modelContext)

                    progressHeader
                    Spacer(minLength: 10)

                    cardContainer(word: word, card: card)
                        .padding(.horizontal, 16)

                    Spacer(minLength: 12)
                    bottomActionBar(word: word, card: card)
                } else {
                    completionView
                }
            }
            .background(BrueckeTheme.groupedBackground.ignoresSafeArea())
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
                ToolbarItem(placement: .principal) {
                    Text(config.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(StudyDirection.allCases) { dir in
                            Button {
                                direction = dir
                                isFlipped = false
                            } label: {
                                if dir == direction {
                                    Label(dir.title, systemImage: "checkmark")
                                } else {
                                    Text(dir.title)
                                }
                            }
                        }
                    } label: {
                        Text(direction.title)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(BrueckeTheme.surfaceCard, in: Capsule())
                    }
                }
            }
            .onAppear {
                direction = config.direction
                buildQueueIfNeeded()
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: flipHapticTrigger)
            .sensoryFeedback(.selection, trigger: rateHapticTrigger)
            .sheet(item: $shadowingWord) { target in
                ShadowingPracticeSheet(
                    targetGerman: target.exampleDE,
                    chineseHint: target.exampleZH,
                    englishHint: target.exampleEN,
                    speed: settings.preferredSlowSpeed
                )
            }
        }
    }

    private func buildQueueIfNeeded() {
        guard queue.isEmpty else { return }
        let wordMap = Dictionary(uniqueKeysWithValues: allWords.map { ($0.id, $0) })
        let ordered = config.wordIds.compactMap { wordMap[$0] }
        queue = ordered
        autoSpeakIfEnabled()
    }

    private func autoSpeakIfEnabled() {
        guard settings.autoSpeakOnCardAppear, currentIndex < queue.count else { return }
        let word = queue[currentIndex]
        switch direction {
        case .deToZh:
            speech.speakGerman(word.german)
        case .enToDe:
            speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent)
        case .zhToDe, .zhToEn:
            break
        }
    }

    // MARK: - Top Progress

    private var progressHeader: some View {
        let total = max(queue.count, 1)
        let fraction = Double(currentIndex) / Double(total)
        return VStack(spacing: 6) {
            ProgressView(value: fraction)
                .tint(BrueckeTheme.masculineBlue)
            HStack {
                Text("进度 \(currentIndex + 1) / \(queue.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if currentIndex < queue.count {
                    let word = queue[currentIndex]
                    Button {
                        word.isBookmarked.toggle()
                        try? modelContext.save()
                    } label: {
                        Label(word.isBookmarked ? "已收藏" : "收藏生词", systemImage: word.isBookmarked ? "star.fill" : "star")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(word.isBookmarked ? BrueckeTheme.verbAmber : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    // MARK: - Flashcard Container

    @ViewBuilder
    private func cardContainer(word: WordEntry, card: ReviewCard) -> some View {
        ZStack {
            if !isFlipped {
                frontCard(word: word, card: card)
                    .transition(.asymmetric(insertion: .opacity, removal: .opacity))
            } else {
                backCard(word: word)
                    .transition(.asymmetric(insertion: .opacity, removal: .opacity))
            }

            if settings.enableSwipeGestures && abs(dragOffset.width) > 36 {
                let swipingRight = dragOffset.width > 0
                VStack {
                    HStack {
                        if swipingRight {
                            swipeStamp(title: "认识 · 良好", color: BrueckeTheme.neuterGreen)
                            Spacer()
                        } else {
                            Spacer()
                            swipeStamp(title: "再背 · 重来", color: BrueckeTheme.warningRed)
                        }
                    }
                    Spacer()
                }
                .padding(24)
                .allowsHitTesting(false)
            }
        }
        .offset(x: settings.enableSwipeGestures ? dragOffset.width : 0)
        .rotationEffect(.degrees(settings.enableSwipeGestures ? Double(dragOffset.width / 24.0) : 0))
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: isFlipped)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onChanged { value in
                    guard settings.enableSwipeGestures else { return }
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    dragOffset = value.translation
                }
                .onEnded { value in
                    guard settings.enableSwipeGestures else {
                        dragOffset = .zero
                        return
                    }
                    if value.translation.width > 110 {
                        withAnimation(.easeOut(duration: 0.18)) { dragOffset = .zero }
                        applyRating(.good, word: word, card: card)
                    } else if value.translation.width < -110 {
                        withAnimation(.easeOut(duration: 0.18)) { dragOffset = .zero }
                        applyRating(.again, word: word, card: card)
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            dragOffset = .zero
                        }
                    }
                }
        )
    }

    private func swipeStamp(title: String, color: Color) -> some View {
        Text(title)
            .font(.headline.weight(.bold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(color)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(color, lineWidth: 2)
            )
    }

    private func frontCard(word: WordEntry, card: ReviewCard) -> some View {
        let isReviewCard = card.state != .new
        let shouldMaskArticle = isReviewCard && settings.hideGenderColorOnReviewFront

        return VStack(spacing: 18) {
            HStack {
                WordTagBadge(text: word.level.rawValue, color: .secondary)
                WordTagBadge(text: word.partOfSpeech.chineseLabel, color: shouldMaskArticle ? .secondary : word.accentColor)
                Spacer()
                Text(isReviewCard ? "复习提取" : "初次学习")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            switch direction {
            case .deToZh:
                VStack(spacing: 10) {
                    if shouldMaskArticle {
                        Text(word.maskedGerman)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)
                    } else {
                        Text(word.germanWithArticle)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(word.accentColor)
                            .multilineTextAlignment(.center)
                    }
                    Text(word.ipa)
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    PronunciationControlRow(
                        label: "德语朗读",
                        tint: BrueckeTheme.masculineBlue,
                        onNormal: { speech.speakGerman(shouldMaskArticle ? word.german : word.germanWithArticle) },
                        onSlow: { speech.speakGerman(shouldMaskArticle ? word.german : word.germanWithArticle, speed: .learningSlow) },
                        onKidsSlow: { speech.speakGerman(shouldMaskArticle ? word.german : word.germanWithArticle, speed: .kidsSlow) }
                    )
                    .padding(.top, 6)
                }

            case .zhToDe:
                VStack(spacing: 12) {
                    Text(word.chineseMeaning)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)

                    if showEnglishHintOnFront {
                        Text("EN 提示：\(word.englishAnchor)")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(BrueckeTheme.modifierTeal)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(BrueckeTheme.modifierTeal.opacity(0.12), in: Capsule())
                    } else {
                        Button("点此查看英语桥接提示") {
                            showEnglishHintOnFront = true
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    }
                }

            case .enToDe:
                VStack(spacing: 10) {
                    Text(word.englishAnchor)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text(word.englishIPA)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text(word.chineseMeaning)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)

                    PronunciationControlRow(
                        label: "英语朗读",
                        tint: BrueckeTheme.modifierTeal,
                        onNormal: { speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent) },
                        onSlow: { speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent, slow: true) }
                    )
                    .padding(.top, 6)
                }

            case .zhToEn:
                VStack(spacing: 12) {
                    Text(word.chineseMeaning)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)

                    Text("德语对照：\(word.germanWithArticle)")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(word.accentColor)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(word.accentColor.opacity(0.12), in: Capsule())
                }
            }

            Spacer()

            Text(settings.enableSwipeGestures ? "轻点翻卡 · 左滑重来 · 右滑认识" : "轻点卡片或点击下方按钮揭晓答案")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
        .contentShape(Rectangle())
        .onTapGesture {
            revealAnswer(for: word)
        }
    }

    private func backCard(word: WordEntry) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                // Header: Gender + Plural + Level
                HStack(spacing: 8) {
                    if let gender = word.gender {
                        WordTagBadge(text: gender.shortLabel, color: gender.themeColor)
                    } else {
                        WordTagBadge(text: word.partOfSpeech.chineseLabel, color: word.partOfSpeech.themeColor)
                    }
                    WordTagBadge(text: word.level.rawValue, color: .secondary)
                    if let plural = word.plural {
                        Text("复数 \(plural)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                }

                // Main German Display
                VStack(alignment: .leading, spacing: 6) {
                    SyllableColoredText(
                        text: word.germanWithArticle,
                        enabled: settings.enableSyllableColoring,
                        baseColor: word.accentColor,
                        font: .system(size: 32 * settings.readerFontScale.scaleFactor, weight: .bold, design: .rounded)
                    )

                    HStack(spacing: 12) {
                        Text(word.ipa)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    PronunciationControlRow(
                        label: "德语",
                        tint: word.accentColor,
                        onNormal: { speech.speakGerman(word.germanWithArticle) },
                        onSlow: { speech.speakGerman(word.germanWithArticle, speed: .learningSlow) },
                        onKidsSlow: { speech.speakGerman(word.germanWithArticle, speed: .kidsSlow) }
                    )
                }

                // False Friend Alert Banner
                if let trap = word.falseFriendTrap {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(BrueckeTheme.warningRed)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("假朋友红牌警示")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(BrueckeTheme.warningRed)
                            Text(trap)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.warningRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Chinese Base & English Bridge Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("中文释义")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        WordTagBadge(
                            text: word.bridgeType.badgeTitle,
                            color: word.bridgeType.isWarning ? BrueckeTheme.warningRed : BrueckeTheme.modifierTeal
                        )
                    }

                    Text(word.chineseMeaning)
                        .font(.title3.weight(.bold))

                    Divider()

                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("英语锚点：\(word.englishAnchor)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(BrueckeTheme.modifierTeal)
                            Text(word.englishIPA)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent)
                        } label: {
                            Image(systemName: "speaker.wave.2.circle.fill")
                                .font(.title2)
                                .foregroundStyle(BrueckeTheme.modifierTeal)
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("英语拓展搭配：\(word.englishExtension)")
                            .font(.caption.weight(.semibold))
                        Text(word.englishExtensionZH)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.modifierTeal.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Label(word.bridgeNote, systemImage: "lightbulb.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                // Grammar & Gender Rule Hint
                if word.genderRuleHint != nil || word.grammarForms != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        if let forms = word.grammarForms {
                            Label(forms, systemImage: "text.book.closed.fill")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(BrueckeTheme.verbAmber)
                        }
                        if let rule = word.genderRuleHint {
                            Label(rule, systemImage: "sparkles")
                                .font(.caption)
                                .foregroundStyle(word.accentColor)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(word.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Trilingual Example Sentence
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("三语场景例句")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            speech.speakGerman(word.exampleDE, speed: settings.preferredSlowSpeed)
                        } label: {
                            Label("慢速例句", systemImage: "tortoise.fill")
                                .font(.caption.weight(.medium))
                        }
                        Button {
                            shadowingWord = word
                        } label: {
                            Label("跟读评分", systemImage: "mic.fill")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(BrueckeTheme.neuterGreen)
                        }
                        .padding(.leading, 8)
                    }

                    SyllableColoredText(
                        text: word.exampleDE,
                        enabled: settings.enableSyllableColoring,
                        font: .system(size: 16 * settings.readerFontScale.scaleFactor, weight: .semibold)
                    )
                    Text(word.exampleEN)
                        .font(.caption)
                        .foregroundStyle(BrueckeTheme.modifierTeal)
                    Text(word.exampleZH)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
    }

    // MARK: - Bottom FSRS Bar

    @ViewBuilder
    private func bottomActionBar(word: WordEntry, card: ReviewCard) -> some View {
        if !isFlipped {
            Button {
                revealAnswer(for: word)
            } label: {
                Text("显示答案")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        } else {
            let previews = settings.fsrsEngine.previewAllRatings(for: card.fsrsState)
            HStack(spacing: 8) {
                ForEach(FSRSRating.allCases) { rating in
                    let intervalText = previews[rating]?.formattedInterval ?? ""
                    Button {
                        applyRating(rating, word: word, card: card)
                    } label: {
                        VStack(spacing: 4) {
                            Text(rating.chineseTitle)
                                .font(.subheadline.weight(.bold))
                            Text(intervalText)
                                .font(.caption2)
                                .opacity(0.88)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(.white)
                        .background(rating.themeColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private func revealAnswer(for word: WordEntry) {
        guard !isFlipped else { return }
        isFlipped = true
        flipHapticTrigger += 1
        if direction == .zhToEn {
            speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent)
        } else {
            speech.speakGerman(word.germanWithArticle)
        }
    }

    private func applyRating(_ rating: FSRSRating, word: WordEntry, card: ReviewCard) {
        let wasNew = card.state == .new
        let result = settings.fsrsEngine.schedule(card: card.fsrsState, rating: rating)
        card.apply(result.updatedCard)

        let log = StudyLog(
            wordId: word.id,
            direction: direction,
            rating: rating,
            isNewCard: wasNew,
            source: "flashcard"
        )
        modelContext.insert(log)
        try? modelContext.save()

        rateHapticTrigger += 1
        completedCount += 1

        if rating == .again {
            againCount += 1
            // Re-insert failed card 3 positions ahead so the user immediately consolidates it
            let insertAt = min(currentIndex + 3, queue.count)
            queue.insert(word, at: insertAt)
        }

        isFlipped = false
        showEnglishHintOnFront = false
        currentIndex += 1
        autoSpeakIfEnabled()
    }

    // MARK: - Completion Screen

    private var completionView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 68))
                .foregroundStyle(BrueckeTheme.neuterGreen)

            Text("本轮学习完成！")
                .font(.title.weight(.bold))

            Text("Sehr gut! 本轮共完成 \(completedCount) 次记忆提取，其中重来巩固 \(againCount) 次。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            Button {
                dismiss()
            } label: {
                Text("返回今日主页")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .foregroundStyle(.white)
                    .background(BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 32)
            .padding(.top, 10)
            Spacer()
        }
    }
}
