import SwiftUI

/// Luxury 33⅓ RPM Tactile Vinyl Turntable with specular micro-grooves, animated tonearm, and beat-reactive halo.
struct VinylTurntableView: View {
    let artworkURL: URL?
    let isPlaying: Bool
    let beatEnergy: Double
    let bassEnergy: Double
    let accentColor: Color

    @State private var rotationAngle: Double = 0

    var body: some View {
        GeometryReader { geo in
            let diameter = min(geo.size.width, geo.size.height) * 0.88
            let labelSize = diameter * 0.42

            ZStack {
                // Bioluminescent beat-reactive rim halo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accentColor.opacity(0.28 + beatEnergy * 0.28),
                                OceanirTheme.accentCyan.opacity(0.10 + bassEnergy * 0.16),
                                .clear
                            ],
                            center: .center,
                            startRadius: diameter * 0.36,
                            endRadius: diameter * 0.62
                        )
                    )
                    .frame(width: diameter * 1.18, height: diameter * 1.18)
                    .scaleEffect(1.0 + CGFloat(bassEnergy * 0.045))
                    .animation(.easeOut(duration: 0.14), value: bassEnergy)

                // Spinning Vinyl Disc (TimelineView for silky 120Hz ProMotion rotation)
                TimelineView(.animation(paused: !isPlaying)) { timeline in
                    let spinDegrees = isPlaying
                        ? (timeline.date.timeIntervalSinceReferenceDate * 42.0).truncatingRemainder(dividingBy: 360.0)
                        : rotationAngle

                    ZStack {
                        // Deep obsidian vinyl body
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.12, green: 0.13, blue: 0.16),
                                        Color(red: 0.04, green: 0.045, blue: 0.06),
                                        Color(red: 0.08, green: 0.09, blue: 0.11),
                                        Color(red: 0.03, green: 0.035, blue: 0.05)
                                    ],
                                    center: .center,
                                    startRadius: labelSize * 0.45,
                                    endRadius: diameter * 0.5
                                )
                            )
                            .frame(width: diameter, height: diameter)
                            .shadow(color: .black.opacity(0.65), radius: 24, y: 14)

                        // Precision concentric micro-grooves
                        Canvas { context, size in
                            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                            let minR = (labelSize * 0.54)
                            let maxR = (diameter * 0.485)
                            let grooveCount = 26
                            for i in 0..<grooveCount {
                                let frac = CGFloat(i) / CGFloat(grooveCount)
                                let r = minR + (maxR - minR) * frac
                                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                                let opacity = (i % 5 == 0) ? 0.16 : 0.07
                                context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(opacity)), lineWidth: 0.6)
                            }
                        }
                        .frame(width: diameter, height: diameter)

                        // Anisotropic specular light reflection cone
                        Circle()
                            .fill(
                                AngularGradient(
                                    colors: [
                                        .clear,
                                        .white.opacity(0.14),
                                        .clear,
                                        .clear,
                                        accentColor.opacity(0.12),
                                        .white.opacity(0.10),
                                        .clear
                                    ],
                                    center: .center
                                )
                            )
                            .frame(width: diameter, height: diameter)
                            .blendMode(.screen)

                        // Outer machined rim bevel
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.32), .white.opacity(0.06), accentColor.opacity(0.35)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.4
                            )
                            .frame(width: diameter, height: diameter)

                        // Center Album Art Label
                        CachedArtworkView(url: artworkURL, cornerRadius: labelSize * 0.5, maxPixelSize: 420)
                            .frame(width: labelSize, height: labelSize)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .strokeBorder(Color(red: 0.92, green: 0.75, blue: 0.44).opacity(0.65), lineWidth: 1.5)
                            )

                        // Brushed gold spindle cap
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.96, green: 0.85, blue: 0.58),
                                        Color(red: 0.62, green: 0.48, blue: 0.24)
                                    ],
                                    center: .topLeading,
                                    startRadius: 1,
                                    endRadius: 10
                                )
                            )
                            .frame(width: 14, height: 14)
                            .overlay(Circle().strokeBorder(.black.opacity(0.5), lineWidth: 1))
                    }
                    .rotationEffect(.degrees(spinDegrees))
                    .onChange(of: isPlaying) { _, playing in
                        if !playing {
                            rotationAngle = spinDegrees
                        }
                    }
                }

                // Articulated Brushed-Gold Tonearm (top-right pivot)
                TonearmView(isEngaged: isPlaying, scale: diameter / 290.0)
                    .frame(width: diameter * 0.44, height: diameter * 0.72)
                    .offset(x: diameter * 0.41, y: -diameter * 0.14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct TonearmView: View {
    let isEngaged: Bool
    let scale: CGFloat

    var body: some View {
        let goldLight = Color(red: 0.95, green: 0.83, blue: 0.56)
        let goldDark = Color(red: 0.58, green: 0.46, blue: 0.24)

        ZStack(alignment: .top) {
            // Tonearm shaft + cartridge headshell
            VStack(spacing: 0) {
                Capsule()
                    .fill(LinearGradient(colors: [goldLight, goldDark], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 5 * scale, height: 128 * scale)
                    .shadow(color: .black.opacity(0.55), radius: 4, y: 3)

                RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                    .fill(Color(red: 0.14, green: 0.16, blue: 0.20))
                    .frame(width: 16 * scale, height: 28 * scale)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                            .strokeBorder(goldLight.opacity(0.7), lineWidth: 1)
                    )
                    .rotationEffect(.degrees(16))
                    .offset(x: -5 * scale, y: -4 * scale)
            }
            .padding(.top, 16 * scale)
            .rotationEffect(.degrees(isEngaged ? 22 : 4), anchor: UnitPoint(x: 0.5, y: 0.08))
            .animation(.spring(response: 0.58, dampingFraction: 0.76), value: isEngaged)

            // Machined gimbal pivot housing
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.24, green: 0.27, blue: 0.34), Color(red: 0.08, green: 0.09, blue: 0.12)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 22 * scale
                    )
                )
                .frame(width: 34 * scale, height: 34 * scale)
                .overlay(Circle().strokeBorder(goldLight.opacity(0.55), lineWidth: 1.2))
                .shadow(color: .black.opacity(0.6), radius: 8, y: 4)
        }
    }
}
