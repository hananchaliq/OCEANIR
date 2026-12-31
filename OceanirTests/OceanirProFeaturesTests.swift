import Foundation
import XCTest
@testable import Oceanir

final class OceanirProFeaturesTests: XCTestCase {

    func testRemoteConfigParsesValidJSON() throws {
        let json = """
        {
          "schemaVersion": 1,
          "updatedAt": "2026-12-31T11:00:00+07:00",
          "innerTube": {
            "webRemixVersion": "1.20260401.01.00",
            "androidVRVersion": "1.65.10",
            "iosVersion": "20.11.6",
            "androidMusicVersion": "8.05.51"
          },
          "features": {
            "sponsorBlockEnabled": true,
            "spotifyPublicCatalogEnabled": true,
            "karaokeRomanizationEnabled": true,
            "listenTogetherRelayBaseURL": "https://aurora.naan.my.id"
          }
        }
        """.data(using: .utf8)!

        let config = try RemoteConfigService.parseConfig(from: json)
        XCTAssertEqual(config.schemaVersion, 1)
        XCTAssertEqual(config.innerTube.iosVersion, "20.11.6")
        XCTAssertTrue(config.features.karaokeRomanizationEnabled)
    }

    func testEqualPowerCrossfadeGainsMaintainConstantPower() {
        let start = CrossfadeGaplessController.equalPowerGains(progress: 0.0)
        XCTAssertEqual(start.outgoing, 1.0, accuracy: 0.001)
        XCTAssertEqual(start.incoming, 0.0, accuracy: 0.001)

        let mid = CrossfadeGaplessController.equalPowerGains(progress: 0.5)
        let powerSum = mid.outgoing * mid.outgoing + mid.incoming * mid.incoming
        XCTAssertEqual(powerSum, 1.0, accuracy: 0.001)

        let end = CrossfadeGaplessController.equalPowerGains(progress: 1.0)
        XCTAssertEqual(end.outgoing, 0.0, accuracy: 0.001)
        XCTAssertEqual(end.incoming, 1.0, accuracy: 0.001)
    }

    @MainActor
    func testAudioFXPro10BandPresetAndJSONRoundTrip() {
        let engine = AudioFXProEngine()
        let slowed = OceanirEQPreset.builtInPresets.first { $0.id == "slowed_reverb" }!
        engine.applyPreset(slowed)
        XCTAssertEqual(engine.bands.count, 10)
        XCTAssertEqual(engine.playbackRate, 0.85, accuracy: 0.001)
        XCTAssertEqual(engine.fiveBandProjection().count, 5)

        let exported = engine.exportJSON()
        XCTAssertNotNil(exported)
        engine.resetFlat()
        XCTAssertEqual(engine.playbackRate, 1.0, accuracy: 0.001)

        XCTAssertTrue(engine.importJSON(exported!))
        XCTAssertEqual(engine.playbackRate, 0.85, accuracy: 0.001)
    }

    func testSmartPlaylistEvaluationRules() {
        let tracks = [
            Track(id: "t1", title: "Short Pop", artist: "Nadin Amizah", durationSeconds: 150),
            Track(id: "t2", title: "Long Ballad", artist: "Hindia", durationSeconds: 310),
            Track(id: "t3", title: "Medium Track", artist: "Nadin Amizah", durationSeconds: 210)
        ]

        let shortDef = SmartPlaylistDefinition(name: "Short", rule: .shortTracks)
        let shortRes = shortDef.evaluate(allTracks: tracks, likedIDs: ["t1"], offlineIDs: ["t2"], playCounts: ["t2": 10, "t1": 3])
        XCTAssertEqual(shortRes.map(\.id), ["t1"])

        let topDef = SmartPlaylistDefinition(name: "Top", rule: .topPlayed)
        let topRes = topDef.evaluate(allTracks: tracks, likedIDs: ["t1"], offlineIDs: ["t2"], playCounts: ["t2": 10, "t1": 3])
        XCTAssertEqual(topRes.map(\.id), ["t2", "t1"])

        let artistDef = SmartPlaylistDefinition(name: "Nadin", rule: .artistContains, keyword: "nadin")
        let artistRes = artistDef.evaluate(allTracks: tracks, likedIDs: [], offlineIDs: [], playCounts: [:])
        XCTAssertEqual(artistRes.count, 2)
    }

