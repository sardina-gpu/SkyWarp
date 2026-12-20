import Foundation

/// Result of `https://1.1.1.1/cdn-cgi/trace` — what the internet sees right now.
struct ConnectionInfo: Equatable, Sendable {
    let ip: String
    /// Two-letter country code reported by Cloudflare (e.g. `DE`).
    let location: String
    /// Cloudflare colo code (e.g. `FRA`).
    let colo: String
    /// `on`, `off` or `plus`.
    let warp: String
    let checkedAt: Date

    var isWarpOn: Bool { warp == "on" || warp == "plus" }

    var flag: String { Formatting.flagEmoji(for: location) }
}

enum ConnectionCheckError: LocalizedError {
    case badResponse

    var errorDescription: String? {
        L10n.t("error.traceBadResponse")
    }
}

enum ConnectionChecker {
    /// Fetches the Cloudflare trace page. When the tunnel is up, the system routes this
    /// request through WireGuard, so `ip` / `warp` reflect the tunnel.
    static func fetch() async throws -> ConnectionInfo {
        guard let url = URL(string: "https://1.1.1.1/cdn-cgi/trace") else {
            throw ConnectionCheckError.badResponse
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.waitsForConnectivity = false
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("SkyWarp/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard
            let http = response as? HTTPURLResponse,
            (200..<300).contains(http.statusCode),
            let text = String(data: data, encoding: .utf8)
        else {
            throw ConnectionCheckError.badResponse
        }

        var fields: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if parts.count == 2 {
                fields[String(parts[0])] = String(parts[1])
            }
        }
        guard let ip = fields["ip"], !ip.isEmpty else {
            throw ConnectionCheckError.badResponse
        }
        return ConnectionInfo(
            ip: ip,
            location: fields["loc"] ?? "",
            colo: fields["colo"] ?? "",
            warp: fields["warp"] ?? "off",
            checkedAt: Date()
        )
    }
}
