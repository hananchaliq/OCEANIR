import SwiftUI
import UIKit

/// Full Vault Backup & Restore (.oceanirbackup) UI.
struct BackupVaultView: View {
    @Environment(AudioPlayerEngine.self) private var player
    @Environment(ListeningStatsManager.self) private var statsManager
    @Environment(SmartLibraryStore.self) private var smartLibrary
    @Environment(AudioFXProEngine.self) private var fxEngine
    @Environment(CrossfadeGaplessController.self) private var crossfade

    @State private var importText = ""
    @State private var statusMessage: String?

    var body: some View {
        List {
            Section("Ekspor Vault OCEANIR") {
                Text("Cadangkan seluruh lagu disukai, playlist lokal, smart playlist, folder, preset EQ 10-Band, dan pengaturan crossfade ke 1 kode terkompresi.")
                    .font(.footnote)
                    .foregroundStyle(OceanirTheme.textSecondary)

                Button {
                    exportToClipboard()
                } label: {
                    Label("Salin Kode Backup Vault", systemImage: "doc.on.doc.fill")
                        .foregroundStyle(OceanirTheme.accentCyan)
                }
            }

            Section("Pulihkan dari Backup") {
                TextEditor(text: $importText)
                    .frame(minHeight: 110)
                    .font(.system(size: 12, design: .monospaced))
                Button {
                    restoreFromText()
                } label: {
                    Label("Pulihkan Vault OCEANIR", systemImage: "arrow.down.doc.fill")
                        .foregroundStyle(OceanirTheme.accentMint)
                }
                .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if let msg = statusMessage {
                Section("Status") {
                    Text(msg)
                        .font(.footnote)
                        .foregroundStyle(OceanirTheme.accentCyan)
                }
            }
        }
        .navigationTitle("Backup Vault")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }

    private func exportToClipboard() {
        let snapshot = OceanirVaultSnapshot(
            formatVersion: 1,
            exportedAt: Date(),
            appVersion: "1.0.0",
            themeMode: .oceanObsidian,
            likedTrackIDs: Array(player.likedTrackIDs),
            localPlaylists: statsManager.localPlaylists,
            smartPlaylists: smartLibrary.smartPlaylists,
            folders: smartLibrary.folders,
            eqPreset: fxEngine.currentSnapshot(),
            crossfadeEnabled: crossfade.isCrossfadeEnabled,
            crossfadeDuration: crossfade.crossfadeDuration
        )
        do {
            let payload = try BackupVaultManager.exportPortableString(snapshot)
            UIPasteboard.general.string = payload
            Haptics.medium()
            statusMessage = "Kode Backup Vault (\(payload.count) karakter) berhasil disalin ke Clipboard."
        } catch {
            statusMessage = "Gagal mengekspor vault: \(error.localizedDescription)"
        }
    }

    private func restoreFromText() {
        do {
            let snapshot = try BackupVaultManager.importPortableString(importText)
            smartLibrary.replaceAll(smartPlaylists: snapshot.smartPlaylists, folders: snapshot.folders)
            fxEngine.applyPreset(snapshot.eqPreset)
            crossfade.isCrossfadeEnabled = snapshot.crossfadeEnabled
            crossfade.crossfadeDuration = snapshot.crossfadeDuration
            Haptics.medium()
            statusMessage = "Vault berhasil dipulihkan (\(snapshot.smartPlaylists.count) Smart Playlist, \(snapshot.folders.count) Folder, Preset EQ: \(snapshot.eqPreset.name))."
            importText = ""
        } catch {
            statusMessage = "Gagal memulihkan vault: \(error.localizedDescription)"
        }
    }
}
