import AVFoundation

@Observable
final class AudioPlayerService: NSObject, AVAudioPlayerDelegate {
    var isPlaying = false
    var currentPlayingId: UUID?
    var progress: Double = 0
    var duration: Double = 0

    private var audioPlayer: AVAudioPlayer?
    private var progressTimer: Timer?

    func play(url: URL, id: UUID) throws {
        stop()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setActive(true)

        audioPlayer = try AVAudioPlayer(contentsOf: url)
        audioPlayer?.delegate = self
        audioPlayer?.play()

        isPlaying = true
        currentPlayingId = id
        duration = audioPlayer?.duration ?? 0

        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateProgress()
        }
    }

    func stop() {
        audioPlayer?.stop()
        progressTimer?.invalidate()
        progressTimer = nil
        isPlaying = false
        currentPlayingId = nil
        progress = 0
    }

    func togglePlayback(url: URL, id: UUID) throws {
        if currentPlayingId == id && isPlaying {
            stop()
        } else {
            try play(url: url, id: id)
        }
    }

    private func updateProgress() {
        guard let player = audioPlayer else { return }
        progress = player.currentTime / max(player.duration, 1)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.stop()
        }
    }

    static func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
