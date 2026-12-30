import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct StoryReaderView: View {
    let story: GradedStory

    @Environment(SpeechService.self) private var speech
    @Environment(AppSettings.self) private var settings
    @Query private var allWords: [WordEntry]

    @State private var selectedSpeed: SpeechSpeedPreset = .kidsSlow
    @State private var showSyllables: Bool = true
    @State private var showTranslations: Bool = true
    @State private var isAutoPlaying: Bool = false
    @State private var activeLineId: String?
    @State private var playbackTask: Task<Void, Never>?
    @State private var shadowingLine: StoryLine?
    @State private var miniFlashcardSession: StudySessionConfig?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    readerControlHeader
                    kidsTipBanner

                    ForEach(story.lines) { line in
                        sentenceCard(line)
                            .id(line.id)
                    }

                    if !linkedWords.isEmpty {
                        linkedWordsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onChange(of: activeLineId) { _, newId in
                guard let newId else { return }
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo(newId, anchor: .center)
                }
            }
        }
        .background(BrueckeTheme.groupedBackground)
        .navigationTitle(story.titleZH)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedSpeed = story.recommendedSpeed
            showSyllables = settings.enableSyllableColoring
        }
        .onDisappear {
            stopAutoPlay()
        }
        .sheet(item: $shadowingLine) { line in
            ShadowingPracticeSheet(
                targetGerman: line.german,
                chineseHint: line.chinese,
                englishHint: line.english,
                speed: selectedSpeed
            )
        }
        .fullScreenCover(item: $miniFlashcardSession) { config in
            FlashcardSessionView(config: config)
        }
    }

    private var linkedWords: [WordEntry] {
        let idSet = Set(story.keyWordIds)
        return allWords.filter { idSet.contains($0.id) }
    }

    // MARK: - Controls

    private var readerControlHeader: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                SyllableColoredText(
                    text: story.titleDE,
                    enabled: showSyllables,
                    font: .title3.weight(.bold)
                )
                Text(story.titleZH)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Picker("朗读语速", selection: $selectedSpeed) {
                ForEach(SpeechSpeedPreset.allCases) { preset in
                    Text(preset.shortLabel).tag(preset)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 10) {
                Button {
                    toggleAutoPlay()
                } label: {
                    Label(isAutoPlaying ? "暂停全文" : "全文慢速伴读", systemImage: isAutoPlaying ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(.white)
                        .background(isAutoPlaying ? BrueckeTheme.verbAmber : BrueckeTheme.masculineBlue, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    showSyllables.toggle()
                } label: {
                    Label("蓝红音节", systemImage: "textformat.abc")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .foregroundStyle(showSyllables ? .white : .primary)
                        .background(showSyllables ? BrueckeTheme.feminineRed : Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    showTranslations.toggle()
                } label: {
                    Label("译文", systemImage: showTranslations ? "eye.fill" : "eye.slash")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .foregroundStyle(showTranslations ? .white : .primary)
                        .background(showTranslations ? BrueckeTheme.modifierTeal : Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var kidsTipBanner: some View {
        Label(story.kidsMethodTip, systemImage: "lightbulb.fill")
            .font(.caption)
            .foregroundStyle(BrueckeTheme.verbAmber)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BrueckeTheme.verbAmber.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Sentence Card

    private func sentenceCard(_ line: StoryLine) -> some View {
        let isActive = activeLineId == line.id
        let germanSize = 18.0 * settings.readerFontScale.scaleFactor

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                if let speaker = line.speaker {
                    WordTagBadge(text: speaker, color: BrueckeTheme.pluralPurple)
                }
                Spacer()
                Button {
                    stopAutoPlay()
                    activeLineId = line.id
                    speech.speakGerman(line.german, speed: selectedSpeed)
                } label: {
                    Label(selectedSpeed.shortLabel, systemImage: "speaker.wave.2.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(BrueckeTheme.masculineBlue)
                        .background(BrueckeTheme.masculineBlue.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    stopAutoPlay()
                    shadowingLine = line
                } label: {
                    Label("跟读评分", systemImage: "mic.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(BrueckeTheme.neuterGreen)
                        .background(BrueckeTheme.neuterGreen.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            SyllableColoredText(
                text: line.german,
                enabled: showSyllables,
                font: .system(size: germanSize, weight: .semibold, design: .rounded)
            )
            .lineSpacing(5)
            .onTapGesture {
                stopAutoPlay()
                activeLineId = line.id
                speech.speakGerman(line.german, speed: selectedSpeed)
            }

            if showTranslations {
                Text(line.english)
                    .font(.subheadline)
                    .foregroundStyle(BrueckeTheme.modifierTeal)
                Text(line.chinese)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let note = line.note {
                Text("💡 \(note)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isActive ? BrueckeTheme.masculineBlue : Color.clear, lineWidth: 2)
        )
    }

    // MARK: - Linked Vocabulary

    private var linkedWordsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("本篇出现的核心词汇")
                    .font(.headline)
                Spacer()
                Button("卡片专练") {
                    stopAutoPlay()
                    miniFlashcardSession = StudySessionConfig(
                        title: story.titleZH,
                        direction: settings.defaultDirection,
                        wordIds: linkedWords.map(\.id)
                    )
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }

            ForEach(linkedWords) { word in
                NavigationLink {
                    WordDetailView(word: word)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(word.germanWithArticle)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(word.accentColor)
                            Text("\(word.chineseMeaning) · EN: \(word.englishAnchor)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 6)
    }

    // MARK: - Auto Play Engine

    private func toggleAutoPlay() {
        if isAutoPlaying {
            stopAutoPlay()
        } else {
            startAutoPlay()
        }
    }

    private func startAutoPlay() {
        stopAutoPlay()
        isAutoPlaying = true
        playbackTask = Task { @MainActor in
            for line in story.lines {
                if Task.isCancelled || !isAutoPlaying { break }
                activeLineId = line.id
                let finished = await speech.speakAndWait(
                    line.german,
                    languageCode: "de-DE",
                    rate: selectedSpeed.utteranceRate
                )
                if !finished || Task.isCancelled || !isAutoPlaying { break }
                try? await Task.sleep(for: .milliseconds(550))
            }
            isAutoPlaying = false
        }
    }

    private func stopAutoPlay() {
        isAutoPlaying = false
        playbackTask?.cancel()
        playbackTask = nil
        speech.stop()
    }
}

// MARK: - Native German Shadowing Practice Sheet

struct ShadowingPracticeSheet: View {
    let targetGerman: String
    let chineseHint: String
    let englishHint: String
    let speed: SpeechSpeedPreset

    @Environment(\.dismiss) private var dismiss
    @Environment(SpeechService.self) private var speech
    @State private var recognizer = SpeechRecognizerService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("跟读目标句子")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        SyllableColoredText(
                            text: targetGerman,
                            enabled: true,
                            font: .title3.weight(.bold)
                        )
                        .lineSpacing(5)

                        Text(chineseHint)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(englishHint)
                            .font(.caption)
                            .foregroundStyle(BrueckeTheme.modifierTeal)

                        HStack(spacing: 10) {
                            Button {
                                speech.speakGerman(targetGerman, speed: .kidsSlow)
                            } label: {
                                Label("0.55x 超慢示范", systemImage: "tortoise.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(BrueckeTheme.masculineBlue)
                                    .background(BrueckeTheme.masculineBlue.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                speech.speakGerman(targetGerman, speed: speed)
                            } label: {
                                Label("\(speed.shortLabel) 示范", systemImage: "speaker.wave.2.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(.primary)
                                    .background(Color.primary.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 4)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Mic Action Button
                    VStack(spacing: 10) {
                        Button {
                            if recognizer.isRecording {
                                recognizer.stopShadowing(speechService: speech)
                            } else {
                                Task {
                                    await recognizer.startShadowing(targetText: targetGerman, speechService: speech)
                                }
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(recognizer.isRecording ? BrueckeTheme.warningRed : BrueckeTheme.neuterGreen)
                                    .frame(width: 82, height: 82)
                                    .shadow(color: (recognizer.isRecording ? BrueckeTheme.warningRed : BrueckeTheme.neuterGreen).opacity(0.35), radius: 12)
                                Image(systemName: recognizer.isRecording ? "stop.fill" : "mic.fill")
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .buttonStyle(.plain)

                        Text(recognizer.isRecording ? "正在聆听你的德语发音… 读完请点停止" : "点击麦克风开始德语跟读")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)

                    if let err = recognizer.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(BrueckeTheme.warningRed)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(BrueckeTheme.warningRed.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if !recognizer.transcript.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("识别到的你的发音")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(recognizer.transcript)
                                .font(.body.weight(.medium))
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if let eval = recognizer.lastEvaluation, !recognizer.isRecording {
                        evaluationCard(eval)
                    }
                }
                .padding(16)
            }
            .background(BrueckeTheme.groupedBackground)
            .navigationTitle("德语跟读评分")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        recognizer.stopShadowing(speechService: speech)
                        dismiss()
                    }
                }
            }
            .onDisappear {
                recognizer.stopShadowing(speechService: speech)
            }
        }
    }

    private func evaluationCard(_ eval: ShadowingEvaluation) -> some View {
        let scoreColor: Color = eval.scorePercent >= 80
            ? BrueckeTheme.neuterGreen
            : (eval.scorePercent >= 55 ? BrueckeTheme.verbAmber : BrueckeTheme.warningRed)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("匹配得分")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(eval.scorePercent) 分")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(scoreColor)
            }

            Text(eval.feedback)
                .font(.subheadline)
                .foregroundStyle(scoreColor)

            // Word-by-word color pills
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(eval.tokens) { token in
                    Text(token.display)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(token.isMatched ? BrueckeTheme.neuterGreen : BrueckeTheme.warningRed)
                        .background(
                            (token.isMatched ? BrueckeTheme.neuterGreen : BrueckeTheme.warningRed).opacity(0.12),
                            in: Capsule()
                        )
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
