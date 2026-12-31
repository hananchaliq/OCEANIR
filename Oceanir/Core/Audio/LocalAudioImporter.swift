import AVFoundation
import Foundation
import Observation

/// Imports local audio files (FLAC, WAV, M4A, MP3, AAC) from iOS Files into Oceanir's private library.
@Observable
@MainActor
final class LocalAudioImporter {
    static let supportedExtensions: Set<String> = ["mp3", "m4a", "flac", "wav", "aac", "aiff", "alac"]
    private let storageKey = "oceanir_local_imported_tracks_v1"

    private(set) var importedTracks: [Track] = []
    private(set) var isImporting = false
    private(set) var lastError: String?

    private var localAudioDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("OceanirLocalAudio", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) {
            importedTracks = decoded
        }
    }

    func localFileURL(for trackID: String) -> URL? {
        guard trackID.hasPrefix("local-") else { return nil }
        let files = (try? FileManager.default.contentsOfDirectory(at: localAudioDirectory, includingPropertiesForKeys: nil)) ?? []
        return files.first { $0.deletingPathExtension().lastPathComponent == trackID }
    }

    func importFiles(from urls: [URL]) async {
        isImporting = true
        lastError = nil
        defer { isImporting = false }

        for sourceURL in urls {
            let ext = sourceURL.pathExtension.lowercased()
            guard Self.supportedExtensions.contains(ext) else { continue }
            let scoped = sourceURL.startAccessingSecurityScopedResource()
            defer { if scoped { sourceURL.stopAccessingSecurityScopedResource() } }

            let trackID = "local-\(UUID().uuidString.prefix(12))"
            let destination = localAudioDirectory.appendingPathComponent("\(trackID).\(ext)")
            do {
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: sourceURL, to: destination)
                let track = await extractMetadata(from: destination, trackID: trackID, fallbackName: sourceURL.deletingPathExtension().lastPathComponent)
                importedTracks.insert(track, at: 0)
            } catch {
                lastError = "Gagal mengimpor \(sourceURL.lastPathComponent): \(error.localizedDescription)"
            }
        }
        persist()
    }

    func deleteImportedTrack(id: String) {
        if let url = localFileURL(for: id) {
            try? FileManager.default.removeItem(at: url)
        }
        importedTracks.removeAll { $0.id == id }
        persist()
    }

    private func extractMetadata(from url: URL, trackID: String, fallbackName: String) async -> Track {
        let asset = AVURLAsset(url: url)
        var title = fallbackName
        var artist = "File Lokal"
        var album: String? = "Oceanir Local Audio"
        var duration: Double = 0

        if let cmDuration = try? await asset.load(.duration) {
            let sec = CMTimeGetSeconds(cmDuration)
            if sec.isFinite && sec > 0 { duration = sec }
        }

        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                guard let key = item.commonKey else { continue }
                if let val = try? await item.load(.stringValue), !val.isEmpty {
                    switch key {
                    case .commonKeyTitle: title = val
                    case .commonKeyArtist: artist = val
                    case .commonKeyAlbumName: album = val
                    default: break
                    }
                }
            }
        }

        return Track(
            id: trackID,
            title: title,
            artist: artist,
            album: album,
            durationSeconds: duration,
            thumbnailURL: nil
        )
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(importedTracks) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
