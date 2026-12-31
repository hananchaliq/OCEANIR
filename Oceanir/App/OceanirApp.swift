import SwiftUI

@main
struct OceanirApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var authManager = YTMusicAuthManager()
    @State private var downloadManager = OfflineDownloadManager()
    @State private var statsManager = ListeningStatsManager()
    @State private var playerEngine = AudioPlayerEngine()
    @State private var glassConfig = LiquidGlassConfig()
    @State private var listenTogether = ListenTogetherManager()
    @State private var updateChecker = AuroraUpdateChecker()
    @State private var fxProEngine = AudioFXProEngine()
    @State private var crossfadeController = CrossfadeGaplessController()
    @State private var sleepTimer = SleepTimerController()
    @State private var smartLibrary = SmartLibraryStore()
    @State private var localAudioImporter = LocalAudioImporter()
    @State private var themeManager = OceanirThemeManager()
    @State private var ambientMixer = AmbientSoundscapeMixer()
    @State private var iconManager = AlternateIconManager()

    var body: some Scene {
        WindowGroup {
            RootTabContainerView()
                .environment(authManager)
                .environment(downloadManager)
                .environment(statsManager)
                .environment(playerEngine)
                .environment(glassConfig)
                .environment(listenTogether)
                .environment(updateChecker)
                .environment(fxProEngine)
                .environment(crossfadeController)
                .environment(sleepTimer)
                .environment(smartLibrary)
                .environment(localAudioImporter)
                .environment(themeManager)
                .environment(ambientMixer)
                .environment(iconManager)
                .onOpenURL { url in
                    _ = listenTogether.joinFromSyncLink(
                        url.absoluteString,
                        displayName: authManager.displayName
                    )
                }
                .onAppear {
                    playerEngine.attach(
                        authManager: authManager,
                        downloadManager: downloadManager,
                        statsManager: statsManager
                    )
                    listenTogether.attach(player: playerEngine)
                    statsManager.loadDemoPreviewStatsIfRequested()
                    playerEngine.loadDemoPreviewStateIfRequested()

                    Task {
                        let remoteURL = URL(string: "https://raw.githubusercontent.com/hananchaliq/OCEANIR/main/remote-config.json")
                        _ = await RemoteConfigService.shared.refreshIfNeeded(remoteURL: remoteURL)
                        _ = await VisitorDataStore.shared.ensureVisitorData()
                        _ = await ImageCacheStore.shared.pruneDiskCacheIfNeeded()
                        await updateChecker.checkForUpdatesIfNeeded()
                    }
                    if authManager.isSignedIn {
                        Task {
                            await authManager.refreshProfile()
                            await playerEngine.syncYTMusicAccountData()
                        }
                    }
                }
                .onChange(of: authManager.session?.updatedAt) { _, newValue in
                    if newValue != nil && authManager.isSignedIn {
                        Task {
                            await playerEngine.syncYTMusicAccountData()
                        }
                    } else if newValue == nil {
                        playerEngine.clearSyncedAccountData()
                    }
                }
                .onChange(of: playerEngine.currentTrack?.id) { _, _ in
                    syncWidgetAndLiveActivity()
                }
                .onChange(of: playerEngine.isPlaying) { _, _ in
                    syncWidgetAndLiveActivity()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        playerEngine.refreshForegroundAudioHealth()
                    }
                }
        }
    }

    private func syncWidgetAndLiveActivity() {
        let track = playerEngine.currentTrack
        let progress = playerEngine.duration > 0 ? (playerEngine.currentTime / playerEngine.duration) : 0
        let snapshot = OceanirWidgetSnapshot(
            trackID: track?.id ?? "",
            title: track?.title ?? "Belum Memutar",
            artist: track?.artist ?? "Buka Oceanir untuk mulai",
            artworkURLString: track?.highResArtworkURL?.absoluteString,
            isPlaying: playerEngine.isPlaying,
            progress: progress,
            activeLyric: "",
            streakDays: statsManager.streakDays
        )
        SharedWidgetStore.save(snapshot)
        SharedWidgetStore.updateLiveActivity(snapshot: snapshot, streamBadge: playerEngine.activeStreamBadge)
    }
}
