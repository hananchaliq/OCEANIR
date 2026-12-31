import Foundation
import Observation

/// 10-Band Parametric Equalizer + Real-Time FX Pro Profile (Slowed+Reverb, Nightcore, 8D, Vocal Cut).
struct OceanirEQPreset: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var bands: [Double] // 10 bands: 32, 64, 125, 250, 500, 1k, 2k, 4k, 8k, 16k Hz (-12dB ... +12dB)
    var preampDB: Double
    var playbackRate: Float
    var pitchSemitones: Double
    var reverbMix: Double // 0.0 ... 1.0
    var spatial8DEnabled: Bool
    var vocalReductionEnabled: Bool

    static let frequencies: [String] = ["32", "64", "125", "250", "500", "1K", "2K", "4K", "8K", "16K"]

    static let builtInPresets: [OceanirEQPreset] = [
        OceanirEQPreset(
            id: "flat", name: "Flat Studio",
            bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            preampDB: 0, playbackRate: 1.0, pitchSemitones: 0, reverbMix: 0, spatial8DEnabled: false, vocalReductionEnabled: false
        ),
        OceanirEQPreset(
            id: "ocean_bass", name: "Deep Ocean Bass",
            bands: [6.5, 5.5, 4.0, 1.5, 0, -0.5, 1.0, 2.5, 3.0, 2.0],
            preampDB: -1.5, playbackRate: 1.0, pitchSemitones: 0, reverbMix: 0.12, spatial8DEnabled: false, vocalReductionEnabled: false
        ),
        OceanirEQPreset(
            id: "slowed_reverb", name: "Slowed + Reverb",
            bands: [4.0, 3.5, 2.0, 0.5, -1.0, -1.0, 0.5, 2.0, 3.5, 3.0],
            preampDB: -1.0, playbackRate: 0.85, pitchSemitones: -2.0, reverbMix: 0.55, spatial8DEnabled: false, vocalReductionEnabled: false
        ),
        OceanirEQPreset(
            id: "nightcore", name: "Nightcore Boost",
            bands: [2.0, 1.5, 0.5, 0, 0.5, 1.5, 2.5, 3.5, 4.0, 3.0],
            preampDB: -1.0, playbackRate: 1.22, pitchSemitones: 3.0, reverbMix: 0.08, spatial8DEnabled: false, vocalReductionEnabled: false
        ),
        OceanirEQPreset(
            id: "spatial_8d", name: "8D Concert Hall",
            bands: [3.0, 2.5, 1.0, 0, 0.5, 1.5, 2.0, 3.0, 3.5, 2.5],
            preampDB: -1.5, playbackRate: 1.0, pitchSemitones: 0, reverbMix: 0.40, spatial8DEnabled: true, vocalReductionEnabled: false
        ),
        OceanirEQPreset(
            id: "karaoke", name: "Karaoke Vocal Cut",
            bands: [2.0, 1.5, 0, -2.5, -4.0, -4.5, -3.0, 0.5, 2.0, 1.5],
            preampDB: 0, playbackRate: 1.0, pitchSemitones: 0, reverbMix: 0.15, spatial8DEnabled: false, vocalReductionEnabled: true
        ),
        OceanirEQPreset(
            id: "vocal_clarity", name: "Vocal & Acoustic",
            bands: [-1.0, 0, 0.5, 1.5, 3.0, 3.5, 2.5, 1.5, 1.0, 0.5],
            preampDB: -0.5, playbackRate: 1.0, pitchSemitones: 0, reverbMix: 0.05, spatial8DEnabled: false, vocalReductionEnabled: false
        )
    ]
}

@Observable
@MainActor
final class AudioFXProEngine {
    private let stateKey = "oceanir_fx_pro_state_v1"
    private let customPresetsKey = "oceanir_fx_custom_presets_v1"

    var isEnabled: Bool = true { didSet { persist() } }
    var activePresetID: String = "flat" { didSet { persist() } }
    var bands: [Double] = Array(repeating: 0, count: 10) { didSet { persist() } }
    var preampDB: Double = 0 { didSet { persist() } }
    var playbackRate: Float = 1.0 { didSet { persist() } }
    var pitchSemitones: Double = 0 { didSet { persist() } }
    var reverbMix: Double = 0 { didSet { persist() } }
    var spatial8DEnabled: Bool = false { didSet { persist() } }
    var vocalReductionEnabled: Bool = false { didSet { persist() } }
    var skipSilenceEnabled: Bool = false { didSet { persist() } }
    var loudnessNormalizationEnabled: Bool = true { didSet { persist() } }
    private(set) var customPresets: [OceanirEQPreset] = []

