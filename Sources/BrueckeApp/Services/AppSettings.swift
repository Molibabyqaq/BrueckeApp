import Foundation
import Observation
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

    private enum Keys {
        static let dailyNewWordGoal = "bruecke.dailyNewWordGoal"
        static let desiredRetention = "bruecke.desiredRetention"
        static let defaultDirection = "bruecke.defaultDirection"
        static let englishAccent = "bruecke.englishAccent"
        static let autoSpeakOnCardAppear = "bruecke.autoSpeakOnCardAppear"
        static let hideGenderColorOnReviewFront = "bruecke.hideGenderColorOnReviewFront"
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

        if defaults.object(forKey: Keys.autoSpeakOnCardAppear) != nil {
            self.autoSpeakOnCardAppear = defaults.bool(forKey: Keys.autoSpeakOnCardAppear)
        } else {
            self.autoSpeakOnCardAppear = true
        }

        if defaults.object(forKey: Keys.hideGenderColorOnReviewFront) != nil {
            self.hideGenderColorOnReviewFront = defaults.bool(forKey: Keys.hideGenderColorOnReviewFront)
        } else {
            self.hideGenderColorOnReviewFront = true
        }
    }

    var fsrsEngine: FSRSEngine {
        FSRSEngine(desiredRetention: desiredRetention)
    }
}
