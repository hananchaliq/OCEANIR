import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

struct OceanirWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: OceanirWidgetSnapshot
}

struct OceanirWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> OceanirWidgetEntry {
        OceanirWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (OceanirWidgetEntry) -> Void) {
        completion(OceanirWidgetEntry(date: Date(), snapshot: SharedWidgetStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OceanirWidgetEntry>) -> Void) {
        let entry = OceanirWidgetEntry(date: Date(), snapshot: SharedWidgetStore.load())
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct OceanirNowPlayingWidgetView: View {
    let entry: OceanirWidgetEntry
    @Environment(\.widgetFamily) private var family

    private let oceanBase = Color(red: 0.027, green: 0.043, blue: 0.071)
    private let oceanCyan = Color(red: 0.220, green: 0.851, blue: 0.961)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("OCEANIR", systemImage: "waveform")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(oceanCyan)
                Spacer()
                if entry.snapshot.streakDays > 0 {
                    Text("\(entry.snapshot.streakDays)d")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(.orange)
                }
            }
            Spacer(minLength: 2)
            Text(entry.snapshot.title)
                .font(.system(size: family == .systemSmall ? 14 : 16, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)
            Text(entry.snapshot.artist)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.68))
                .lineLimit(1)
            if family != .systemSmall && !entry.snapshot.activeLyric.isEmpty {
                Text(entry.snapshot.activeLyric)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(oceanCyan.opacity(0.9))
                    .lineLimit(1)
            }
            ProgressView(value: entry.snapshot.progress)
                .tint(oceanCyan)
        }
        .padding(14)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [oceanBase, Color(red: 0.06, green: 0.12, blue: 0.20)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct OceanirNowPlayingWidget: Widget {
    let kind = "OceanirNowPlayingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OceanirWidgetProvider()) { entry in
            OceanirNowPlayingWidgetView(entry: entry)
        }
        .configurationDisplayName("Oceanir Now Playing")
        .description("Lihat lagu aktif, lirik, dan progres pemutaran Oceanir.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#if canImport(ActivityKit)
@available(iOS 16.2, *)
struct OceanirLiveActivityWidget: Widget {
    private let oceanCyan = Color(red: 0.220, green: 0.851, blue: 0.961)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OceanirNowPlayingAttributes.self) { context in
            // Lock Screen / Banner Live Activity
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "waveform.circle.fill")
                        .foregroundStyle(oceanCyan)
                    Text(context.state.trackTitle)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Text(context.state.streamBadge)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(oceanCyan.opacity(0.2), in: Capsule())
                        .foregroundStyle(oceanCyan)
                }
                Text(context.state.artistName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
                if !context.state.activeLyricLine.isEmpty {
                    Text(context.state.activeLyricLine)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(oceanCyan)
                        .lineLimit(1)
                }
                ProgressView(value: context.state.progress)
                    .tint(oceanCyan)
            }
            .padding(14)
            .activityBackgroundTint(Color(red: 0.03, green: 0.05, blue: 0.09))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.title2)
                        .foregroundStyle(oceanCyan)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.trackTitle)
                            .font(.system(size: 14, weight: .bold))
                            .lineLimit(1)
                        Text(context.state.artistName)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Image(systemName: context.state.isPlaying ? "pause.fill" : "play.fill")
                        .foregroundStyle(oceanCyan)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 4) {
                        if !context.state.activeLyricLine.isEmpty {
                            Text(context.state.activeLyricLine)
                                .font(.caption2)
                                .foregroundStyle(oceanCyan)
                                .lineLimit(1)
                        }
                        ProgressView(value: context.state.progress)
                            .tint(oceanCyan)
                    }
                }
            } compactLeading: {
                Image(systemName: "waveform")
                    .foregroundStyle(oceanCyan)
            } compactTrailing: {
                Image(systemName: context.state.isPlaying ? "play.fill" : "pause.fill")
                    .font(.caption2)
                    .foregroundStyle(oceanCyan)
            } minimal: {
                Image(systemName: "waveform")
                    .foregroundStyle(oceanCyan)
            }
        }
    }
}
#endif

@main
struct OceanirWidgetsBundle: WidgetBundle {
    var body: some Widget {
        OceanirNowPlayingWidget()
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            OceanirLiveActivityWidget()
        }
        #endif
    }
}
