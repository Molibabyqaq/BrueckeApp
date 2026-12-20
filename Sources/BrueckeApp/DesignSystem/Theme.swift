import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(BrueckeCore)
import BrueckeCore
#endif

enum BrueckeTheme {
    static let masculineBlue = adaptiveColor(
        light: (0.00, 0.48, 1.00),
        dark: (0.25, 0.61, 1.00)
    )
    static let feminineRed = adaptiveColor(
        light: (0.88, 0.22, 0.21),
        dark: (1.00, 0.42, 0.42)
    )
    static let neuterGreen = adaptiveColor(
        light: (0.18, 0.52, 0.24),
        dark: (0.30, 0.85, 0.39)
    )
    static let pluralPurple = adaptiveColor(
        light: (0.48, 0.12, 0.64),
        dark: (0.75, 0.35, 0.95)
    )
    static let verbAmber = adaptiveColor(
        light: (0.90, 0.44, 0.00),
        dark: (1.00, 0.62, 0.04)
    )
    static let modifierTeal = adaptiveColor(
        light: (0.00, 0.51, 0.56),
        dark: (0.20, 0.68, 0.90)
    )
    static let warningRed = adaptiveColor(
        light: (0.83, 0.18, 0.18),
        dark: (1.00, 0.27, 0.23)
    )
    static let surfaceCard = Color(uiColorSafe: .secondarySystemGroupedBackground)
    static let groupedBackground = Color(uiColorSafe: .systemGroupedBackground)

    private static func adaptiveColor(
        light: (CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat)
    ) -> Color {
        #if canImport(UIKit)
        return Color(UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(red: dark.0, green: dark.1, blue: dark.2, alpha: 1.0)
            }
            return UIColor(red: light.0, green: light.1, blue: light.2, alpha: 1.0)
        })
        #else
        return Color(red: light.0, green: light.1, blue: light.2)
        #endif
    }
}

private extension Color {
    init(uiColorSafe systemColor: SystemColorToken) {
        #if canImport(UIKit)
        switch systemColor {
        case .secondarySystemGroupedBackground:
            self.init(uiColor: .secondarySystemGroupedBackground)
        case .systemGroupedBackground:
            self.init(uiColor: .systemGroupedBackground)
        }
        #else
        self = .gray.opacity(0.1)
        #endif
    }

    enum SystemColorToken {
        case secondarySystemGroupedBackground
        case systemGroupedBackground
    }
}

extension GrammaticalGender {
    var themeColor: Color {
        switch self {
        case .masculine: return BrueckeTheme.masculineBlue
        case .feminine: return BrueckeTheme.feminineRed
        case .neuter: return BrueckeTheme.neuterGreen
        case .pluralOnly: return BrueckeTheme.pluralPurple
        }
    }
}

extension PartOfSpeech {
    var themeColor: Color {
        switch self {
        case .noun: return BrueckeTheme.masculineBlue
        case .verb: return BrueckeTheme.verbAmber
        case .adjective, .adverb: return BrueckeTheme.modifierTeal
        case .phrase: return BrueckeTheme.pluralPurple
        }
    }
}

extension WordEntry {
    var accentColor: Color {
        if let gender {
            return gender.themeColor
        }
        return partOfSpeech.themeColor
    }
}

extension FSRSRating {
    var themeColor: Color {
        switch self {
        case .again: return BrueckeTheme.warningRed
        case .hard: return BrueckeTheme.verbAmber
        case .good: return BrueckeTheme.neuterGreen
        case .easy: return BrueckeTheme.masculineBlue
        }
    }
}
