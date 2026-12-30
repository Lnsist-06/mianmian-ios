import Foundation
import AVFoundation

/// 手机没连电脑（走直连 API）时，用系统的中文嗓音替她念。
/// 音色肯定不如电脑那只的克隆嗓音，但至少是出声的。
final class SpeechReader: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = SpeechReader()

    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let u = AVSpeechUtterance(string: clean)
        u.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        u.rate = 0.48
        u.pitchMultiplier = 1.18
        u.volume = 1.0
        synth.speak(u)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }

    func audioSessionInterrupted() {
        stop()
    }
}
