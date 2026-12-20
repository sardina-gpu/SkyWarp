import Foundation

/// A selectable Cloudflare WARP ingress endpoint.
public struct WarpEndpointPreset: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    /// `nil` means "use the endpoint returned by the WARP API".
    public let address: String?

    public init(id: String, address: String?) {
        self.id = id
        self.address = address
    }
}

/// Curated list of WARP WireGuard ingress points.
///
/// Cloudflare publishes the canonical endpoint through the registration API
/// (`engage.cloudflareclient.com:2408`). The extra IP presets are well-known
/// anycast edges that can help when the hostname is blocked or resolves poorly.
/// All of them expect WireGuard on UDP port 2408.
public enum WarpEndpointCatalog {
    public static let automaticId = "auto"
    public static let defaultFallback = "engage.cloudflareclient.com:2408"

    public static let presets: [WarpEndpointPreset] = [
        WarpEndpointPreset(id: automaticId, address: nil),
        WarpEndpointPreset(id: "engage", address: "engage.cloudflareclient.com:2408"),
        WarpEndpointPreset(id: "162.159.192.1", address: "162.159.192.1:2408"),
        WarpEndpointPreset(id: "162.159.193.1", address: "162.159.193.1:2408"),
        WarpEndpointPreset(id: "162.159.195.1", address: "162.159.195.1:2408"),
        WarpEndpointPreset(id: "188.114.96.1", address: "188.114.96.1:2408"),
        WarpEndpointPreset(id: "188.114.97.1", address: "188.114.97.1:2408")
    ]

    public static func preset(for id: String) -> WarpEndpointPreset {
        presets.first(where: { $0.id == id }) ?? presets[0]
    }

    /// Resolves the endpoint address for a tunnel start.
    /// - Parameters:
    ///   - selectedId: the persisted preset id (`automaticId` for the API-provided host).
    ///   - apiHost: `config.peers[].endpoint.host` from the registration response.
    ///   - apiFallback: an IP/port returned by the API, used when `host` is missing.
    public static func resolve(selectedId: String, apiHost: String?, apiFallback: String? = nil) -> String {
        if selectedId != automaticId, let address = preset(for: selectedId).address {
            return address
        }
        if let host = apiHost?.trimmingCharacters(in: .whitespacesAndNewlines), !host.isEmpty {
            return normalizedHostPort(host)
        }
        if let fallback = apiFallback?.trimmingCharacters(in: .whitespacesAndNewlines), !fallback.isEmpty {
            return normalizedHostPort(fallback)
        }
        return defaultFallback
    }

    /// Normalises strings such as `162.159.195.8:0`, `engage.cloudflareclient.com` or
    /// `[2606:4700:d0::a29f:c007]:0` into `host:2408`.
    public static func normalizedHostPort(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return defaultFallback }

        // IPv6 literal, optionally wrapped in brackets and with a port.
        if trimmed.hasPrefix("[") {
            if let closing = trimmed.firstIndex(of: "]") {
                let host = String(trimmed[trimmed.startIndex...closing])
                let rest = trimmed[trimmed.index(after: closing)...]
                if rest.isEmpty || rest == ":" || rest == ":0" {
                    return "\(host):2408"
                }
                return "\(host)\(rest)"
            }
            return trimmed
        }

        let colonCount = trimmed.filter { $0 == ":" }.count
        if colonCount == 1, let colon = trimmed.lastIndex(of: ":") {
            let host = String(trimmed[..<colon])
            let port = String(trimmed[trimmed.index(after: colon)...])
            if port.isEmpty || port == "0" {
                return "\(host):2408"
            }
            return trimmed
        }
        if colonCount > 1 {
            // Bare IPv6 literal without a port.
            return "[\(trimmed)]:2408"
        }
        return "\(trimmed):2408"
    }
}
