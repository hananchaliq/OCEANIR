import SwiftUI

/// Real-time 24-bar bioluminescent cyan & champagne-gold audio spectrum visualizer
/// driven by AudioPlayerEngine energy levels, paired with a Hi-Res stream badge.
struct OceanirSpectrumVisualizerView: View {
    let isPlaying: Bool
    let audioEnergy: Double
    let bassEnergy: Double
    let streamBadge: String
    let accentColor: Color
    var barCount: Int = 24

    private let champagneGold = Color(red: 0.94, green: 0.80, blue: 0.50)

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isPlaying ? OceanirTheme.accentMint : OceanirTheme.textTertiary)
                        .frame(width: 6, height: 6)
                    Text(isPlaying ? "LIVE DSP SPECTRUM" : "STANDBY")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.76))
                }

                Spacer()

                Text(streamBadge.isEmpty ? "HI-RES AUDIO" : streamBadge)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(champagneGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(champagneGold.opacity(0.14))
                            .overlay(
                                Capsule()
                                    .strokeBorder(champagneGold.opacity(0.38), lineWidth: 0.75)
                            )
                    )
            }

            TimelineView(.animation(paused: !isPlaying)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    let count = max(barCount, 8)
                    let spacing: CGFloat = 3.5
                    let totalSpacing = spacing * CGFloat(count - 1)
                    let barWidth = max(2.5, (size.width - totalSpacing) / CGFloat(count))
                    let midIndex = Double(count - 1) * 0.5

                    for i in 0..<count {
                        let normPos = Double(i) / Double(count - 1)
                        let centerWeight = 1.0 - abs(Double(i) - midIndex) / max(midIndex, 1.0) * 0.42
                        let lowBandWeight = max(0.0, 1.0 - normPos * 1.45)
                        let waveA = 0.5 + 0.5 * sin(t * 5.2 + Double(i) * 0.62)
                        let waveB = 0.5 + 0.5 * cos(t * 3.1 - Double(i) * 0.41)
                        let dynamicEnergy = (audioEnergy * 0.65 + bassEnergy * 0.55 * lowBandWeight)
                        let level: Double
                        if isPlaying {
                            let base = 0.14 + dynamicEnergy * (0.48 + 0.52 * (waveA * 0.65 + waveB * 0.35))
                            level = min(1.0, max(0.10, base * centerWeight))
                        } else {
                            level = 0.12 + 0.05 * centerWeight
                        }

                        let barHeight = max(4.0, size.height * CGFloat(level))
                        let x = CGFloat(i) * (barWidth + spacing)
                        let y = (size.height - barHeight) * 0.5
                        let rect = CGRect(x: x, y: y, width: barWidth, height: barHeight)
                        let path = Path(roundedRect: rect, cornerRadius: barWidth * 0.5)

                        let topColor = normPos > 0.68 ? champagneGold : accentColor
                        let shading = GraphicsContext.Shading.linearGradient(
                            Gradient(colors: [topColor.opacity(0.95), OceanirTheme.accentCyan.opacity(0.82), OceanirTheme.accentIndigo.opacity(0.55)]),
                            startPoint: CGPoint(x: x, y: y),
                            endPoint: CGPoint(x: x, y: y + barHeight)
                        )
                        context.fill(path, with: shading)
                    }
                }
                .frame(height: 30)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                )
        )
    }
}