    var allPresets: [OceanirEQPreset] {
        OceanirEQPreset.builtInPresets + customPresets
    }

    init() {
        load()
    }

    func applyPreset(_ preset: OceanirEQPreset) {
        activePresetID = preset.id
        bands = preset.bands.count == 10 ? preset.bands : Array(repeating: 0, count: 10)
        preampDB = preset.preampDB
        playbackRate = preset.playbackRate
        pitchSemitones = preset.pitchSemitones
        reverbMix = preset.reverbMix
        spatial8DEnabled = preset.spatial8DEnabled
        vocalReductionEnabled = preset.vocalReductionEnabled
        persist()
    }

    func setBand(_ index: Int, value: Double) {
        guard bands.indices.contains(index) else { return }
        bands[index] = min(max(value, -12.0), 12.0)
        activePresetID = "custom"
        persist()
    }

    func saveCustomPreset(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let preset = OceanirEQPreset(
            id: "custom-\(UUID().uuidString)",
            name: trimmed,
            bands: bands,
            preampDB: preampDB,
            playbackRate: playbackRate,
            pitchSemitones: pitchSemitones,
            reverbMix: reverbMix,
            spatial8DEnabled: spatial8DEnabled,
            vocalReductionEnabled: vocalReductionEnabled
        )
        customPresets.append(preset)
        activePresetID = preset.id
        persist()
    }

    func deleteCustomPreset(id: String) {
        customPresets.removeAll { $0.id == id }
        persist()
    }

    func resetFlat() {
        applyPreset(OceanirEQPreset.builtInPresets[0])
    }

    /// Down-projects the 10-band EQ into a 5-band summary for legacy DSP taps.
    func fiveBandProjection() -> [Float] {
        guard bands.count == 10 else { return [0, 0, 0, 0, 0] }
        return [
            Float((bands[0] + bands[1]) * 0.5),
            Float((bands[2] + bands[3]) * 0.5),
            Float((bands[4] + bands[5]) * 0.5),
            Float((bands[6] + bands[7]) * 0.5),
            Float((bands[8] + bands[9]) * 0.5)
        ]
    }

    func exportJSON() -> String? {
        let snapshot = currentSnapshot()
        guard let data = try? JSONEncoder().encode(snapshot) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    func importJSON(_ json: String) -> Bool {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(OceanirEQPreset.self, from: data) else {
            return false
        }
        applyPreset(decoded)
        return true
    }

    func currentSnapshot() -> OceanirEQPreset {
        OceanirEQPreset(
            id: activePresetID,
            name: allPresets.first(where: { $0.id == activePresetID })?.name ?? "Custom",
            bands: bands,
            preampDB: preampDB,
            playbackRate: playbackRate,
            pitchSemitones: pitchSemitones,
            reverbMix: reverbMix,
            spatial8DEnabled: spatial8DEnabled,
            vocalReductionEnabled: vocalReductionEnabled
        )
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(currentSnapshot()) {
            UserDefaults.standard.set(data, forKey: stateKey)
        }
        if let data = try? JSONEncoder().encode(customPresets) {
            UserDefaults.standard.set(data, forKey: customPresetsKey)
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: customPresetsKey),
           let decoded = try? JSONDecoder().decode([OceanirEQPreset].self, from: data) {
            customPresets = decoded
        }
        if let data = UserDefaults.standard.data(forKey: stateKey),
           let decoded = try? JSONDecoder().decode(OceanirEQPreset.self, from: data) {
            activePresetID = decoded.id
            bands = decoded.bands.count == 10 ? decoded.bands : Array(repeating: 0, count: 10)
            preampDB = decoded.preampDB
            playbackRate = decoded.playbackRate
            pitchSemitones = decoded.pitchSemitones
            reverbMix = decoded.reverbMix
            spatial8DEnabled = decoded.spatial8DEnabled
            vocalReductionEnabled = decoded.vocalReductionEnabled
        }
    }
}
