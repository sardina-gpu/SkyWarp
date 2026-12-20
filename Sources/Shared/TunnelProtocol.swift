import Foundation

/// Identifiers shared between the app and its packet tunnel extension.
public enum TunnelConstants {
    /// Must match the extension's bundle identifier (`PRODUCT_BUNDLE_IDENTIFIER`).
    public static let providerBundleIdentifier = "com.skywarp.app.tunnel"
    /// Key used inside `NETunnelProviderProtocol.providerConfiguration`.
    public static let configurationKey = "tunnelConfiguration"
}

/// One-byte commands the app sends to the extension via `sendProviderMessage(_:)`.
public enum TunnelMessageKind: UInt8 {
    case stats = 1
    case logs = 2
    case clearLogs = 3
}

/// Runtime counters reported by the extension. Never contains key material.
public struct TunnelStats: Codable, Equatable {
    public var rxBytes: UInt64
    public var txBytes: UInt64
    public var lastHandshake: Date?
    public var interfaceName: String?
    public var uptime: TimeInterval
    public var peerCount: Int

    public init(
        rxBytes: UInt64,
        txBytes: UInt64,
        lastHandshake: Date?,
        interfaceName: String?,
        uptime: TimeInterval,
        peerCount: Int
    ) {
        self.rxBytes = rxBytes
        self.txBytes = txBytes
        self.lastHandshake = lastHandshake
        self.interfaceName = interfaceName
        self.uptime = uptime
        self.peerCount = peerCount
    }
}

/// A single diagnostic line. Used both by the app log and by the extension log.
public struct TunnelLogEntry: Codable, Equatable, Identifiable {
    public var id: UUID
    public var timestamp: Date
    public var isError: Bool
    public var message: String

    public init(id: UUID = UUID(), timestamp: Date = Date(), isError: Bool = false, message: String) {
        self.id = id
        self.timestamp = timestamp
        self.isError = isError
        self.message = message
    }
}
