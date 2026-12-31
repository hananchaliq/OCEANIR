import SwiftUI

/// 10-Band Parametric Equalizer + Real-Time FX Pro Control Surface.
struct AudioFXProView: View {
    @Environment(AudioFXProEngine.self) private var fx
    @Environment(CrossfadeGaplessController.self) private var crossfade
    @Environment(AudioPlayerEngine.self) private var player

    @State private var showingSaveSheet = false
    @State private var customPresetName = ""

    var body: some View {
        @Bindable var bindFX = fx
        @Bindable var bindCrossfade = crossfade

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Toggle
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Audio FX Pro")
                            .font(OceanirTypography.screenTitle)
                            .foregroundStyle(.white)
                        Text("10-Band Parametric EQ · Crossfade · Real-Time DSP")
                            .font(OceanirTypography.caption)
                            .foregroundStyle(OceanirTheme.textSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: $bindFX.isEnabled)
                        .labelsHidden()
                        .tint(OceanirTheme.accentCyan)
                }

                // Preset Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(fx.allPresets) { preset in
                            let active = fx.activePresetID == preset.id
                            Button {
                                Haptics.selection()
                                fx.applyPreset(preset)
                                player.playbackRate = preset.playbackRate
                            } label: {
                                Text(preset.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(active ? .black : .white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(
                                        active ? OceanirTheme.accentCyan : OceanirTheme.cardSurface,
                                        in: Capsule()
                                    )
                            }
                        }
                    }
                }

                // 10-Band Parametric EQ Matrix
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("10-Band Parametric EQ")
                            .font(OceanirTypography.sectionTitle)
                            .foregroundStyle(.white)
                        Spacer()
                        Button("Reset") {
                            Haptics.light()
                            fx.resetFlat()
                            player.playbackRate = 1.0
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(OceanirTheme.accentCyan)
                    }

                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(0..<10, id: \.self) { idx in
                            VStack(spacing: 6) {
                                Text(String(format: "%+.0f", fx.bands[idx]))
                                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(OceanirTheme.accentCyan)
                                VerticalEQSlider(value: Binding(
                                    get: { fx.bands[idx] },
                                    set: { fx.setBand(idx, value: $0) }
                                ))
                                .frame(height: 135)
                                Text(OceanirEQPreset.frequencies[idx])
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(OceanirTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(14)
                    .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                // Speed, Pitch & Reverb FX
                VStack(alignment: .leading, spacing: 14) {
                    Text("Creative FX & Tempo")
                        .font(OceanirTypography.sectionTitle)
                        .foregroundStyle(.white)

                    VStack(spacing: 14) {
                        fxSliderRow(
                            title: "Kecepatan Putar",
                            valueText: String(format: "%.2fx", fx.playbackRate),
                            value: Binding(
                                get: { Double(fx.playbackRate) },
                                set: {
                                    fx.playbackRate = Float($0)
                                    player.playbackRate = Float($0)
                                }
                            ),
                            range: 0.65...1.50
                        )
                        fxSliderRow(
                            title: "Pitch Shift",
                            valueText: String(format: "%+.1f st", fx.pitchSemitones),
                            value: $bindFX.pitchSemitones,
                            range: -6.0...6.0
                        )
                        fxSliderRow(
                            title: "Reverb Hall Mix",
                            valueText: String(format: "%.0f%%", fx.reverbMix * 100),
                            value: $bindFX.reverbMix,
                            range: 0.0...1.0
                        )

                        Toggle("8D Spatial Panning", isOn: $bindFX.spatial8DEnabled)
                            .tint(OceanirTheme.accentCyan)
                        Toggle("Karaoke Vocal Reduction", isOn: $bindFX.vocalReductionEnabled)
                            .tint(OceanirTheme.accentMint)
                        Toggle("Loudness Normalization", isOn: $bindFX.loudnessNormalizationEnabled)
                            .tint(OceanirTheme.accentCyan)
                        Toggle("Skip Silence", isOn: $bindFX.skipSilenceEnabled)
                            .tint(OceanirTheme.accentCyan)
                    }
                    .padding(16)
                    .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                // True Gapless & Crossfade
                VStack(alignment: .leading, spacing: 14) {
                    Text("Gapless & Smart Crossfade")
                        .font(OceanirTypography.sectionTitle)
                        .foregroundStyle(.white)

                    VStack(spacing: 14) {
                        Toggle("True Gapless Playback", isOn: $bindCrossfade.isGaplessEnabled)
                            .tint(OceanirTheme.accentMint)
                        Toggle("Smart Equal-Power Crossfade", isOn: $bindCrossfade.isCrossfadeEnabled)
                            .tint(OceanirTheme.accentCyan)
                        if crossfade.isCrossfadeEnabled {
                            fxSliderRow(
                                title: "Durasi Crossfade",
                                valueText: String(format: "%.1f dtk", crossfade.crossfadeDuration),
                                value: $bindCrossfade.crossfadeDuration,
                                range: 0.5...12.0
                            )
                        }
                    }
                    .padding(16)
                    .background(OceanirTheme.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                Button {
                    showingSaveSheet = true
                } label: {
                    Label("Simpan sebagai Preset Kustom", systemImage: "plus.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(OceanirTheme.accentCyan, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.black)
                }
            }
            .padding(20)
            .padding(.bottom, OceanirTheme.bottomContentInsetWithMiniPlayer)
        }
        .background(OceanirTheme.obsidianBase.ignoresSafeArea())
        .alert("Simpan Preset EQ", isPresented: $showingSaveSheet) {
            TextField("Nama preset (mis. Malam Santai)", text: $customPresetName)
            Button("Simpan") {
                fx.saveCustomPreset(name: customPresetName)
                customPresetName = ""
            }
            Button("Batal", role: .cancel) {}
        }
    }

    private func fxSliderRow(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)
                Spacer()
                Text(valueText)
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(OceanirTheme.accentCyan)
            }
            Slider(value: value, in: range)
                .tint(OceanirTheme.accentCyan)
        }
    }
}

private struct VerticalEQSlider: View {
    @Binding var value: Double

    var body: some View {
        GeometryReader { geo in
            let normalized = CGFloat((value + 12.0) / 24.0)
            let yPos = geo.size.height * (1.0 - normalized)

            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 5)
                Capsule()
                    .fill(OceanirTheme.accentCyan)
                    .frame(width: 5, height: max(4, geo.size.height * normalized))
                Circle()
                    .fill(.white)
                    .frame(width: 14, height: 14)
                    .position(x: geo.size.width * 0.5, y: min(max(yPos, 7), geo.size.height - 7))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let ratio = 1.0 - min(max(drag.location.y / max(geo.size.height, 1), 0), 1)
                        value = (Double(ratio) * 24.0) - 12.0
                    }
            )
        }
    }
}
