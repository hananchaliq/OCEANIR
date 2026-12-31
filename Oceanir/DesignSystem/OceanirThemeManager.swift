import Observation
import SwiftUI

/// Live reactive theme engine for OCEANIR (Ocean Obsidian, Pure AMOLED, Midnight Glass, Dynamic Artwork).
@Observable
@MainActor
final class OceanirThemeManager {
    private let modeKey = "oceanir_theme_mode_v1"
    private let reducedMotionKey = "oceanir_reduced_motion_v1"
    private let wifiOnlyDownloadKey = "oceanir_wifi_only_download_v1"
    private let adaptiveCellularQualityKey = "oceanir_adaptive_cellular_quality_v1"

    var mode: OceanirThemeMode = .oceanObsidian {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: modeKey) }
    }

    var preferReducedMotion: Bool = false {
        didSet { UserDefaults.standard.set(preferReducedMotion, forKey: reducedMotionKey) }
    }

    var wifiOnlyAutoDownload: Bool = true {
        didSet { UserDefaults.standard.set(wifiOnlyDownloadKey, forKey: wifiOnlyDownloadKey) }
    }

    var adaptiveCellularQuality: Bool = true {
        didSet { UserDefaults.standard.set(adaptiveCellularQuality, forKey: adaptiveCellularQualityKey) }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: modeKey),
           let saved = OceanirThemeMode(rawValue: raw) {
            mode = saved
        }
        if UserDefaults.standard.object(forKey: reducedMotionKey) != nil {
            preferReducedMotion = UserDefaults.standard.bool(forKey: reducedMotionKey)
        }
        if UserDefaults.standard.object(forKey: wifiOnlyDownloadKey) != nil {
            wifiOnlyAutoDownload = UserDefaults.standard.bool(forKey: wifiOnlyDownloadKey)
        }
        if UserDefaults.standard.object(forKey: adaptiveCellularQualityKey) != nil {
            adaptiveCellularQuality = UserDefaults.standard.bool(forKey: adaptiveCellularQualityKey)
        }
    }

    var baseBackground: Color {
        OceanirTheme.baseBackground(for: mode)
    }

    var cardSurface: Color {
        switch mode {
        case .amoledBlack: return Color(red: 0.055, green: 0.060, blue: 0.075)
        case .midnightGlass: return Color(red: 0.055, green: 0.105, blue: 0.185)
        case .oceanObsidian, .dynamicArtwork: return OceanirTheme.cardSurface
        }
    }

    func ambientTint(artworkAccent: Color?) -> Color {
        switch mode {
        case .amoledBlack: return .clear
        case .midnightGlass: return OceanirTheme.accentIndigo.opacity(0.24)
        case .oceanObsidian: return OceanirTheme.accentCyan.opacity(0.18)
        case .dynamicArtwork: return (artworkAccent ?? OceanirTheme.accentCyan).opacity(0.26)
        }
    }
}
