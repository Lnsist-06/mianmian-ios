import Foundation
import AVFoundation

final class AudioDelegate: NSObject, AVAudioPlayerDelegate {
    static let shared = AudioDelegate()
    var onFinish: (() -> Void)?

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish?()
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        onFinish?()
    }
}

/// 放她那句话的声音：/api/tts 合成 → 从 /api/voice/... 拿 wav → 播
final class VoicePlayer: ObservableObject {
    static let shared = VoicePlayer()

    @Published private(set) var speaking = false
    @Published private(set) var lastError: String?

    private var player: AVAudioPlayer?

    private init() {
        AudioDelegate.shared.onFinish = { [weak self] in
            DispatchQueue.main.async { self?.speaking = false }
        }
    }

    func stop() {
        DispatchQueue.main.async {
            self.player?.stop()
            self.player = nil
            self.speaking = false
        }
    }

    func speak(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        Task {
            do {
                guard let url = try await PetAPI.ttsURL(clean) else {
                    await MainActor.run { self.lastError = "合成没返回文件" }
                    return
                }
                try await self.play(remoteURL: url)
            } catch {
                await MainActor.run { self.lastError = error.localizedDescription }
            }
        }
    }

    func play(remoteURL: URL) async throws {
        let (data, _) = try await URLSession.shared.data(from: remoteURL)
        guard data.count > 1024 else { throw PetAPIError.empty }

        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try AVAudioSession.sharedInstance().setActive(true)

        let p = try AVAudioPlayer(data: data)
        p.delegate = AudioDelegate.shared
        p.prepareToPlay()

        await MainActor.run {
            self.player?.stop()
            self.player = p
            self.speaking = p.play()
            self.lastError = nil
        }
    }
}
