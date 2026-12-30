import Foundation
import Observation
import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@MainActor
@Observable
final class AppSettings {
    var dailyNewWordGoal: Int {
        didSet { UserDefaults.standard.set(dailyNewWordGoal, forKey: Keys.dailyNewWordGoal) }
    }
    var desiredRetention: Double {
        didSet { UserDefaults.standard.set(desiredRetention, forKey: Keys.desiredRetention) }
    }
    var defaultDirection: StudyDirection {
        didSet { UserDefaults.standard.set(defaultDirection.rawValue, forKey: Keys.defaultDirection) }
    }
    var englishAccent: EnglishAccent {
        didSet { UserDefaults.standard.set(englishAccent.rawValue, forKey: Keys.englishAccent) }
    }
    var autoSpeakOnCardAppear: Bool {
        didSet { UserDefaults.standard.set(autoSpeakOnCardAppear, forKey: Keys.autoSpeakOnCardAppear) }
    }
    var hideGenderColorOnReviewFront: Bool {
        didSet { UserDefaults.standard.set(hideGenderColorOnReviewFront, forKey: Keys.hideGenderColorOnReviewFront) }
    }
    var appearanceMode: AppAppearanceMode {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: Keys.appearanceMode) }
    }
    var readerFontScale: ReaderFontScale {
        didSet { UserDefaults.standard.set(readerFontScale.rawValue, forKey: Keys.readerFontScale) }
    }
    var preferredSlowSpeed: SpeechSpeedPreset {
        didSet { UserDefaults.standard.set(preferredSlowSpeed.rawValue, forKey: Keys.preferredSlowSpeed) }
    }
    var enableSyllableColoring: Bool {
        didSet { UserDefaults.standard.set(enableSyllableColoring, forKey: Keys.enableSyllableColoring) }
    }
    var enableSwipeGestures: Bool {
        didSet { UserDefaults.standard.set(enableSwipeGestures, forKey: Keys.enableSwipeGestures) }
    }

    private enum Keys {
        static let dailyNewWordGoal = "bruecke.dailyNewWordGoal"
        static let desiredRetention = "bruecke.desiredRetention"
        static let defaultDirection = "bruecke.defaultDirection"
        static let englishAccent = "bruecke.englishAccent"
        static let autoSpeakOnCardAppear = "bruecke.autoSpeakOnCardAppear"
        static let hideGenderColorOnReviewFront = "bruecke.hideGenderColorOnReviewFront"
        static let appearanceMode = "bruecke.appearanceMode"
        static let readerFontScale = "bruecke.readerFontScale"
        static let preferredSlowSpeed = "bruecke.preferredSlowSpeed"
        static let enableSyllableColoring = "bruecke.enableSyllableColoring"
        static let enableSwipeGestures = "bruecke.enableSwipeGestures"
    }

    init() {
        let defaults = UserDefaults.standard
        let storedGoal = defaults.integer(forKey: Keys.dailyNewWordGoal)
        self.dailyNewWordGoal = storedGoal > 0 ? storedGoal : 15

        let storedRetention = defaults.double(forKey: Keys.desiredRetention)
        self.desiredRetention = storedRetention >= 0.75 ? storedRetention : 0.90

        if let rawDir = defaults.string(forKey: Keys.defaultDirection),
           let dir = StudyDirection(rawValue: rawDir) {
            self.defaultDirection = dir
        } else {
            self.defaultDirection = .deToZh
        }

        if let rawAccent = defaults.string(forKey: Keys.englishAccent),
           let accent = EnglishAccent(rawValue: rawAccent) {
            self.englishAccent = accent
        } else {
            self.englishAccent = .us
        }

        self.autoSpeakOnCardAppear = defaults.object(forKey: Keys.autoSpeakOnCardAppear) as? Bool ?? true
        self.hideGenderColorOnReviewFront = defaults.object(forKey: Keys.hideGenderColorOnReviewFront) as? Bool ?? true

        if let rawMode = defaults.string(forKey: Keys.appearanceMode),
           let mode = AppAppearanceMode(rawValue: rawMode) {
            self.appearanceMode = mode
        } else {
            self.appearanceMode = .system
        }

        if let rawScale = defaults.string(forKey: Keys.readerFontScale),
           let scale = ReaderFontScale(rawValue: rawScale) {
            self.readerFontScale = scale
        } else {
            self.readerFontScale = .standard
        }

        if let rawSpeed = defaults.string(forKey: Keys.preferredSlowSpeed),
           let speed = SpeechSpeedPreset(rawValue: rawSpeed) {
            self.preferredSlowSpeed = speed
        } else {
            self.preferredSlowSpeed = .kidsSlow
        }

        self.enableSyllableColoring = defaults.object(forKey: Keys.enableSyllableColoring) as? Bool ?? true
        self.enableSwipeGestures = defaults.object(forKey: Keys.enableSwipeGestures) as? Bool ?? true
    }

    var fsrsEngine: FSRSEngine {
        FSRSEngine(desiredRetention: desiredRetention)
    }

    var preferredColorScheme: ColorScheme? {
        switch appearanceMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