    func testLyricsRomanizerAndKaraokeWordTiming() {
        XCTAssertFalse(LyricsRomanizer.needsRomanization("Hello Oceanir World"))
        XCTAssertTrue(LyricsRomanizer.needsRomanization("夜に駆ける"))
        XCTAssertTrue(LyricsRomanizer.needsRomanization("사랑해"))

        let words = LyricsRomanizer.karaokeWords(for: "Drifting under neon waves", startTime: 10.0, endTime: 14.0)
        XCTAssertEqual(words.count, 4)
        XCTAssertEqual(words.first?.startTime ?? -1, 10.0, accuracy: 0.01)
        XCTAssertEqual(words.last?.endTime ?? -1, 14.0, accuracy: 0.01)
    }

    func testBackupVaultPortableRoundTrip() throws {
        let snapshot = OceanirVaultSnapshot(
            formatVersion: 1,
            exportedAt: Date(timeIntervalSince1970: 1_767_170_000),
            appVersion: "1.0.0",
            themeMode: .oceanObsidian,
            likedTrackIDs: ["vidA", "vidB"],
            localPlaylists: [],
            smartPlaylists: SmartPlaylistDefinition.defaults,
            folders: [PlaylistFolder(name: "Chill", playlistIDs: ["p1"])],
            eqPreset: OceanirEQPreset.builtInPresets[1],
            crossfadeEnabled: true,
            crossfadeDuration: 5.5
        )
        let portable = try BackupVaultManager.exportPortableString(snapshot)
        XCTAssertTrue(portable.hasPrefix(BackupVaultManager.prefixV2))

        let restored = try BackupVaultManager.importPortableString(portable)
        XCTAssertEqual(restored.likedTrackIDs, ["vidA", "vidB"])
        XCTAssertEqual(restored.folders.first?.name, "Chill")
        XCTAssertEqual(restored.crossfadeDuration, 5.5, accuracy: 0.01)
    }

    func testWidgetSnapshotPersistence() {
        let snap = OceanirWidgetSnapshot(
            trackID: "test-widget-1",
            title: "Oceanir Anthem",
            artist: "Deep Sea",
            isPlaying: true,
            progress: 0.65,
            activeLyric: "Glowing in the dark",
            streakDays: 12
        )
        SharedWidgetStore.save(snap)
        let loaded = SharedWidgetStore.load()
        XCTAssertEqual(loaded.trackID, "test-widget-1")
        XCTAssertEqual(loaded.streakDays, 12)
    }

    @MainActor
    func testAmbientSoundscapeMixerSceneAndClamping() {
        let mixer = AmbientSoundscapeMixer()
        mixer.stopAll()
        XCTAssertEqual(mixer.activeLayerCount, 0)

        let preset = AmbientScenePreset.builtIn[0]
        mixer.applyScene(preset)
        XCTAssertTrue(mixer.isEnabled)
        XCTAssertGreaterThanOrEqual(mixer.activeLayerCount, 2)

        mixer.setVolume(1.8, for: .oceanWaves)
        XCTAssertEqual(mixer.volume(for: .oceanWaves), 1.0, accuracy: 0.001)

        mixer.setVolume(-0.4, for: .oceanWaves)
        XCTAssertEqual(mixer.volume(for: .oceanWaves), 0.0, accuracy: 0.001)

        mixer.stopAll()
        XCTAssertFalse(mixer.isEnabled)
        XCTAssertEqual(mixer.activeLayerCount, 0)
    }

    func testAlternateIconMetadataCompleteness() {
        XCTAssertEqual(OceanirAppIcon.allCases.count, 5)
        XCTAssertNil(OceanirAppIcon.deepOcean.alternateIconName)
        XCTAssertEqual(OceanirAppIcon.obsidianGold.alternateIconName, "OceanirIconGold")
        XCTAssertEqual(OceanirAppIcon.silverPearl.alternateIconName, "OceanirIconPearl")
        XCTAssertEqual(OceanirAppIcon.emeraldAbyss.alternateIconName, "OceanirIconAbyss")
        XCTAssertEqual(OceanirAppIcon.velvetCrimson.alternateIconName, "OceanirIconCrimson")
    }
}
