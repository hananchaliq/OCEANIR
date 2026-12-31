# OCEANIR Music for iOS `v1.0.0`

Aplikasi musik **100% Native iOS (Swift 5.9+ · SwiftUI · Metal · AVFoundation · WidgetKit · ActivityKit)** tanpa dependensi pihak ketiga.

## Fitur Unggulan
- **Katalog Ganda Bebas Iklan:** YouTube Music + Spotify Catalog (`Semua | YT Music | Spotify`) dengan pemetaan `spotifyId → ytVideoId`.
- **Adaptive Liquid Glass UI (iOS 17–26+):** Native `.glassEffect()` di iOS 26+ dan Metal Fresnel Liquid Glass 120Hz di iOS 17–18.
- **True Gapless Dual-AVPlayer + Smart Crossfade (0–12 detik).**
- **10-Band Parametric EQ + Audio FX Pro:** Preamp, Bass Boost, Slowed + Reverb, Nightcore, 8D Spatial Panning, Pitch/Speed terpisah, Vocal Reduction.
- **Karaoke Lyrics + Romanisasi + Terjemahan + Guitar Chords.**
- **Dynamic Island, Live Activities & Home/Lock Screen Widgets (`OceanirWidgets`).**
- **Smart Playlists & Playlist Folders** + **Local Audio Importer** (FLAC, WAV, M4A, MP3).
- **Driving / Focus Mode (Car UI)** & **Smart Sleep Timer Pro** (fade-out 30 detik + shake to extend).
- **Listen Together Zero-Gap** (Internet room + LAN WebSocket) & **Depth Poster Studio / Live Photo 3D**.
- **Full Vault Backup (`.oceanirbackup`)** + dukungan legacy `AURORA_SYNC_V2` & **AltStore/SideStore `apps.json`**.

## Verifikasi Lokal & Build IPA
```powershell
python scripts/verify_oceanir_project.py
```
Push tag `v*` ke GitHub untuk otomatis menjalankan XCTest, build `Oceanir-unsigned.ipa`, dan melampirkan rilis di GitHub Releases.

Lihat [PLAN.md](PLAN.md) untuk blueprint arsitektur & panduan maintenance lengkap.
