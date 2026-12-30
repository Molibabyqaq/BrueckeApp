import AVFoundation
import Foundation
import Observation
import Speech
#if canImport(BrueckeCore)
import BrueckeCore
#endif

@MainActor
@Observable
final class SpeechRecognizerService {
    var isRecording: Bool = false
    var transcript: String = ""
    var errorMessage: String?
    var lastEvaluation: ShadowingEvaluation?

    private var audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))
    private let scorer = PronunciationScorer()
    private var currentTargetText: String = ""

    func startShadowing(targetText: String, speechService: SpeechService) async {
        speechService.stop()
        resetState()
        currentTargetText = targetText

        let authorized = await requestPermissions()
        guard authorized else { return }

        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "当前设备暂不支持德语语音识别，请在系统设置开启听写功能。"
            return
        }

        do {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            #endif

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = false
            }
            self.recognitionRequest = request

            let inputNode = audioEngine.inputNode
            inputNode.removeTap(onBus: 0)
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak request] buffer, _ in
                request?.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let result {
                        self.transcript = result.bestTranscription.formattedString
                        self.lastEvaluation = self.scorer.evaluate(
                            target: self.currentTargetText,
                            recognized: self.transcript
                        )
                        if result.isFinal {
                            self.stopShadowing(speechService: speechService)
                        }
                    }
                    if let error, self.isRecording {
                        if self.transcript.isEmpty {
                            self.errorMessage = "识别中断：\(error.localizedDescription)"
                        }
                        self.stopShadowing(speechService: speechService)
                    }
                }
            }
        } catch {
            errorMessage = "无法启动麦克风：\(error.localizedDescription)"
            stopShadowing(speechService: speechService)
        }
    }

    func stopShadowing(speechService: SpeechService) {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil

        if isRecording {
            isRecording = false
            lastEvaluation = scorer.evaluate(target: currentTargetText, recognized: transcript)
        }
        speechService.restorePlaybackSession()
    }

    func resetState() {
        transcript = ""
        errorMessage = nil
        lastEvaluation = nil
    }

    private func requestPermissions() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            errorMessage = "请在 iPhone 设置中允许 Brücke 使用「语音识别」权限。"
            return false
        }

        #if os(iOS)
        let micGranted = await AVAudioApplication.requestRecordPermission()
        guard micGranted else {
            errorMessage = "请在 iPhone 设置中允许 Brücke 使用「麦克风」权限。"
            return false
        }
        #endif

        return true
    }
}
