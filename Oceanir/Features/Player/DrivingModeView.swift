import SwiftUI

/// High-ergonomics Driving & Focus Mode (Car UI) with >= 64pt hit targets and full-screen swipe gestures.
struct DrivingModeView: View {
    @Environment(AudioPlayerEngine.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack {
            OceanirTheme.amoledBase.ignoresSafeArea()

            if let accent = player.dominantArtworkColor {
                RadialGradient(
                    colors: [accent.opacity(0.32), .clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: 420
                )
                .ignoresSafeArea()
            }

            VStack(spacing: 24) {
                // Top Bar
                HStack {
                    Label("Driving Mode", systemImage: "car.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(OceanirTheme.accentCyan)
                    Spacer()
                    Button {
                        Haptics.light()
                        dismiss()
                    } label: {
                        Text("Keluar")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 48)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer(minLength: 8)

                // Track Info
                VStack(spacing: 10) {
                    if let track = player.currentTrack {
                        CachedArtworkView(url: track.highResArtworkURL, cornerRadius: 24, maxPixelSize: 400)
                            .frame(width: 170, height: 170)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                            )
                        Text(track.title)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                        Text(track.artist)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(OceanirTheme.textSecondary)
                            .lineLimit(1)
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 54))
                            .foregroundStyle(OceanirTheme.accentCyan)
                        Text("Belum Ada Lagu Diputar")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }

                // Progress Bar
                VStack(spacing: 6) {
                    ProgressView(value: player.duration > 0 ? min(player.currentTime / player.duration, 1) : 0)
                        .tint(OceanirTheme.accentCyan)
                    HStack {
                        Text(formatClock(player.currentTime))
                        Spacer()
                        Text(formatClock(player.duration))
                    }
                    .font(.system(size: 14, weight: .medium).monospacedDigit())
                    .foregroundStyle(OceanirTheme.textSecondary)
                }
                .padding(.horizontal, 24)

                Spacer(minLength: 8)

                // Giant >= 72pt Transport Controls
                HStack(spacing: 24) {
                    Button {
                        Haptics.medium()
                        player.skipPrevious()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 80, height: 80)
                            .background(OceanirTheme.cardSurfaceElevated, in: Circle())
                    }

                    Button {
                        Haptics.medium()
                        player.togglePlayPause()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 42, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 108, height: 108)
                            .background(OceanirTheme.accentCyan, in: Circle())
                    }

                    Button {
                        Haptics.medium()
                        player.skipNext()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 80, height: 80)
                            .background(OceanirTheme.cardSurfaceElevated, in: Circle())
                    }
                }

                Text("Geser kiri/kanan di mana saja untuk ganti lagu")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(OceanirTheme.textTertiary)
                    .padding(.bottom, 24)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.width < -60 {
                        Haptics.medium()
                        player.skipNext()
                    } else if value.translation.width > 60 {
                        Haptics.medium()
                        player.skipPrevious()
                    }
                }
        )
        .preferredColorScheme(.dark)
    }

    private func formatClock(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
