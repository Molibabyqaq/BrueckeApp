import SwiftData
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct WordDetailView: View {
    @Bindable var word: WordEntry

    @Environment(\.modelContext) private var modelContext
    @Environment(SpeechService.self) private var speech
    @Environment(AppSettings.self) private var settings
    @State private var showShadowing: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Hero Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        if let gender = word.gender {
                            WordTagBadge(text: gender.fullChineseLabel, color: gender.themeColor)
                        } else {
                            WordTagBadge(text: word.partOfSpeech.chineseLabel, color: word.partOfSpeech.themeColor)
                        }
                        WordTagBadge(text: word.level.rawValue, color: .secondary)
                        WordTagBadge(text: word.scenario.title, color: BrueckeTheme.masculineBlue)
                    }

                    SyllableColoredText(
                        text: word.germanWithArticle,
                        enabled: settings.enableSyllableColoring,
                        baseColor: word.accentColor,
                        font: .system(size: 34 * settings.readerFontScale.scaleFactor, weight: .bold, design: .rounded)
                    )

                    Text(word.ipa)
                        .font(.callout)
                        .foregroundStyle(.secondary)

                    if let plural = word.plural {
                        Text("复数形式：\(plural)")
                            .font(.subheadline.weight(.medium))
                    }

                    PronunciationControlRow(
                        label: "德语朗读",
                        tint: word.accentColor,
                        onNormal: { speech.speakGerman(word.germanWithArticle) },
                        onSlow: { speech.speakGerman(word.germanWithArticle, speed: .learningSlow) },
                        onKidsSlow: { speech.speakGerman(word.germanWithArticle, speed: .kidsSlow) }
                    )
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                if let trap = word.falseFriendTrap {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(BrueckeTheme.warningRed)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("假朋友警示")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(BrueckeTheme.warningRed)
                            Text(trap)
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.warningRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Chinese + English Bridge
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("中文基底与英语桥接")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        WordTagBadge(text: word.bridgeType.badgeTitle, color: BrueckeTheme.modifierTeal)
                    }

                    Text(word.chineseMeaning)
                        .font(.title3.weight(.bold))

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("EN: \(word.englishAnchor)")
                                .font(.headline)
                                .foregroundStyle(BrueckeTheme.modifierTeal)
                            Text(word.englishIPA)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            speech.speakEnglish(word.englishAnchor, accent: settings.englishAccent)
                        } label: {
                            Label("朗读英语", systemImage: "speaker.wave.2.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .foregroundStyle(BrueckeTheme.modifierTeal)
                                .background(BrueckeTheme.modifierTeal.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("英语拓展表达：\(word.englishExtension)")
                            .font(.subheadline.weight(.medium))
                        Text(word.englishExtensionZH)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.modifierTeal.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Label(word.bridgeNote, systemImage: "lightbulb.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Grammar hints
                if word.grammarForms != nil || word.genderRuleHint != nil {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("语法与词性规律")
                            .font(.subheadline.weight(.semibold))
                        if let forms = word.grammarForms {
                            Label(forms, systemImage: "text.book.closed.fill")
                                .font(.subheadline)
                                .foregroundStyle(BrueckeTheme.verbAmber)
                        }
                        if let hint = word.genderRuleHint {
                            Label(hint, systemImage: "sparkles")
                                .font(.subheadline)
                                .foregroundStyle(word.accentColor)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                // Trilingual Example
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("场景三语例句")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Button {
                            speech.speakGerman(word.exampleDE, speed: settings.preferredSlowSpeed)
                        } label: {
                            Label("慢速", systemImage: "tortoise.fill")
                                .font(.caption)
                        }
                        Button {
                            showShadowing = true
                        } label: {
                            Label("跟读评分", systemImage: "mic.fill")
                                .font(.caption)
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
                        .font(.subheadline)
                        .foregroundStyle(BrueckeTheme.modifierTeal)
                    Text(word.exampleZH)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Memory Status
                if let card = word.card(for: .deToZh) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("FSRS 记忆状态（德语主线）")
                            .font(.subheadline.weight(.semibold))
                        HStack {
                            Text("已复习 \(card.reps) 次")
                            Spacer()
                            if card.stability > 0 {
                                Text(String(format: "稳定性 %.1f 天", card.stability))
                            } else {
                                Text("尚未开始学习")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(16)
        }
        .background(BrueckeTheme.groupedBackground)
        .navigationTitle(word.german)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShadowing) {
            ShadowingPracticeSheet(
                targetGerman: word.exampleDE,
                chineseHint: word.exampleZH,
                englishHint: word.exampleEN,
                speed: settings.preferredSlowSpeed
            )
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    word.isBookmarked.toggle()
                    try? modelContext.save()
                } label: {
                    Image(systemName: word.isBookmarked ? "star.fill" : "star")
                        .foregroundStyle(word.isBookmarked ? BrueckeTheme.verbAmber : .secondary)
                }
            }
        }
    }
}
