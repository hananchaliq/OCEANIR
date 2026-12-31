import SwiftUI

/// Smart Sleep Timer Pro Sheet with fade-out and shake-to-extend controls.
struct SleepTimerSheet: View {
    @Environment(SleepTimerController.self) private var sleepTimer
    @Environment(AudioPlayerEngine.self) private var player
    @Environment(\.dismiss) private var dismiss

    private let presets = [5, 10, 15, 30, 45, 60, 90]

    var body: some View {
        @Bindable var bindTimer = sleepTimer

        NavigationStack {
            List {
                Section {
                    HStack {
                        Label("Status Timer", systemImage: "moon.zzz.fill")
                            .foregroundStyle(OceanirTheme.accentCyan)
                        Spacer()
                        Text(sleepTimer.formattedRemaining)
                            .font(.system(size: 16, weight: .bold).monospacedDigit())
                            .foregroundStyle(sleepTimer.isActive ? OceanirTheme.accentMint : OceanirTheme.textSecondary)
                    }
                    if sleepTimer.isActive {
                        HStack(spacing: 12) {
                            Button("+10 Menit") {
                                Haptics.light()
                                sleepTimer.extendByMinutes(10)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(OceanirTheme.accentCyan)

                            Button("Matikan Timer", role: .destructive) {
                                Haptics.medium()
                                sleepTimer.cancel()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                Section("Pilih Durasi") {
                    ForEach(presets, id: \.self) { mins in
                        Button {
                            Haptics.selection()
                            sleepTimer.start(minutes: mins, onTickVolume: { _ in }, onExpire: {
                                if player.isPlaying { player.togglePlayPause() }
                            })
                            dismiss()
                        } label: {
                            HStack {
                                Text("\(mins) menit")
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "clock")
                                    .foregroundStyle(OceanirTheme.textTertiary)
                            }
                        }
                    }
                    Button {
                        Haptics.selection()
                        sleepTimer.setEndOfTrack()
                        dismiss()
                    } label: {
                        HStack {
                            Text("Hentikan di Akhir Lagu")
                                .foregroundStyle(OceanirTheme.accentCyan)
                            Spacer()
                            Image(systemName: "music.note.list")
                                .foregroundStyle(OceanirTheme.accentCyan)
                        }
                    }
                }

                Section("Opsi Pintar") {
                    Toggle("Fade-out volume 30 detik terakhir", isOn: $bindTimer.fadeOutEnabled)
                        .tint(OceanirTheme.accentCyan)
                    Toggle("Goyang HP untuk tambah +10 menit", isOn: $bindTimer.shakeToExtendEnabled)
                        .tint(OceanirTheme.accentCyan)
                }
            }
            .navigationTitle("Sleep Timer Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
