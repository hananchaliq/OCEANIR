import AVFoundation
import Foundation
import Observation

/// True Gapless Dual-AVPlayer + Smart Equal-Power Crossfade (0–12 seconds).
@Observable
@MainActor
final class CrossfadeGaplessController {
    private let enabledKey = "oceanir_crossfade_enabled"
    private let durationKey = "oceanir_crossfade_seconds"
    private let gaplessKey = "oceanir_gapless_enabled"

    var isCrossfadeEnabled: Bool = true {
        didSet { UserDefaults.standard.set(isCrossfadeEnabled, forKey: enabledKey) }
    }

    /// Crossfade overlap window in seconds (0.0 to 12.0).
    var crossfadeDuration: Double = 4.0 {
        didSet {
            let clamped = min(max(crossfadeDuration, 0), 12)
            if clamped != crossfadeDuration { crossfadeDuration = clamped }
            UserDefaults.standard.set(clamped, forKey: durationKey)
        }
    }

    var isGaplessEnabled: Bool = true {
        didSet { UserDefaults.standard.set(isGaplessEnabled, forKey: gaplessKey) }
    }

    private(set) var isTransitioning = false
    private var preloadedTrackID: String?
    private var preloadedItem: AVPlayerItem?
    private var fadeTask: Task<Void, Never>?

    init() {
        if UserDefaults.standard.object(forKey: enabledKey) != nil {
            isCrossfadeEnabled = UserDefaults.standard.bool(forKey: enabledKey)
        }
        if UserDefaults.standard.object(forKey: durationKey) != nil {
            crossfadeDuration = min(max(UserDefaults.standard.double(forKey: durationKey), 0), 12)
        }
        if UserDefaults.standard.object(forKey: gaplessKey) != nil {
            isGaplessEnabled = UserDefaults.standard.bool(forKey: gaplessKey)
        }
    }

    /// Equal-power crossfade gains `(outgoingGain, incomingGain)` for normalized progress `t in 0...1`.
    nonisolated static func equalPowerGains(progress t: Double) -> (outgoing: Float, incoming: Float) {
        let clamped = min(max(t, 0.0), 1.0)
        let angle = clamped * (.pi * 0.5)
        return (outgoing: Float(cos(angle)), incoming: Float(sin(angle)))
    }

    func preloadNext(trackID: String, url: URL) {
        guard isGaplessEnabled || isCrossfadeEnabled else { return }
        if preloadedTrackID == trackID && preloadedItem != nil { return }
        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 12
        self.preloadedTrackID = trackID
        self.preloadedItem = item
    }

    func consumePreloadedItem(for trackID: String) -> AVPlayerItem? {
        guard preloadedTrackID == trackID else { return nil }
        defer {
            preloadedTrackID = nil
            preloadedItem = nil
        }
        return preloadedItem
    }

    func shouldTriggerCrossfade(currentTime: Double, duration: Double) -> Bool {
        guard isCrossfadeEnabled, crossfadeDuration >= 0.5, !isTransitioning else { return false }
        guard duration > (crossfadeDuration + 4.0) else { return false }
        let remaining = duration - currentTime
        return remaining > 0.1 && remaining <= crossfadeDuration
    }

    func runVolumeFade(outgoing: AVPlayer, incoming: AVPlayer?, completion: @escaping @MainActor () -> Void) {
        fadeTask?.cancel()
        isTransitioning = true
        let totalSeconds = max(0.5, crossfadeDuration)
        let steps = 24
        let stepNanos = UInt64((totalSeconds / Double(steps)) * 1_000_000_000)

        fadeTask = Task { @MainActor [weak self] in
            for step in 0...steps {
                if Task.isCancelled { break }
                let progress = Double(step) / Double(steps)
                let gains = Self.equalPowerGains(progress: progress)
                outgoing.volume = gains.outgoing
                incoming?.volume = gains.incoming
                if step < steps {
                    try? await Task.sleep(nanoseconds: stepNanos)
                }
            }
            outgoing.volume = 1.0
            incoming?.volume = 1.0
            self?.isTransitioning = false
            if !Task.isCancelled {
                completion()
            }
        }
    }

    func cancelTransition() {
        fadeTask?.cancel()
        fadeTask = nil
        isTransitioning = false
    }
}
