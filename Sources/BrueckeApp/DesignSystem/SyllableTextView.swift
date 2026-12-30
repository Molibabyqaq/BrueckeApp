import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

/// Renders German text with optional German elementary school "Silbenmethode"
/// (alternating blue and red syllable coloring) to make long German words easy to read.
struct SyllableColoredText: View {
    let text: String
    let enabled: Bool
    var baseColor: Color = .primary
    var font: Font = .body

    private let syllabifier = GermanSyllabifier()

    var body: some View {
        if enabled {
            Text(buildAttributedString())
                .font(font)
        } else {
            Text(text)
                .font(font)
                .foregroundStyle(baseColor)
        }
    }

    private func buildAttributedString() -> AttributedString {
        var result = AttributedString()
        var currentWord = ""

        func flushWord() {
            guard !currentWord.isEmpty else { return }
            let syllables = syllabifier.syllabifyWord(currentWord)
            for (idx, syl) in syllables.enumerated() {
                var part = AttributedString(syl)
                part.foregroundColor = (idx % 2 == 0)
                    ? BrueckeTheme.masculineBlue
                    : BrueckeTheme.feminineRed
                result.append(part)
            }
            currentWord = ""
        }

        for ch in text {
            if ch.isLetter {
                currentWord.append(ch)
            } else {
                flushWord()
                var nonLetter = AttributedString(String(ch))
                nonLetter.foregroundColor = baseColor
                result.append(nonLetter)
            }
        }
        flushWord()
        return result
    }
}
