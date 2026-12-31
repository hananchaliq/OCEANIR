# OCEANIR — Native iOS Music App Blueprint & Maintenance Plan

**Version:** `1.0.0` (Build `100`)  
**Platform:** iOS 17.0 – iOS 26+ (Adaptive Liquid Glass)  
**Stack:** 100% Native Swift 5.9+ · SwiftUI (`@Observable`) · Metal · AVFoundation · WidgetKit · ActivityKit · **Zero Third-Party Dependencies**  
**Workspace:** `F:\files\HANAN\MAKN ENDE\KELAS XI\SEMESTER 02\VOCATIONAL\PROJECT\OCEANIR`  
**Bundle ID:** `com.oceanir.music` (`com.oceanir.music.widgets`, `com.oceanir.music.tests`)  

---

## 1. Visi Produk & Posisi OCEANIR

OCEANIR adalah aplikasi musik native iOS generasi baru yang menyatukan kekuatan terbaik dari **AuralysGlass / Aurora**, **Spotify**, **Metrolist**, dan **Apple Music iOS 26 Liquid Glass**, dibangun ulang secara modular untuk **nol error kompilasi**, **performa 120Hz ProMotion**, dan **siap di-update jangka panjang**.

### Identitas Visual (`OceanirTheme`)
- **Palet:** Deep Ocean Obsidian (`#070B12`) + Bioluminescent Cyan (`#38D9F5`) + Abyssal Teal (`#2EE6A8`) + Deep Indigo (`#6E7BF2`).
- **5 Pilar `ios-craft-ui`:**
  1. **Liquid Glass Adaptif:** Native `.glassEffect()` + `GlassEffectContainer` pada iOS 26+ (Xcode 26+) dengan fallback Metal Fresnel 120Hz pada iOS 17–18.
  2. **Disiplin Aksen Tunggal:** 1 aksen primer per konteks, spacing strict `4pt/8pt`, zero neon glow berlebihan.
  3. **Tipografi SF Pro + `tabular-nums`:** Semua timer, BPM, dB EQ, dan statistik memakai `.monospacedDigit()`.
  4. **Ergonomi Thumb Zone:** Floating 4-tab dock (`Beranda`, `Cari`, `Pustaka`, `Kamu`) + swipeable MiniPlayer, hit target minimum `44×44pt` (`≥ 64pt` di Driving Mode).
  5. **5 UI States Lengkap:** `default`, `loading` (skeleton presisi), `empty`, `error` (+ Retry), `disabled`.

---

## 2. Perbaikan Arsitektur dari AuralysGlass-iOS (Aurora)

| Masalah di Aurora | Solusi Permanen di OCEANIR |
| :--- | :--- |
| `AudioPlayerEngine.swift` membengkak 3.139 baris (God-Object) | Dipecah menjadi modul fokus: `AudioPlayerEngine` (facade), `CrossfadeGaplessController`, `AudioDSPEngine` (10-Band EQ + FX), `SmartQueueCurator`, `OfflineDownloadManager`, `LocalAudioImporter`, `SleepTimerController`, `BackupVaultManager` |
| 5-Band EQ terbatas | Upgrade ke **10-Band Parametric EQ** (32Hz–16kHz) + Preamp + **Slowed+Reverb, Nightcore, 8D Spatial Panning, Pitch/Speed terpisah, Vocal Reduction** |
| Tidak ada Widget & Dynamic Island | Target **`OceanirWidgets`** (WidgetKit Home/Lock Screen + ActivityKit Live Activity & Dynamic Island) |
| Hardcoded InnerTube client version rawan patah saat YouTube update | **`RemoteConfigService`** mengambil `remote-config.json` (cache 24 jam + fallback lokal) agar versi InnerTube bisa diperbarui tanpa rebuild IPA |
| Backup terbatas | **Full Vault Backup (`.oceanirbackup`)** + dukungan impor legacy `AURORA_SYNC_V2` & `OCEANIR_SYNC_V2` |
| Sideload update manual | **`apps.json`** (AltStore / SideStore Repo Feed) + In-App Update Banner otomatis |

---

## 3. Matriks Fitur (100% Parity + 11 Fitur Eksklusif OCEANIR)

