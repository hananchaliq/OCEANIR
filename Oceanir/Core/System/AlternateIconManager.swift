import Foundation
import Observation
import UIKit

/// Bespoke luxury alternate App Icons bundled inside OCEANIR.
enum OceanirAppIcon: String, CaseIterable, Identifiable, Sendable {
    case deepOcean = "default"
    case obsidianGold = "OceanirIconGold"
    case silverPearl = "OceanirIconPearl"
    case emeraldAbyss = "OceanirIconAbyss"
    case velvetCrimson = "OceanirIconCrimson"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .deepOcean: return "Deep Ocean"
        case .obsidianGold: return "Champagne Gold"
        case .silverPearl: return "Silver Pearl"
        case .emeraldAbyss: return "Emerald Abyss"
        case .velvetCrimson: return "Velvet Crimson"
        }
    }

    var subtitle: String {
        switch self {
        case .deepOcean: return "Bioluminescent Cyan Signature"
        case .obsidianGold: return "Obsidian & 24K Champagne Ring"
        case .silverPearl: return "Frosted Platinum Glass"
        case .emeraldAbyss: return "Abyssal Teal & Cyan Wave"
        case .velvetCrimson: return "Noir Rose Studio Edition"
        }
    }

    var alternateIconName: String? {
        self == .deepOcean ? nil : rawValue
    }

    var previewImageName: String {
        switch self {
        case .deepOcean: return "AppIcon-1024"
        default: return "\(rawValue)@2x"
        }
    }
}

@Observable
@MainActor
final class AlternateIconManager {
    private(set) var currentIcon: OceanirAppIcon = .deepOcean
    private(set) var statusMessage: String?

    init() {
        refreshCurrentIcon()
    }

    func refreshCurrentIcon() {
        if let name = UIApplication.shared.alternateIconName,
           let matched = OceanirAppIcon(rawValue: name) {
            currentIcon = matched
        } else {
            currentIcon = .deepOcean
        }
    }

    func select(_ icon: OceanirAppIcon) {
        guard UIApplication.shared.supportsAlternateIcons else {
            statusMessage = "Perangkat tidak mendukung ikon alternatif."
            return
        }
        UIApplication.shared.setAlternateIconName(icon.alternateIconName) { [weak self] error in
            Task { @MainActor in
                if let error {
                    self?.statusMessage = "Gagal mengubah ikon: \(error.localizedDescription)"
                } else {
                    self?.currentIcon = icon
                    self?.statusMessage = "Ikon \(icon.displayName) diterapkan."
                }
            }
        }
    }
}
