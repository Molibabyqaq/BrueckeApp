import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

private enum AudioSourceFilter: String, CaseIterable, Identifiable {
    case all = "全部 100 词"
    case mistakes = "错词强化本"
    case bookmarked = "收藏生词本"
    case dailySpoken = "日常口语"
    case studyGermany = "德国留学"
    case workGermany = "德国职场"
    case falseFriends = "假朋友"

    var id: String { rawValue }
}

struct ListeningPlayerView: View {
    let decks: [WordDeck]
    let allWords: [WordEntry]

    @Environment(\.dismiss) private var dismiss
    @Environment(SpeechService.self) private var speech
    @Environment(AppSettings.self) private var settings

    @State private var sourceFilter: AudioSourceFilter = .all
    @State private var speedPreset: SpeechSpeedPreset = .kidsSlow
    @State private var speakChinese: Bool = true
    @State private var speakEnglish: Bool = true
    @State private var speakExample: Bool = true
    @State private var loopPlaylist: Bool = true

    @State private var currentIndex: Int = 0
    @State private var isPlaying: Bool = false
    @State private var phaseLabel: String = "点击播放开始磨耳朵"
    @State private var loopTask: Task<Void, Never>?

    private var playlist: [WordEntry] {
        let base: [WordEntry]
        switch sourceFilter {
        case .all:
            base = allWords
        case .mistakes:
            base = allWords.filter { ($0.card(for: .deToZh)?.lapses ?? 0) > 0 }
        case .bookmarked:
            base = allWords.filter { $0.isBookmarked }
        case .dailySpoken:
            base = allWords.filter { $0.scenario == .dailySpoken }
        case .studyGermany:
            base = allWords.filter { $0.scenario == .studyGermany }
        case .workGermany:
            base = allWords.filter { $0.scenario == .workGermany }
        case .falseFriends:
            base = allWords.filter { $0.falseFriendTrap != nil }
        }
        return base.isEmpty ? allWords : base
    }

