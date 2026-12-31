import Foundation
import Observation

// MARK: - Oceanir Visual Theme Modes

enum OceanirThemeMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case oceanObsidian = "ocean_obsidian"
    case amoledBlack = "amoled_black"
    case midnightGlass = "midnight_glass"
    case dynamicArtwork = "dynamic_artwork"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .oceanObsidian: return "Ocean Obsidian"
        case .amoledBlack: return "Pure AMOLED"
        case .midnightGlass: return "Midnight Glass"
        case .dynamicArtwork: return "Dynamic Artwork"
        }
    }

    var subtitle: String {
        switch self {
        case .oceanObsidian: return "Biru laut dalam & cyan bioluminesen"
        case .amoledBlack: return "Hitam pekat #000 hemat baterai OLED"
        case .midnightGlass: return "Kaca biru tengah malam transparan"
        case .dynamicArtwork: return "Beradaptasi dengan warna sampul lagu"
        }
    }
}

// MARK: - Smart Playlist Rules & Playlist Folders

enum SmartPlaylistRuleKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case topPlayed = "top_played"
    case offlineReady = "offline_ready"
    case shortTracks = "short_tracks"
    case longTracks = "long_tracks"
    case likedOnly = "liked_only"
    case artistContains = "artist_contains"
    case titleContains = "title_contains"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .topPlayed: return "Sering Diputar"
        case .offlineReady: return "Tersimpan Offline"
        case .shortTracks: return "Lagu Singkat (< 3 mnt)"
        case .longTracks: return "Lagu Panjang (> 4.5 mnt)"
        case .likedOnly: return "Lagu Disukai"
        case .artistContains: return "Artis Mengandung"
        case .titleContains: return "Judul Mengandung"
        }
    }
}

struct SmartPlaylistDefinition: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var iconName: String
    var rule: SmartPlaylistRuleKind
    var keyword: String
    var limit: Int
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        iconName: String = "sparkles",
        rule: SmartPlaylistRuleKind,
        keyword: String = "",
        limit: Int = 50,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.rule = rule
        self.keyword = keyword
        self.limit = max(1, limit)
        self.createdAt = createdAt
    }

    static let defaults: [SmartPlaylistDefinition] = [
        SmartPlaylistDefinition(id: "smart-top", name: "Putaran Teratas", iconName: "flame.fill", rule: .topPlayed, limit: 30),
        SmartPlaylistDefinition(id: "smart-offline", name: "Siap Offline", iconName: "arrow.down.circle.fill", rule: .offlineReady, limit: 100),
        SmartPlaylistDefinition(id: "smart-short", name: "Quick Vibes (< 3m)", iconName: "bolt.fill", rule: .shortTracks, limit: 40),
        SmartPlaylistDefinition(id: "smart-liked", name: "Favorit Oceanir", iconName: "heart.fill", rule: .likedOnly, limit: 100)
    ]

    func evaluate(
        allTracks: [Track],
        likedIDs: Set<String>,
        offlineIDs: Set<String>,
        playCounts: [String: Int]
    ) -> [Track] {
        let needle = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var unique: [Track] = []
        var seen = Set<String>()
        for track in allTracks where seen.insert(track.id).inserted {
            unique.append(track)
        }

        let filtered: [Track]
        switch rule {
        case .topPlayed:
            filtered = unique
                .filter { (playCounts[$0.id] ?? 0) > 0 }
                .sorted { (playCounts[$0.id] ?? 0) > (playCounts[$1.id] ?? 0) }
        case .offlineReady:
            filtered = unique.filter { offlineIDs.contains($0.id) }
        case .shortTracks:
            filtered = unique.filter { $0.durationSeconds > 0 && $0.durationSeconds < 180 }
        case .longTracks:
            filtered = unique.filter { $0.durationSeconds >= 270 }
        case .likedOnly:
            filtered = unique.filter { likedIDs.contains($0.id) }
        case .artistContains:
            filtered = needle.isEmpty ? unique : unique.filter { $0.artist.lowercased().contains(needle) }
        case .titleContains:
            filtered = needle.isEmpty ? unique : unique.filter { $0.title.lowercased().contains(needle) }
        }

        return Array(filtered.prefix(limit))
    }
}

struct PlaylistFolder: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var iconName: String
    var playlistIDs: [String]
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        iconName: String = "folder.fill",
        playlistIDs: [String] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.playlistIDs = playlistIDs
        self.createdAt = createdAt
    }
}

@Observable
@MainActor
final class SmartLibraryStore {
    private let smartKey = "oceanir_smart_playlists_v1"
    private let folderKey = "oceanir_playlist_folders_v1"

    private(set) var smartPlaylists: [SmartPlaylistDefinition] = []
    private(set) var folders: [PlaylistFolder] = []

    init() {
        if let data = UserDefaults.standard.data(forKey: smartKey),
           let decoded = try? JSONDecoder().decode([SmartPlaylistDefinition].self, from: data),
           !decoded.isEmpty {
            smartPlaylists = decoded
        } else {
            smartPlaylists = SmartPlaylistDefinition.defaults
        }

        if let data = UserDefaults.standard.data(forKey: folderKey),
           let decoded = try? JSONDecoder().decode([PlaylistFolder].self, from: data) {
            folders = decoded
        }
    }

    func addSmartPlaylist(_ def: SmartPlaylistDefinition) {
        smartPlaylists.insert(def, at: 0)
        persist()
    }

    func deleteSmartPlaylist(id: String) {
        smartPlaylists.removeAll { $0.id == id }
        persist()
    }

    func createFolder(name: String, iconName: String = "folder.fill") {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        folders.insert(PlaylistFolder(name: trimmed, iconName: iconName), at: 0)
        persist()
    }

    func assignPlaylist(_ playlistID: String, toFolder folderID: String) {
        guard let idx = folders.firstIndex(where: { $0.id == folderID }) else { return }
        if !folders[idx].playlistIDs.contains(playlistID) {
            folders[idx].playlistIDs.append(playlistID)
            persist()
        }
    }

    func deleteFolder(id: String) {
        folders.removeAll { $0.id == id }
        persist()
    }

    func replaceAll(smartPlaylists: [SmartPlaylistDefinition], folders: [PlaylistFolder]) {
        self.smartPlaylists = smartPlaylists.isEmpty ? SmartPlaylistDefinition.defaults : smartPlaylists
        self.folders = folders
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(smartPlaylists) {
            UserDefaults.standard.set(data, forKey: smartKey)
        }
        if let data = try? JSONEncoder().encode(folders) {
            UserDefaults.standard.set(data, forKey: folderKey)
        }
    }
}
