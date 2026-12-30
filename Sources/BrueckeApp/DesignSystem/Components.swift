import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct WordTagBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.14), in: Capsule())
    }
}

struct DualActivityRing: View {
    let outerProgress: Double
    let innerProgress: Double
    let outerColor: Color
    let innerColor: Color
    var size: CGFloat = 104

    var body: some View {
        ZStack {
            Circle()
                .stroke(outerColor.opacity(0.16), lineWidth: 12)
            Circle()
                .trim(from: 0, to: min(max(outerProgress, 0.02), 1.0))
                .stroke(
                    outerColor,
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.6), value: outerProgress)

            Circle()
                .stroke(innerColor.opacity(0.16), lineWidth: 10)
                .padding(16)
            Circle()
                .trim(from: 0, to: min(max(innerProgress, 0.02), 1.0))
                .stroke(
                    innerColor,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .padding(16)
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.6), value: innerProgress)
        }
        .frame(width: size, height: size)
    }
}

struct GermanUmlautToolbar: View {
    let onInsert: (String) -> Void
    private let keys = ["ä", "ö", "ü", "ß", "Ä", "Ö", "Ü"]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(keys, id: \.self) { char in
                Button {
                    onInsert(char)
                } label: {
                    Text(char)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(BrueckeTheme.surfaceCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct PronunciationControlRow: View {
    let label: String
    let tint: Color
    let onNormal: () -> Void
    let onSlow: () -> Void
    var onKidsSlow: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onNormal) {
                Label(label, systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .foregroundStyle(tint)
                    .background(tint.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onSlow) {
                Label("0.72x", systemImage: "tortoise.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .foregroundStyle(.secondary)
                    .background(Color.primary.opacity(0.06), in: Capsule())
            }
            .buttonStyle(.plain)

            if let onKidsSlow {
                Button(action: onKidsSlow) {
                    Text("0.55x 超慢")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .foregroundStyle(BrueckeTheme.verbAmber)
                        .background(BrueckeTheme.verbAmber.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
