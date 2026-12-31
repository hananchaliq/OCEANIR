import Foundation

#if canImport(ActivityKit)
import ActivityKit

/// ActivityKit attributes for Oceanir Dynamic Island & Lock Screen Live Activity.
@available(iOS 16.2, *)
public struct OceanirNowPlayingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var trackTitle: String
        public var artistName: String
        public var isPlaying: Bool
        public var progress: Double
        public var activeLyricLine: String
        public var streamBadge: String

        public init(
            trackTitle: String,
            artistName: String,
            isPlaying: Bool,
            progress: Double,
            activeLyricLine: String = "",
            streamBadge: String = "AAC"
        ) {
            self.trackTitle = trackTitle
            self.artistName = artistName
            self.isPlaying = isPlaying
            self.progress = min(max(progress, 0), 1)
            self.activeLyricLine = activeLyricLine
            self.streamBadge = streamBadge
        }
    }

    public var trackID: String

    public init(trackID: String) {
        self.trackID = trackID
    }
}
#endif
