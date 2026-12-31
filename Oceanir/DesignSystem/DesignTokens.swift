import SwiftUI
import UIKit

enum OceanirTheme {
    // MARK: - Deep Ocean Obsidian & Bioluminescent Brand Palette
    static let obsidianBase = Color(red: 0.027, green: 0.043, blue: 0.071)       // #070B12
    static let amoledBase = Color.black
    static let cardSurface = Color(red: 0.067, green: 0.094, blue: 0.141)       // #111824
    static let cardSurfaceElevated = Color(red: 0.102, green: 0.141, blue: 0.204)
    static let deepSurface = Color(red: 0.043, green: 0.067, blue: 0.106)
    static let hairlineBorder = Color.white.opacity(0.09)

    // Oceanir Bioluminescent Accents
    static let accentCyan = Color(red: 0.220, green: 0.851, blue: 0.961)        // #38D9F5
    static let accentIndigo = Color(red: 0.431, green: 0.482, blue: 0.949)      // #6E7BF2
    static let accentRose = Color(red: 0.980, green: 0.220, blue: 0.420)        // #FA386B
    static let accentMint = Color(red: 0.180, green: 0.902, blue: 0.659)        // #2EE6A8
    static let streakFlame = Color(red: 1.00, green: 0.48, blue: 0.20)

    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.70)
    static let textTertiary = Color.white.opacity(0.46)

    static func baseBackground(for mode: OceanirThemeMode) -> Color {
        switch mode {
        case .amoledBlack: return amoledBase
        case .midnightGlass: return Color(red: 0.024, green: 0.055, blue: 0.110)
        case .oceanObsidian, .dynamicArtwork: return obsidianBase
        }
    }

    // MARK: - Strict 4pt/8pt Spacing Scale
    static let spacingXS: CGFloat = 4
    static let spacingSM: CGFloat = 8
    static let spacingMD: CGFloat = 16
    static let spacingLG: CGFloat = 24
    static let spacingXL: CGFloat = 32

    // MARK: - Bottom Safe Clearance (Unified 4-Tab Liquid Glass Dock + MiniPlayer)
    static let bottomContentInsetWithMiniPlayer: CGFloat = 166
    static let bottomContentInsetTabOnly: CGFloat = 96

    // MARK: - Interruptible 120Hz ProMotion Spring Physics
    static let navLensSpring = Animation.interactiveSpring(response: 0.26, dampingFraction: 0.80, blendDuration: 0.08)
    static let glassSpring = Animation.spring(response: 0.32, dampingFraction: 0.82)
    static let artworkSpring = Animation.spring(response: 0.42, dampingFraction: 0.78)
    static let lyricSpring = Animation.spring(response: 0.36, dampingFraction: 0.84)
}

/// Compatibility alias so all shared components resolve to OceanirTheme seamlessly.
typealias AuralysTheme = OceanirTheme

enum OceanirTypography {
    static let screenTitle = Font.system(size: 28, weight: .bold, design: .default)
    static let screenTitleTracking: CGFloat = -0.5

    static let sectionTitle = Font.system(size: 20, weight: .bold, design: .default)
    static let sectionTitleTracking: CGFloat = -0.35

    static let cardTitle = Font.system(size: 15.5, weight: .semibold, design: .default)
    static let cardTitleTracking: CGFloat = -0.15

    static let body = Font.system(size: 15, weight: .regular, design: .default)
    static let subhead = Font.system(size: 13.5, weight: .medium, design: .default)
    static let caption = Font.system(size: 13, weight: .regular, design: .default)
    static let micro = Font.system(size: 11.5, weight: .medium, design: .default)
}

typealias AuroraTypography = OceanirTypography

enum Haptics {
    @MainActor
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @MainActor
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    @MainActor
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
