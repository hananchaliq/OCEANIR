import Foundation
import Observation

/// Smart Sleep Timer Pro with 30-second smooth volume fade-out, End-of-Track mode, and Shake-to-Extend.
@Observable
@MainActor
final class SleepTimerController {
    enum Mode: Equatable, Sendable {
        case off
        case countdown(remainingSeconds: Int)
        case endOfTrack
    }

    private(set) var mode: Mode = .off
    var fadeOutEnabled: Bool = true
    var shakeToExtendEnabled: Bool = true
    private var timerTask: Task<Void, Never>?

    var isActive: Bool { mode != .off }

    var formattedRemaining: String {
        switch mode {
        case .off:
            return "Mati"
        case .endOfTrack:
            return "Akhir Lagu"
        case .countdown(let sec):
            let mins = sec / 60
            let rem = sec % 60
            return String(format: "%02d:%02d", mins, rem)
        }
    }

    /// Returns a volume multiplier in `0.05...1.0` during the final 30 seconds.
    func currentVolumeMultiplier() -> Float {
        guard fadeOutEnabled, case .countdown(let remaining) = mode, remaining <= 30 else {
            return 1.0
        }
        let ratio = Float(max(remaining, 0)) / 30.0
        return max(0.05, ratio * ratio)
    }

    func start(minutes: Int, onTickVolume: @escaping @MainActor (Float) -> Void, onExpire: @escaping @MainActor () -> Void) {
        cancel()
        let totalSeconds = max(60, minutes * 60)
        mode = .countdown(remainingSeconds: totalSeconds)

        timerTask = Task { @MainActor [weak self] in
            while let self, case .countdown(let sec) = self.mode {
                if sec <= 0 {
                    self.mode = .off
                    onTickVolume(1.0)
                    onExpire()
                    return
                }
                onTickVolume(self.currentVolumeMultiplier())
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                if case .countdown(let current) = self.mode {
                    self.mode = .countdown(remainingSeconds: max(0, current - 1))
                }
            }
        }
    }

    func setEndOfTrack() {
        cancel()
        mode = .endOfTrack
    }

    func extendByMinutes(_ minutes: Int = 10) {
        guard case .countdown(let sec) = mode else { return }
        mode = .countdown(remainingSeconds: sec + max(1, minutes) * 60)
    }

    func handleTrackDidFinish(onExpire: @escaping @MainActor () -> Void) {
        if case .endOfTrack = mode {
            mode = .off
            onExpire()
        }
    }

    func cancel() {
        timerTask?.cancel()
        timerTask = nil
        mode = .off
    }
}
