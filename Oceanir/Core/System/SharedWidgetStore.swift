import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif
#if canImport(ActivityKit)
import ActivityKit
#endif

/// Lightweight snapshot shared between the Oceanir app and OceanirWidgets.
public struct OceanirWidgetSnapshot: Codable, Sendable, Equatable {
    public var trackID: String
    public var title: String
    public var artist: String
    public var artworkURLString: String?
    public var isPlaying: Bool
    public var progress: Double
    public var activeLyric: String
    public var streakDays: Int
    public var updatedAt: Date

    public init(
        trackID: String = "",
        title: String = "Belum Memutar",
        artist: String = "Buka Oceanir untuk mulai",
        artworkURLString: String? = nil,
        isPlaying: Bool = false,
        progress: Double = 0,
        activeLyric: String = "",
        streakDays: Int = 0,
        updatedAt: Date = Date()
    ) {
        self.trackID = trackID
        self.title = title
        self.artist = artist
        self.artworkURLString = artworkURLString
        self.isPlaying = isPlaying
        self.progress = min(max(progress, 0), 1)
        self.activeLyric = activeLyric
        self.streakDays = streakDays
        self.updatedAt = updatedAt
    }

    public static let placeholder = OceanirWidgetSnapshot(
        trackID: "demo-oceanir",
        title: "Midnight Ocean Waves",
        artist: "Oceanir Studio",
        isPlaying: true,
        progress: 0.42,
        activeLyric: "Drifting beneath the bioluminescent tide...",
        streakDays: 7
    )
}

public enum SharedWidgetStore {
    public static let appGroupID = "group.com.oceanir.music.shared"
    private static let snapshotKey = "oceanir_widget_snapshot_v1"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    public static func save(_ snapshot: OceanirWidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    public static func load() -> OceanirWidgetSnapshot {
        guard let data = defaults.data(forKey: snapshotKey),
              let decoded = try? JSONDecoder().decode(OceanirWidgetSnapshot.self, from: data) else {
            return .placeholder
        }
        return decoded
    }

    @MainActor
    public static func updateLiveActivity(snapshot: OceanirWidgetSnapshot, streamBadge: String = "AAC") {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            let state = OceanirNowPlayingAttributes.ContentState(
                trackTitle: snapshot.title,
                artistName: snapshot.artist,
                isPlaying: snapshot.isPlaying,
                progress: snapshot.progress,
                activeLyricLine: snapshot.activeLyric,
                streamBadge: streamBadge
            )
            if let existing = Activity<OceanirNowPlayingAttributes>.activities.first {
                Task {
                    await existing.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(300)))
                }
            } else if !snapshot.trackID.isEmpty && snapshot.isPlaying {
                let attributes = OceanirNowPlayingAttributes(trackID: snapshot.trackID)
                _ = try? Activity<OceanirNowPlayingAttributes>.request(
                    attributes: attributes,
                    content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(300)),
                    pushType: nil
                )
            }
        }
        #endif
    }

    @MainActor
    public static func endLiveActivities() {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            for activity in Activity<OceanirNowPlayingAttributes>.activities {
                Task {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        }
        #endif
    }
}
