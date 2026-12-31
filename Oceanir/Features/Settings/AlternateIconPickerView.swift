import SwiftUI
import UIKit

/// Bespoke Luxury Alternate App Icon Picker displaying real bundled 1024px icons.
struct AlternateIconPickerView: View {
    @Environment(AlternateIconManager.self) private var iconManager

    private let champagneGold = Color(red: 0.94, green: 0.80, blue: 0.50)

    var body: some View {
        ZStack {
            OceanirTheme.obsidianBase.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ikon Aplikasi Eksklusif")
                            .font(OceanirTypography.screenTitle)
                            .foregroundStyle(.white)
                        Text("Pilih identitas visual OCEANIR untuk Layar Utama iPhone kamu.")
                            .font(OceanirTypography.caption)
                            .foregroundStyle(OceanirTheme.textSecondary)
                    }
                    .padding(.horizontal, 4)

                    if let status = iconManager.statusMessage {
                        Label(status, systemImage: "checkmark.seal.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(OceanirTheme.accentMint)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(OceanirTheme.accentMint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(spacing: 12) { 
                        ForEach(OceanirAppIcon.allCases) { icon in
                            let isSelected = iconManager.currentIcon == icon
                            Button {
                                Haptics.medium()
                                iconManager.select(icon)
                            } label: {
                                HStack(spacing: 14) {
                                    iconPreviewImage(for: icon)
                                        .frame(width: 64, height: 64)
                                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                .strokeBorder(isSelected ? champagneGold : Color.white.opacity(0.14), lineWidth: isSelected ? 1.8 : 0.8)
                                        )
                                        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(icon.displayName)
                                            .font(OceanirTypography.cardTitle)
                                            .foregroundStyle(.white)
                                        Text(icon.subtitle)
                                            .font(OceanirTypography.micro)
                                            .foregroundStyle(OceanirTheme.textSecondary)
                                            .multilineTextAlignment(.leading)
                                    }

                                    Spacer()

                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundStyle(isSelected ? champagneGold : OceanirTheme.textTertiary)
                                }
                                .padding(14)
                                .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(isSelected ? champagneGold.opacity(0.55) : OceanirTheme.hairlineBorder, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 120)
            }
        }
        .navigationTitle("Ikon Aplikasi")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            iconManager.refreshCurrentIcon()
        }
    }

    @ViewBuilder
    private func iconPreviewImage(for icon: OceanirAppIcon) -> some View {
        if let uiImage = loadBundledPreview(named: icon.previewImageName) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(
                colors: [OceanirTheme.accentCyan, OceanirTheme.accentIndigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(
                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
            )
        }
    }

    private func loadBundledPreview(named name: String) -> UIImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Icons"),
           let img = UIImage(contentsOfFile: url.path) {
            return img
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let img = UIImage(contentsOfFile: url.path) {
            return img
        }
        return UIImage(named: name)
    }
}
