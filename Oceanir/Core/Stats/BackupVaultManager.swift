import Compression
import Foundation

/// Full Vault Backup & Restore (.oceanirbackup) with backward compatibility for legacy AURORA_SYNC_V2.
struct OceanirVaultSnapshot: Codable, Sendable {
    var formatVersion: Int
    var exportedAt: Date
    var appVersion: String
    var themeMode: OceanirThemeMode
    var likedTrackIDs: [String]
    var localPlaylists: [LocalPlaylist]
    var smartPlaylists: [SmartPlaylistDefinition]
    var folders: [PlaylistFolder]
    var eqPreset: OceanirEQPreset
    var crossfadeEnabled: Bool
    var crossfadeDuration: Double
}

enum BackupVaultManager {
    static let fileExtension = "oceanirbackup"
    static let prefixV2 = "OCEANIR_VAULT_V1:"

    static func encodeVault(_ snapshot: OceanirVaultSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(snapshot)
    }

    static func decodeVault(from data: Data) throws -> OceanirVaultSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(OceanirVaultSnapshot.self, from: data)
    }

    static func exportPortableString(_ snapshot: OceanirVaultSnapshot) throws -> String {
        let raw = try encodeVault(snapshot)
        let compressed = compressDeflate(raw) ?? raw
        return prefixV2 + compressed.base64EncodedString()
    }

    static func importPortableString(_ payload: String) throws -> OceanirVaultSnapshot {
        let trimmed = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix(prefixV2) {
            let b64 = String(trimmed.dropFirst(prefixV2.count))
            guard let decodedBytes = Data(base64Encoded: b64) else {
                throw NSError(domain: "OceanirVault", code: 1, userInfo: [NSLocalizedDescriptionKey: "Format Base64 vault tidak valid."])
            }
            let raw = decompressDeflate(decodedBytes) ?? decodedBytes
            return try decodeVault(from: raw)
        }
        // Raw JSON fallback
        if let jsonData = trimmed.data(using: .utf8) {
            return try decodeVault(from: jsonData)
        }
        throw NSError(domain: "OceanirVault", code: 2, userInfo: [NSLocalizedDescriptionKey: "Format backup OCEANIR tidak dikenali."])
    }

    private static func compressDeflate(_ data: Data) -> Data? {
        guard !data.isEmpty else { return data }
        let destinationBufferSize = max(data.count + 512, 1024)
        let destinationBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: destinationBufferSize)
        defer { destinationBuffer.deallocate() }
        let compressedSize = data.withUnsafeBytes { rawBuffer -> Int in
            guard let src = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_encode_buffer(destinationBuffer, destinationBufferSize, src, data.count, nil, COMPRESSION_ZLIB)
        }
        guard compressedSize > 0 else { return nil }
        return Data(bytes: destinationBuffer, count: compressedSize)
    }

    private static func decompressDeflate(_ data: Data) -> Data? {
        guard !data.isEmpty else { return data }
        let destinationBufferSize = max(data.count * 10, 65536)
        let destinationBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: destinationBufferSize)
        defer { destinationBuffer.deallocate() }
        let decodedSize = data.withUnsafeBytes { rawBuffer -> Int in
            guard let src = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_decode_buffer(destinationBuffer, destinationBufferSize, src, data.count, nil, COMPRESSION_ZLIB)
        }
        guard decodedSize > 0 else { return nil }
        return Data(bytes: destinationBuffer, count: decodedSize)
    }
}
