import Foundation

/// Transport-agnostic description of the WireGuard tunnel that the app hands to the
/// packet tunnel extension through `NETunnelProviderProtocol.providerConfiguration`.
///
/// The payload is `Codable` so it can travel as JSON inside the provider configuration
/// property list. It intentionally lives in `Shared`: both the app and the extension
/// compile this file, while only the extension links `WireGuardKit`.
public struct TunnelConfigurationPayload: Codable, Equatable {
    /// WireGuard private key, base64 encoded (32 bytes).
    public var privateKey: String
    /// Interface addresses in CIDR notation, e.g. `172.16.0.2/32`.
    public var addresses: [String]
    /// DNS resolvers pushed into the tunnel network settings.
    public var dnsServers: [String]
    /// Cloudflare WARP peer public key, base64 encoded.
    public var peerPublicKey: String
    /// Peer endpoint, e.g. `engage.cloudflareclient.com:2408`.
    public var endpoint: String
    /// Routes captured by the tunnel, e.g. `0.0.0.0/0` and `::/0`.
    public var allowedIPs: [String]
    public var persistentKeepAlive: UInt16?
    public var mtu: UInt16?
    /// Human readable device name, shown by iOS in VPN settings.
    public var deviceName: String?

    public init(
        privateKey: String,
        addresses: [String],
        dnsServers: [String],
        peerPublicKey: String,
        endpoint: String,
        allowedIPs: [String],
        persistentKeepAlive: UInt16? = 25,
        mtu: UInt16? = 1280,
        deviceName: String? = nil
    ) {
        self.privateKey = privateKey
        self.addresses = addresses
        self.dnsServers = dnsServers
        self.peerPublicKey = peerPublicKey
        self.endpoint = endpoint
        self.allowedIPs = allowedIPs
        self.persistentKeepAlive = persistentKeepAlive
        self.mtu = mtu
        self.deviceName = deviceName
    }

    /// A `wg-quick` style configuration that can be imported into the official
    /// WireGuard client. Contains the private key: treat it as a secret.
    public var wgQuickConfiguration: String {
        var lines: [String] = []
        lines.append("[Interface]")
        lines.append("PrivateKey = \(privateKey)")
        if !addresses.isEmpty {
            lines.append("Address = \(addresses.joined(separator: ", "))")
        }
        if !dnsServers.isEmpty {
            lines.append("DNS = \(dnsServers.joined(separator: ", "))")
        }
        if let mtu {
            lines.append("MTU = \(mtu)")
        }
        lines.append("")
        lines.append("[Peer]")
        lines.append("PublicKey = \(peerPublicKey)")
        lines.append("AllowedIPs = \(allowedIPs.joined(separator: ", "))")
        lines.append("Endpoint = \(endpoint)")
        if let persistentKeepAlive {
            lines.append("PersistentKeepalive = \(persistentKeepAlive)")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
