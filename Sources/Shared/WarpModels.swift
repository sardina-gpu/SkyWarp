import Foundation

// MARK: - Wire models

/// Account block returned by the Cloudflare WARP registration API.
///
/// Decoded with `JSONDecoder.keyDecodingStrategy = .convertFromSnakeCase`, so
/// `account_type` maps to `accountType` and so on.
public struct WarpAccountInfo: Codable, Equatable, Sendable {
    public var id: String?
    public var accountType: String?
    public var warpPlus: Bool?
    public var license: String?
    public var quota: Double?
    public var usage: Double?
    public var premiumData: Double?

    public init(
        id: String? = nil,
        accountType: String? = nil,
        warpPlus: Bool? = nil,
        license: String? = nil,
        quota: Double? = nil,
        usage: Double? = nil,
        premiumData: Double? = nil
    ) {
        self.id = id
        self.accountType = accountType
        self.warpPlus = warpPlus
        self.license = license
        self.quota = quota
        self.usage = usage
        self.premiumData = premiumData
    }

    /// Cloudflare reports `free` for the free WARP tier. The boolean `warp_plus`
    /// flag is not reliable on its own (fresh free registrations may report
    /// `true`), so `account_type` is the primary source of truth.
    public var isPremium: Bool {
        if let type = accountType?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !type.isEmpty {
            return type != "free"
        }
        return warpPlus ?? false
    }

    /// True when the account payload carried at least one meaningful field.
    public var hasAnyValue: Bool {
        accountType != nil || license != nil || quota != nil || usage != nil || premiumData != nil || warpPlus != nil
    }
}

public struct WarpRegistrationResponse: Codable, Equatable, Sendable {
    public var id: String
    public var token: String
    public var account: WarpAccountInfo?
    public var config: WarpConfig?
    public var warpEnabled: Bool?
    public var name: String?

    public init(
        id: String,
        token: String,
        account: WarpAccountInfo? = nil,
        config: WarpConfig? = nil,
        warpEnabled: Bool? = nil,
        name: String? = nil
    ) {
        self.id = id
        self.token = token
        self.account = account
        self.config = config
        self.warpEnabled = warpEnabled
        self.name = name
    }
}

public struct WarpConfig: Codable, Equatable, Sendable {
    public var peers: [WarpPeer]?
    public var interface: WarpInterface?

    public init(peers: [WarpPeer]? = nil, interface: WarpInterface? = nil) {
        self.peers = peers
        self.interface = interface
    }
}

public struct WarpPeer: Codable, Equatable, Sendable {
    public var publicKey: String?
    public var endpoint: WarpPeerEndpoint?

    public init(publicKey: String? = nil, endpoint: WarpPeerEndpoint? = nil) {
        self.publicKey = publicKey
        self.endpoint = endpoint
    }
}

public struct WarpPeerEndpoint: Codable, Equatable, Sendable {
    public var host: String?
    public var v4: String?
    public var v6: String?

    public init(host: String? = nil, v4: String? = nil, v6: String? = nil) {
        self.host = host
        self.v4 = v4
        self.v6 = v6
    }
}

public struct WarpInterface: Codable, Equatable, Sendable {
    public var addresses: WarpAddresses?

    public init(addresses: WarpAddresses? = nil) {
        self.addresses = addresses
    }
}

public struct WarpAddresses: Codable, Equatable, Sendable {
    public var v4: String?
    public var v6: String?

    public init(v4: String? = nil, v6: String? = nil) {
        self.v4 = v4
        self.v6 = v6
    }
}

// MARK: - Local profile

/// Non-secret half of a WARP device registration. Persisted in `UserDefaults`.
/// The access token and the WireGuard private key live in the Keychain inside `WarpSecrets`.
public struct WarpProfile: Codable, Equatable, Sendable {
    public var registrationId: String
    public var deviceName: String
    public var publicKey: String
    public var addressV4: String
    public var addressV6: String
    public var peerPublicKey: String
    public var endpointHost: String?
    public var endpointV4: String?
    public var endpointV6: String?
    public var accountType: String
    public var license: String?
    public var usage: Double?
    public var quota: Double?
    public var premiumData: Double?
    public var createdAt: Date

