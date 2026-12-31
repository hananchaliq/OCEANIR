import AVFoundation
import Foundation
import Observation

/// Multi-channel lossless ambient soundscape mixer that layers real bundled 44.1kHz stereo WAVs
/// (Ocean Waves, Midnight Rain, Warm Vinyl Crackle, Abyssal Brown Noise, Bioluminescent Drone)
/// seamlessly over music playback.
enum AmbientLayerID: String, CaseIterable, Identifiable, Codable, Sendable {
    case oceanWaves = "ocean_deep_waves"
    case midnightRain = "midnight_rain"
    case vinylCrackle = "vinyl_warm_crackle"
    case brownNoise = "abyssal_brown_noise"
    case bioluminescentDrone = "bioluminescent_drone"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oceanWaves: return "Deep Ocean Waves"
        case .midnightRain: return "Midnight Glass Rain"
        case .vinylCrackle: return "Warm Vinyl Crackle"
        case .brownNoise: return "Abyssal Brown Noise"
        case .bioluminescentDrone: return "Bioluminescent Drone"
        }
    }

    var subtitle: String {
        switch self {
        case .oceanWaves: return "Ombak samudra dalam 44.1kHz"
        case .midnightRain: return "Hujan malam & rintik kaca"
        case .vinylCrackle: return "Tekstur analog piringan hitam"
        case .brownNoise: return "Fokus mendalam frekuensi rendah"
        case .bioluminescentDrone: return "Harmoni Dmaj9 ambient tenang"
        }
    }

    var iconName: String {
        switch self {
        case .oceanWaves: return "water.waves"
        case .midnightRain: return "cloud.rain.fill"
        case .vinylCrackle: return "opticaldisc.fill"
        case .brownNoise: return "waveform.path"
        case .bioluminescentDrone: return "sparkles"
        }
    }
}

struct AmbientScenePreset: Identifiable, Sendable {
    let id: String
    let name: String
    let iconName: String
    let volumes: [AmbientLayerID: Float]

    static let builtIn: [AmbientScenePreset] = [
        AmbientScenePreset(
            id: "lofi_vinyl",
            name: "Rainy Vinyl Cafe",
            iconName: "cloud.rain.fill",
            volumes: [.midnightRain: 0.48, .vinylCrackle: 0.42]
        ),
        AmbientScenePreset(
            id: "deep_focus",
            name: "Abyssal Deep Focus",
            iconName: "water.waves",
            volumes: [.oceanWaves: 0.55, .brownNoise: 0.35]
        ),
        AmbientScenePreset(
            id: "midnight_drift",
            name: "Bioluminescent Drift",
            iconName: "sparkles",
            volumes: [.oceanWaves: 0.38, .bioluminescentDrone: 0.45]
        ),
        AmbientScenePreset(
            id: "analog_warmth",
            name: "Pure Analog Vinyl",
            iconName: "opticaldisc.fill",
            volumes: [.vinylCrackle: 0.52]
        )
    ]
}

@Observable
@MainActor
final class AmbientSoundscapeMixer {
    private let volumesKey = "oceanir_ambient_volumes_v1"
    private let masterKey = "oceanir_ambient_master_v1"

    var isEnabled: Bool = false {
        didSet { syncPlayers() }
    }

    var masterVolume: Float = 0.72 {
        didSet {
            let clamped = min(max(masterVolume, 0), 1)
            if clamped != masterVolume { masterVolume = clamped }
            UserDefaults.standard.set(clamped, forKey: masterKey)
            syncPlayers()
        }
    }

    private(set) var layerVolumes: [AmbientLayerID: Float] = [
        .oceanWaves: 0,
        .midnightRain: 0,
        .vinylCrackle: 0,
        .brownNoise: 0,
        .bioluminescentDrone: 0
    ]

    @ObservationIgnored private var players: [AmbientLayerID: AVAudioPlayer] = [:]

    var activeLayerCount: Int {
        guard isEnabled else { return 0 }
        return layerVolumes.values.filter { $0 > 0.01 }.count
    }

    init() {
        if UserDefaults.standard.object(forKey: masterKey) != nil {
            masterVolume = min(max(UserDefaults.standard.float(forKey: masterKey), 0), 1)
        }
        if let data = UserDefaults.standard.data(forKey: volumesKey),
           let decoded = try? JSONDecoder().decode([String: Float].self, from: data) {
            for layer in AmbientLayerID.allCases {
                if let v = decoded[layer.rawValue] {
                    layerVolumes[layer] = min(max(v, 0), 1)
                }
            }
        }
    }

    func volume(for layer: AmbientLayerID) -> Float {
        layerVolumes[layer] ?? 0
    }

    func setVolume(_ value: Float, for layer: AmbientLayerID) {
        let clamped = min(max(value, 0), 1)
        layerVolumes[layer] = clamped
        if clamped > 0.01 && !isEnabled {
            isEnabled = true
        }
        persistVolumes()
        syncPlayers()
    }

    func applyScene(_ preset: AmbientScenePreset) {
        for layer in AmbientLayerID.allCases {
            layerVolumes[layer] = preset.volumes[layer] ?? 0
        }
        isEnabled = true
        persistVolumes()
        syncPlayers()
    }

    func stopAll() {
        isEnabled = false
        for player in players.values {
            player.stop()
        }
    }

    static func bundledURL(for layer: AmbientLayerID) -> URL? {
        Bundle.main.url(forResource: layer.rawValue, withExtension: "wav", subdirectory: "Audio")
            ?? Bundle.main.url(forResource: layer.rawValue, withExtension: "wav")
    }

    private func syncPlayers() {
        for layer in AmbientLayerID.allCases {
            let vol = isEnabled ? ((layerVolumes[layer] ?? 0) * masterVolume) : 0
            if vol > 0.01 {
                let player = players[layer] ?? makePlayer(for: layer)
                if let player {
                    players[layer] = player
                    player.volume = vol
                    if !player.isPlaying {
                        player.play()
                    }
                }
            } else {
                players[layer]?.stop()
            }
        }
    }

    private func makePlayer(for layer: AmbientLayerID) -> AVAudioPlayer? {
        guard let url = Self.bundledURL(for: layer),
              let audioPlayer = try? AVAudioPlayer(contentsOf: url) else {
            return nil
        }
        audioPlayer.numberOfLoops = -1
        audioPlayer.prepareToPlay()
        return audioPlayer
    }

    private func persistVolumes() {
        let raw = Dictionary(uniqueKeysWithValues: layerVolumes.map { ($0.key.rawValue, $0.value) })
        if let data = try? JSONEncoder().encode(raw) {
            UserDefaults.standard.set(data, forKey: volumesKey)
        }
    }
}