    private var currentWord: WordEntry? {
        guard !playlist.isEmpty else { return nil }
        let safeIndex = min(max(0, currentIndex), playlist.count - 1)
        return playlist[safeIndex]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Playlist Source Picker
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AudioSourceFilter.allCases) { src in
                            let selected = sourceFilter == src
                            Button {
                                stopPlayback()
                                sourceFilter = src
                                currentIndex = 0
                            } label: {
                                Text(src.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .foregroundStyle(selected ? .white : .primary)
                                    .background(selected ? BrueckeTheme.masculineBlue : BrueckeTheme.surfaceCard, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                // Now Playing Card
                if let word = currentWord {
                    VStack(spacing: 14) {
                        HStack {
                            WordTagBadge(text: "\(min(currentIndex + 1, playlist.count)) / \(playlist.count)", color: .secondary)
                            Spacer()
                            WordTagBadge(text: phaseLabel, color: BrueckeTheme.masculineBlue)
                        }

                        Spacer(minLength: 8)

                        SyllableColoredText(
                            text: word.germanWithArticle,
                            enabled: settings.enableSyllableColoring,
                            baseColor: word.accentColor,
                            font: .system(size: 32, weight: .bold, design: .rounded)
                        )
                        .multilineTextAlignment(.center)

                        Text(word.ipa)
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        Text(word.chineseMeaning)
                            .font(.title3.weight(.bold))

                        Text("EN: \(word.englishAnchor)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(BrueckeTheme.modifierTeal)

                        if speakExample {
                            VStack(spacing: 4) {
                                Text(word.exampleDE)
                                    .font(.subheadline.weight(.semibold))
                                    .multilineTextAlignment(.center)
                                Text(word.exampleZH)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        Spacer(minLength: 8)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 16)
                }

                // Speed & Content Options
                VStack(spacing: 10) {
                    Picker("德语语速", selection: $speedPreset) {
                        ForEach(SpeechSpeedPreset.allCases) { preset in
                            Text(preset.title).tag(preset)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 8) {
                        optionTogglePill("中文", isOn: $speakChinese)
                        optionTogglePill("英语", isOn: $speakEnglish)
                        optionTogglePill("例句", isOn: $speakExample)
                        optionTogglePill("循环", isOn: $loopPlaylist)
                    }
                }
                .padding(.horizontal, 16)

                // Transport Controls
                HStack(spacing: 36) {
                    Button {
                        jumpBy(-1)
                    } label: {
                        Image(systemName: "backward.end.fill")
                            .font(.title)
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        if isPlaying {
                            stopPlayback()
                        } else {
                            startPlayback()
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(BrueckeTheme.masculineBlue)
                                .frame(width: 68, height: 68)
                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .font(.title.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)

                    Button {
                        jumpBy(1)
                    } label: {
                        Image(systemName: "forward.end.fill")
                            .font(.title)
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 18)
            }
            .padding(.top, 10)
            .background(BrueckeTheme.groupedBackground)
            .navigationTitle("随身听磨耳朵")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        stopPlayback()
                        dismiss()
                    }
                }
            }
            .onAppear {
                speedPreset = settings.preferredSlowSpeed
            }
            .onDisappear {
                stopPlayback()
            }
        }
    }

    private func optionTogglePill(_ title: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(isOn.wrappedValue ? .white : .secondary)
                .background(isOn.wrappedValue ? BrueckeTheme.neuterGreen : BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func jumpBy(_ delta: Int) {
        let wasPlaying = isPlaying
        stopPlayback()
        guard !playlist.isEmpty else { return }
        currentIndex = (currentIndex + delta + playlist.count) % playlist.count
        if wasPlaying {
            startPlayback()
        }
    }

    private func startPlayback() {
        stopPlayback()
        guard !playlist.isEmpty else { return }
        isPlaying = true

        loopTask = Task { @MainActor in
            while isPlaying && !Task.isCancelled {
                let list = playlist
                guard !list.isEmpty else { break }
                if currentIndex >= list.count { currentIndex = 0 }
                let word = list[currentIndex]

                // 1. German slow / selected speed
                phaseLabel = "德语朗读 (\(speedPreset.shortLabel))"
                guard await speech.speakAndWait(word.germanWithArticle, languageCode: "de-DE", rate: speedPreset.utteranceRate),
                      isPlaying, !Task.isCancelled else { break }
                try? await Task.sleep(for: .milliseconds(450))

                // 2. German normal reinforcement if currently in slow mode
                if speedPreset != .normal {
                    phaseLabel = "德语常速复听"
                    guard await speech.speakAndWait(word.germanWithArticle, languageCode: "de-DE", rate: SpeechSpeedPreset.normal.utteranceRate),
                          isPlaying, !Task.isCancelled else { break }
                    try? await Task.sleep(for: .milliseconds(350))
                }

                // 3. Chinese base meaning
                if speakChinese {
                    phaseLabel = "中文释义"
                    guard await speech.speakAndWait(word.chineseMeaning, languageCode: "zh-CN", rate: 0.50),
                          isPlaying, !Task.isCancelled else { break }
                    try? await Task.sleep(for: .milliseconds(350))
                }

                // 4. English bridge anchor
                if speakEnglish {
                    phaseLabel = "英语桥接"
                    guard await speech.speakAndWait(word.englishAnchor, languageCode: settings.englishAccent.rawValue, rate: 0.48),
                          isPlaying, !Task.isCancelled else { break }
                    try? await Task.sleep(for: .milliseconds(400))
                }

                // 5. German example sentence at chosen speed
                if speakExample {
                    phaseLabel = "德语场景例句"
                    guard await speech.speakAndWait(word.exampleDE, languageCode: "de-DE", rate: speedPreset.utteranceRate),
                          isPlaying, !Task.isCancelled else { break }
                    try? await Task.sleep(for: .milliseconds(700))
                }

                if currentIndex + 1 < list.count {
                    currentIndex += 1
                } else if loopPlaylist {
                    currentIndex = 0
                } else {
                    break
                }
            }
            isPlaying = false
            phaseLabel = "已暂停"
        }
    }

    private func stopPlayback() {
        isPlaying = false
        loopTask?.cancel()
        loopTask = nil
        speech.stop()
        phaseLabel = "已暂停"
    }
}
