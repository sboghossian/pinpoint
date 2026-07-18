import Foundation
import Speech
import AVFoundation

/// Voice → text. The note UI only ever talks to this protocol, so the engine
/// underneath can change without touching anything else.
protocol Transcriber: AnyObject {
    var onPartial: ((String) -> Void)? { get set }
    var isAvailable: Bool { get }
    func start()
    func stop() -> String
}

/// On-device speech-to-text via Apple's Speech framework. Local + private when
/// the locale supports on-device recognition.
///
/// TODO(whisper): swap for a whisper.cpp-backed impl behind this same protocol —
/// bundle a ggml base/small model and feed the AVAudioEngine PCM buffers in
/// chunks. Nothing else in the app needs to change.
final class SpeechTranscriber: Transcriber {
    var onPartial: ((String) -> Void)?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var latest = ""

    var isAvailable: Bool { recognizer?.isAvailable ?? false }

    /// Prompt for Speech Recognition access (mic access prompts on first capture).
    static func requestAuthorization(_ done: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async { done(status == .authorized) }
        }
    }

    func start() {
        guard let recognizer, recognizer.isAvailable else { return }
        latest = ""
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
        request = req

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }
        engine.prepare()
        do { try engine.start() } catch { return }

        task = recognizer.recognitionTask(with: req) { [weak self] result, _ in
            guard let self, let result else { return }
            self.latest = result.bestTranscription.formattedString
            DispatchQueue.main.async { self.onPartial?(self.latest) }
        }
    }

    @discardableResult
    func stop() -> String {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        return latest
    }
}