### A. Parity Penuh (Auralys + Spotify + Metrolist)
- Katalog ganda **YouTube Music + Spotify** bebas iklan (`Semua | YT Music | Spotify`) dengan cache `spotifyId → ytVideoId`.
- **Floating Liquid Glass Dock** 4 tab (`Beranda`, `Cari`, `Pustaka`, `Kamu`) + Loupe Lens 120Hz + Liquid Glass Settings.
- **Synced Lyrics Multi-Source** (LRCLIB + YT Music) + Terjemahan Otomatis + **Guitar Chords**.
- **Listen Together Zero-Gap** (Internet room `OCN-XXXX` / `AUR-XXXX` + LAN WebSocket + kompensasi NTP + micro speed-nudge).
- **SponsorBlock** auto-skip segmen non-musik (intro/outro/sponsor).
- **Depth Poster Studio & Live Photo 3D** + Lyric Story Card + Video Exporter.
- **Spotify Playlist Importer**, Unlimited Offline Download + LRU Disk Cache, Listening Stats & Streak.

### B. 11 Fitur Baru Eksklusif OCEANIR
1. **True Gapless Dual-AVPlayer + Smart Crossfade (0–12 detik)**
2. **10-Band Parametric EQ + Preamp + Real-Time FX** (Slowed+Reverb, Nightcore, 8D Spatial, Pitch/Speed independen, Vocal Reduction)
3. **Word-by-Word Karaoke Lyrics + Romanisasi Otomatis** (Jepang/Korea/Mandarin/Arab → Latin)
4. **Dynamic Island, Live Activities & Home/Lock Screen Widgets (`OceanirWidgets`)**
5. **Smart Playlists & Playlist Folders** (filter otomatis berbasis rule: Top Played, Night Vibes, Short Tracks, Unplayed, Offline Only)
6. **Smart Sleep Timer Pro** (fade-out volume 30 detik terakhir + Shake to Extend +10 menit + End of Track)
7. **Driving / Focus Mode (Car UI)** (tombol ≥ 64pt + gestur swipe seluruh layar)
8. **Local Audio Importer** (FLAC, WAV, M4A, MP3 dari iOS Files app)
9. **Smart Offline & Data Saver** (Wi-Fi Only Auto-Download + kualitas adaptif Wi-Fi vs Seluler)
10. **Full Vault Backup & Restore (`.oceanirbackup`)** (pustaka, playlist, folder, EQ preset, pengaturan glass, statistik)
11. **Multi-Theme & Accessibility Engine** (Ocean Obsidian, Pure AMOLED Black, Midnight Glass, Dynamic Artwork, Reduced Motion)

---

## 4. Struktur Folder Project

```text
OCEANIR/
├── PLAN.md
├── README.md
├── project.yml
├── apps.json                               # AltStore / SideStore 1-Tap Update Feed
├── remote-config.json                      # Remote InnerTube Client Resilience Config
├── .github/workflows/
│   ├── build-ipa.yml                       # Auto-test, archive & build Oceanir-unsigned.ipa
│   └── preview-screenshots.yml             # Auto-capture 10 iPhone Simulator screenshots
├── scripts/
│   ├── verify_oceanir_project.py           # Static Swift/Asset/Plist/Project verifier
│   ├── generate_oceanir_icon.py            # Opaque 1024x1024 Oceanir AppIcon generator
│   └── bump_version.py                     # Semantic version bumper (project.yml + apps.json)
├── Oceanir/
│   ├── Info.plist
│   ├── Resources/Assets.xcassets/
│   ├── App/                                # OceanirApp.swift, RootTabContainerView.swift
│   ├── DesignSystem/                       # OceanirTheme, Metal Liquid Glass, AmbientMesh, Icons
│   ├── Core/
│   │   ├── Models/                         # MusicModels, SmartPlaylistModels, LiveActivityModels
│   │   ├── Audio/                          # AudioPlayerEngine, Crossfade, 10-Band DSP, Offline, LocalImporter, SleepTimer
│   │   ├── Auth/                           # KeychainStore, YTMusicAuthManager, GoogleLoginWebView
│   │   ├── YTMusic/                        # InnerTubeConfig, RemoteConfigService, Parser, StreamExtractor, Client, SponsorBlock
│   │   ├── Import/                         # SpotifyCatalogService, SpotifyImportService
│   │   ├── Lyrics/                         # LyricsService, Romanizer, Translation, GuitarChordService
│   │   ├── Media/                          # DepthPosterCoreRenderer, PosterVideoExporter
│   │   ├── Social/                         # ListenTogetherManager
│   │   ├── Stats/                          # ListeningStatsStore, OceanirCloudSync, BackupVaultManager
│   │   └── System/                         # OceanirUpdateChecker, SharedWidgetStore
│   └── Features/
│       ├── Home/                           # HomeView
│       ├── Search/                         # SearchView
│       ├── Library/                        # LibraryView, PlaylistDetailView, SmartPlaylistSheet, SpotifyImportSheet, LocalImportSheet
│       ├── Player/                         # FullPlayerView, SyncedLyricsView, DrivingModeView, SleepTimerSheet, QueueSheetView, AudioFXView, DepthPoster, ListenTogether
│       ├── Profile/                        # ProfileHubView, MetrolistSubViews, BackupVaultView
│       ├── Settings/                       # SettingsView, LiquidGlassSettingsView
│       └── Shared/                         # MusicRowComponents
├── OceanirWidgets/                         # WidgetKit Home/Lock Screen + Dynamic Island Live Activity
└── OceanirTests/                           # 40+ XCTest Unit Tests
```

