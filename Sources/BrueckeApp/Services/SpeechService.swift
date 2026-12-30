import AVFoundation
import Foundation
import Observation
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@MainActor
@Observable
final class SpeechService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var activeContinuation: CheckedContinuation<Bool, Never>?
    var isSpeaking: Bool = false

    override init() {
        super.init()
        synthesizer.delegate = self
        restorePlaybackSession()
    }

    func restorePlaybackSession() {
        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            // Safe fallback on simulator/preview
        }
        #endif
    }

    func speakGerman(_ text: String, slow: Bool = false) {
        speakGerman(text, speed: slow ? .learningSlow : .normal)
    }

    func speakGerman(_ text: String, speed: SpeechSpeedPreset) {
        speak(text, languageCode: "de-DE", rate: speed.utteranceRate)
    }

    func speakEnglish(_ text: String, accent: EnglishAccent = .us, slow: Bool = false) {
        speak(text, languageCode: accent.rawValue, rate: slow ? SpeechSpeedPreset.learningSlow.utteranceRate : SpeechSpeedPreset.normal.utteranceRate)
    }

    func speakChinese(_ text: String) {
        speak(text, languageCode: "zh-CN", rate: 0.49)
    }

    /// Speaks text and suspends until finished (returns true) or cancelled/stopped (returns false).
    func speakAndWait(_ text: String, languageCode: String, rate: Float) async -> Bool {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return true }

        finishPendingContinuation(completedNormally: false)
        restorePlaybackSession()

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        return await withCheckedContinuation { continuation in
            self.activeContinuation = continuation

            let utterance = AVSpeechUtterance(string: cleaned)
            utterance.voice = bestVoice(for: languageCode)
            utterance.rate = rate
            utterance.pitchMultiplier = 1.0
            utterance.preUtteranceDelay = 0.04

            self.isSpeaking = true
            self.synthesizer.speak(utterance)
        }
    }

    func stop() {
        finishPendingContinuation(completedNormally: false)
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
    }

    private func speak(_ text: String, languageCode: String, rate: Float) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        finishPendingContinuation(completedNormally: false)
        restorePlaybackSession()

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = bestVoice(for: languageCode)
        utterance.rate = rate
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.03

        isSpeaking = true
        synthesizer.speak(utterance)
    }

    private func finishPendingContinuation(completedNormally: Bool) {
        if let continuation = activeContinuation {
            activeContinuation = nil
            continuation.resume(returning: completedNormally)
        }
    }

    private func bestVoice(for languageCode: String) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.lowercased() == languageCode.lowercased()
        }
        if let premium = voices.first(where: { $0.quality == .premium }) {
            return premium
        }
        if let enhanced = voices.first(where: { $0.quality == .enhanced }) {
            return enhanced
        }
        return voices.first ?? AVSpeechSynthesisVoice(language: languageCode)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.finishPendingContinuation(completedNormally: true)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.finishPendingContinuation(completedNormally: false)
        }
    }
}
