import SwiftUI

/// Multi-channel lossless ambient soundscape studio sheet.
/// Layers 5 bundled 44.1kHz stereo WAV soundscapes smoothly over music playback.
struct AmbientMixerSheet: View {
    @Environment(AmbientSoundscapeMixer.self) private var mixer
    @Environment(\.dismiss) private var dismiss

    private let champagneGold = Color(red: 0.94, green: 0.80, blue: 0.50)

    var body: some View {
        @Bindable var bindMixer = mixer

        NavigationStack {
            ZStack {
                OceanirTheme.obsidianBase.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Master Studio Header
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text("Ambient Studio")
                                        .font(OceanirTypography.screenTitle)
                                        .foregroundStyle(.white)
                                    Text("44.1kHz WAV")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(champagneGold)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(champagneGold.opacity(0.14), in: Capsule())
                                }
                                Text(mixer.activeLayerCount > 0 ? "\(mixer.activeLayerCount) kanal aktif berlapis di atas musik" : "Aktifkan suasana ruang tanpa mengganggu lagu")
                                    .font(OceanirTypography.caption)
                                    .foregroundStyle(OceanirTheme.textSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $bindMixer.isEnabled)
                                .labelsHidden()
                                .tint(OceanirTheme.accentCyan)
                        }
                        .padding(16)
                        .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(OceanirTheme.hairlineBorder, lineWidth: 1)
                        )

                        // Curated Presets
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Suasana Pilihan")
                                .font(OceanirTypography.sectionTitle)
                                .foregroundStyle(.white)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(AmbientScenePreset.builtIn) { preset in
                                        Button {
                                            Haptics.medium()
                                            mixer.applyScene(preset)
                                        } label: {
                                            HStack(spacing: 8) {
                                                Image(systemName: preset.iconName)
                                                    .font(.system(size: 14, weight: .semibold))
                                                    .foregroundStyle(OceanirTheme.accentCyan)
                                                Text(preset.name)
                                                    .font(.system(size: 13.5, weight: .semibold))
                                                    .foregroundStyle(.white)
                                            }
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 10)
                                            .background(OceanirTheme.cardSurfaceElevated, in: Capsule())
                                            .overlay(
                                                Capsule()
                                                    .strokeBorder(OceanirTheme.accentCyan.opacity(0.28), lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Master Gain Slider
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("Master Ambient Gain", systemImage: "dial.high.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(Int((mixer.masterVolume * 100).rounded()))%")
                                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                                    .foregroundStyle(champagneGold)
                            }
                            Slider(value: $bindMixer.masterVolume, in: 0...1)
                                .tint(champagneGold)
                        }
                        .padding(16)
                        .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                        // 5 Individual Soundscape Channels
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Kanal Soundscape")
                                    .font(OceanirTypography.sectionTitle)
                                    .foregroundStyle(.white)
                                Spacer()
                                if mixer.activeLayerCount > 0 {
                                    Button("Hentikan Semua") {
                                        Haptics.light()
                                        mixer.stopAll()
                                    }
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(OceanirTheme.accentRose)
                                }
                            }

                            ForEach(AmbientLayerID.allCases) { layer in
                                let level = mixer.volume(for: layer)
                                let isActive = mixer.isEnabled && level > 0.01

                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 12) {
                                        Image(systemName: layer.iconName)
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(isActive ? .black : OceanirTheme.accentCyan)
                                            .frame(width: 38, height: 38)
                                            .background(
                                                isActive ? OceanirTheme.accentCyan : OceanirTheme.cardSurfaceElevated,
                                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            )

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(layer.title)
                                                .font(OceanirTypography.cardTitle)
                                                .foregroundStyle(.white)
                                            Text(layer.subtitle)
                                                .font(OceanirTypography.micro)
                                                .foregroundStyle(OceanirTheme.textSecondary)
                                        }

                                        Spacer()

                                        Text("\(Int((level * 100).rounded()))%")
                                            .font(.system(size: 13, weight: .bold).monospacedDigit())
                                            .foregroundStyle(isActive ? OceanirTheme.accentCyan : OceanirTheme.textTertiary)
                                    }

                                    Slider(
                                        value: Binding(
                                            get: { Double(mixer.volume(for: layer)) },
                                            set: { mixer.setVolume(Float($0), for: layer) }
                                        ),
                                        in: 0...1
                                    )
                                    .tint(isActive ? OceanirTheme.accentCyan : .white.opacity(0.4))
                                }
                                .padding(14)
                                .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(
                                            isActive ? OceanirTheme.accentCyan.opacity(0.40) : OceanirTheme.hairlineBorder,
                                            lineWidth: 1
                                        )
                                )
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Ambient Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Selesai") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(OceanirTheme.accentCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