    public init(
        registrationId: String,
        deviceName: String,
        publicKey: String,
        addressV4: String,
        addressV6: String,
        peerPublicKey: String,
        endpointHost: String? = nil,
        endpointV4: String? = nil,
        endpointV6: String? = nil,
        accountType: String = "free",
        license: String? = nil,
        usage: Double? = nil,
        quota: Double? = nil,
        premiumData: Double? = nil,
        createdAt: Date = Date()
    ) {
        self.registrationId = registrationId
        self.deviceName = deviceName
        self.publicKey = publicKey
        self.addressV4 = addressV4
        self.addressV6 = addressV6
        self.peerPublicKey = peerPublicKey
        self.endpointHost = endpointHost
        self.endpointV4 = endpointV4
        self.endpointV6 = endpointV6
        self.accountType = accountType
        self.license = license
        self.usage = usage
        self.quota = quota
        self.premiumData = premiumData
        self.createdAt = createdAt
    }

    public var isPremium: Bool {
        let type = accountType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !type.isEmpty && type != "free"
    }

    /// Short registration id shown in the UI (never the token).
    public var shortRegistrationId: String {
        String(registrationId.prefix(8)).uppercased()
    }

    public var ipv4CIDR: String { Self.cidr(addressV4, prefix: "32") }
    public var ipv6CIDR: String { Self.cidr(addressV6, prefix: "128") }

    public static let dnsServersV4 = ["1.1.1.1", "1.0.0.1"]
    public static let dnsServersV6 = ["2606:4700:4700::1111", "2606:4700:4700::1001"]
    public static let allowedIPsV4 = ["0.0.0.0/0"]
    public static let allowedIPsV6 = ["::/0"]
    public static let defaultMTU: UInt16 = 1280
    public static let defaultPersistentKeepAlive: UInt16 = 25

    /// Adds a host prefix when the API returned a bare address.
    public static func cidr(_ address: String, prefix: String) -> String {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if trimmed.contains("/") { return trimmed }
        return "\(trimmed)/\(prefix)"
    }

    /// Returns a copy with account fields refreshed from a Cloudflare account payload.
    public func applying(account: WarpAccountInfo, fallbackLicense: String? = nil) -> WarpProfile {
        var copy = self
        if let type = account.accountType?.trimmingCharacters(in: .whitespacesAndNewlines), !type.isEmpty {
            copy.accountType = type
        }
        if let license = account.license, !license.isEmpty {
            copy.license = license
        } else if let fallbackLicense, !fallbackLicense.isEmpty {
            copy.license = fallbackLicense
        }
        if let usage = account.usage { copy.usage = usage }
        if let quota = account.quota { copy.quota = quota }
        if let premiumData = account.premiumData { copy.premiumData = premiumData }
        return copy
    }

    /// Builds the payload handed to the packet tunnel extension.
    public func makeTunnelPayload(
        secrets: WarpSecrets,
        endpointPresetId: String,
        ipv6Enabled: Bool
    ) -> TunnelConfigurationPayload {
        let endpoint = WarpEndpointCatalog.resolve(
            selectedId: endpointPresetId,
            apiHost: endpointHost,
            apiFallback: endpointV4
        )
        var addresses = [ipv4CIDR]
        var dns = Self.dnsServersV4
        var allowedIPs = Self.allowedIPsV4

        if ipv6Enabled, !addressV6.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            addresses.append(ipv6CIDR)
            dns.append(contentsOf: Self.dnsServersV6)
            allowedIPs.append(contentsOf: Self.allowedIPsV6)
        }

        return TunnelConfigurationPayload(
            privateKey: secrets.privateKey,
            addresses: addresses,
            dnsServers: dns,
            peerPublicKey: peerPublicKey,
            endpoint: endpoint,
            allowedIPs: allowedIPs,
            persistentKeepAlive: Self.defaultPersistentKeepAlive,
            mtu: Self.defaultMTU,
            deviceName: deviceName
        )
    }
}

/// Secret half of a WARP device registration. Stored as one Keychain item.
public struct WarpSecrets: Codable, Equatable, Sendable {
    public var accessToken: String
    public var privateKey: String

    public init(accessToken: String, privateKey: String) {
        self.accessToken = accessToken
        self.privateKey = privateKey
    }
}