---

## 5. Roadmap Eksekusi (Phase 0 – Phase 6)

- **Phase 0:** Scaffold struktur `OCEANIR`, `PLAN.md`, `project.yml`, `Info.plist`, generate AppIcon 1024×1024 opaque, `Assets.xcassets`, CI/CD workflows, `apps.json`, `remote-config.json`, dan script verifikasi.
- **Phase 1:** Core Models, Smart Playlist & Live Activity Models, Auth/Keychain, InnerTube + `RemoteConfigService` + StreamExtractor + SponsorBlock + Spotify Catalog.
- **Phase 2:** Modular Audio Engine (Gapless Dual-Player + Crossfade, 10-Band Parametric EQ & FX, Smart Queue, Offline Manager, Local Audio Importer, Sleep Timer Pro, Backup Vault).
- **Phase 3:** Liquid Glass Design System (`OceanirTheme`, Metal Fresnel Dock, Adaptive iOS 26 `.glassEffect()`, Ambient Mesh, Tab Icons).
- **Phase 4:** 4 Core Tabs (`Beranda`, `Cari`, `Pustaka`, `Kamu`) + `FullPlayerView` + `RootTabContainerView`.
- **Phase 5:** Pro Features (Karaoke + Romanisasi + Chords, Driving Mode, Smart Playlists, Listen Together, Depth Poster Studio, `OceanirWidgets` + Dynamic Island).
- **Phase 6:** XCTest Suite (40+ test), Static Verification (`verify_oceanir_project.py` → 0 errors), dan Release Tooling.

---

## 6. Strategi Maintenance & Update Jangka Panjang

### 1. Semantic Versioning & Release Otomatis
Gunakan script lokal untuk menaikkan versi secara konsisten di semua file:
```powershell
python scripts/bump_version.py 1.1.0 110 "Tambah fitur X & perbaikan Y"
git tag v1.1.0
git push origin main --tags
```
GitHub Actions (`build-ipa.yml`) otomatis menjalankan:
1. `python3 scripts/verify_oceanir_project.py`
2. `xcodegen generate`
3. `xcodebuild test` (XCTest di iPhone Simulator)
4. `xcodebuild archive` → `Oceanir-unsigned.ipa`
5. Upload otomatis ke **GitHub Release**.

### 2. Anti-Patah InnerTube (Zero-Rebuild Hotfix)
Saat YouTube mengubah versi client (`ANDROID_VR`, `IOS`, `WEB_REMIX`), cukup edit `remote-config.json` di repository. Aplikasi OCEANIR otomatis mengambil konfigurasi terbaru dalam 24 jam tanpa pengguna perlu install ulang `.ipa`.

### 3. 1-Tap Update via AltStore / SideStore
Tambahkan URL raw `apps.json` dari repo GitHub OCEANIR ke AltStore/SideStore Sources. Setiap rilis baru muncul otomatis di tab **Updates** iPhone.

### 4. Checklist Sebelum Setiap Rilis
- [ ] `python scripts/verify_oceanir_project.py` lulus 100% (0 errors).
- [ ] Semua XCTest di GitHub Actions `macos-latest` hijau.
- [ ] `preview-screenshots.yml` menghasilkan 10 layar tanpa clipping/overlap.
- [ ] `apps.json` diperbarui dengan versi, tanggal, dan `downloadURL` rilis terbaru.
