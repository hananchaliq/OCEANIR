import Foundation

/// Remote configuration payload allowing zero-rebuild InnerTube client version updates.
struct OceanirRemoteConfig: Codable, Sendable, Equatable {
    struct InnerTubeVersions: Codable, Sendable, Equatable {
        var webRemixVersion: String
        var androidVRVersion: String
        var iosVersion: String
        var androidMusicVersion: String
    }

    struct FeatureFlags: Codable, Sendable, Equatable {
        var sponsorBlockEnabled: Bool
        var spotifyPublicCatalogEnabled: Bool
        var karaokeRomanizationEnabled: Bool
        var listenTogetherRelayBaseURL: String
    }

    var schemaVersion: Int
    var updatedAt: String
    var innerTube: InnerTubeVersions
    var features: FeatureFlags

    static let fallback = OceanirRemoteConfig(
        schemaVersion: 1,
        updatedAt: "2026-12-31T11:00:00+07:00",
        innerTube: InnerTubeVersions(
            webRemixVersion: "1.20260401.01.00",
            androidVRVersion: "1.65.10",
            iosVersion: "20.11.6",
            androidMusicVersion: "8.05.51"
        ),
        features: FeatureFlags(
            sponsorBlockEnabled: true,
            spotifyPublicCatalogEnabled: true,
            karaokeRomanizationEnabled: true,
            listenTogetherRelayBaseURL: "https://aurora.naan.my.id"
        )
    )
}

/// Fetches and caches `remote-config.json` (24-hour TTL) to keep InnerTube resilient.
actor RemoteConfigService {
    static let shared = RemoteConfigService()

    private let cacheKey = "oceanir_remote_config_v1"
    private let lastFetchKey = "oceanir_remote_config_fetched_at"
    private let ttlSeconds: TimeInterval = 24 * 60 * 60
    private(set) var current: OceanirRemoteConfig = .fallback

    init() {
        if let data = UserDefaults.standard.data(forKey: "oceanir_remote_config_v1"),
           let decoded = try? JSONDecoder().decode(OceanirRemoteConfig.self, from: data) {
            self.current = decoded
        }
    }

    func refreshIfNeeded(remoteURL: URL? = nil, force: Bool = false) async -> OceanirRemoteConfig {
        let lastFetch = UserDefaults.standard.double(forKey: lastFetchKey)
        let now = Date().timeIntervalSince1970
        if !force && lastFetch > 0 && (now - lastFetch) < ttlSeconds {
            return current
        }

        guard let url = remoteURL else {
            return current
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.cachePolicy = .reloadIgnoringLocalCacheData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return current
            }
            let parsed = try JSONDecoder().decode(OceanirRemoteConfig.self, from: data)
            self.current = parsed
            if let encoded = try? JSONEncoder().encode(parsed) {
                UserDefaults.standard.set(encoded, forKey: cacheKey)
                UserDefaults.standard.set(now, forKey: lastFetchKey)
            }
            return parsed
        } catch {
            return current
        }
    }

    static func parseConfig(from data: Data) throws -> OceanirRemoteConfig {
        try JSONDecoder().decode(OceanirRemoteConfig.self, from: data)
    }
}
