import Foundation
import Network
import NetworkExtension
import os

enum PacketTunnelError: LocalizedError {
    case invalidConfiguration
    case adapterFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidConfiguration:
            return "The saved SkyWarp tunnel configuration is invalid."
        case .adapterFailure(let detail):
            return "WireGuard failed to start: \(detail)"
        }
    }
}

/// Translates the transport-agnostic payload received from the app into a `WireGuardKit`
/// tunnel configuration.
enum WireGuardConfigurationBuilder {
    static func makeTunnelConfiguration(from payload: TunnelConfigurationPayload) throws -> TunnelConfiguration {
        guard let privateKey = PrivateKey(base64Key: payload.privateKey) else {
            throw PacketTunnelError.invalidConfiguration
        }
        guard let peerPublicKey = PublicKey(base64Key: payload.peerPublicKey) else {
            throw PacketTunnelError.invalidConfiguration
        }
        guard let endpoint = Endpoint(from: payload.endpoint) else {
            throw PacketTunnelError.invalidConfiguration
        }

        var interface = InterfaceConfiguration(privateKey: privateKey)
        interface.addresses = payload.addresses.compactMap { IPAddressRange(from: $0) }
        interface.dns = payload.dnsServers.compactMap { DNSServer(from: $0) }
        interface.mtu = payload.mtu ?? 1280

        var peer = PeerConfiguration(publicKey: peerPublicKey)
        peer.allowedIPs = payload.allowedIPs.compactMap { IPAddressRange(from: $0) }
        peer.endpoint = endpoint
        peer.persistentKeepAlive = payload.persistentKeepAlive

        return TunnelConfiguration(name: payload.deviceName ?? "SkyWarp", interface: interface, peers: [peer])
    }
}

/// SkyWarp's packet tunnel extension. It owns the `WireGuardAdapter`, keeps a small
/// in-memory diagnostic log and answers stats/log requests from the containing app.
final class PacketTunnelProvider: NEPacketTunnelProvider {
    private let osLogger = Logger(subsystem: "com.skywarp.app.tunnel", category: "Tunnel")

    private let logQueue = DispatchQueue(label: "com.skywarp.app.tunnel.log")
    private var logEntries: [TunnelLogEntry] = []
    private let maxLogEntries = 400
    private var tunnelStartedAt: Date?

    private lazy var adapter: WireGuardAdapter = WireGuardAdapter(with: self) { [weak self] logLevel, message in
        self?.record(message, isError: logLevel == .error)
    }

    // MARK: - NEPacketTunnelProvider

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        record("Starting tunnel requested by the system", isError: false)

        guard
            let providerProtocol = protocolConfiguration as? NETunnelProviderProtocol,
            let payloadData = providerProtocol.providerConfiguration?[TunnelConstants.configurationKey] as? Data
        else {
            record("Saved protocol configuration is missing the tunnel payload", isError: true)
            completionHandler(PacketTunnelError.invalidConfiguration)
            return
        }

        let payload: TunnelConfigurationPayload
        do {
            payload = try JSONDecoder().decode(TunnelConfigurationPayload.self, from: payloadData)
        } catch {
            record("Failed to decode tunnel payload: \(error.localizedDescription)", isError: true)
            completionHandler(PacketTunnelError.invalidConfiguration)
            return
        }

        let configuration: TunnelConfiguration
        do {
            configuration = try WireGuardConfigurationBuilder.makeTunnelConfiguration(from: payload)
        } catch {
            record("Invalid WireGuard configuration: \(error.localizedDescription)", isError: true)
            completionHandler(error)
            return
        }

        logQueue.sync {
            tunnelStartedAt = Date()
        }
        record(
            "Endpoint \(payload.endpoint); addresses \(payload.addresses.joined(separator: ", ")); allowed IPs \(payload.allowedIPs.joined(separator: ", "))",
            isError: false
        )

        adapter.start(tunnelConfiguration: configuration) { [weak self] adapterError in
            guard let self = self else {
                completionHandler(PacketTunnelError.adapterFailure("extension was deallocated"))
                return
            }
            if let adapterError {
                let description = Self.describe(adapterError)
                self.record("WireGuard adapter failed to start: \(description)", isError: true)
                completionHandler(PacketTunnelError.adapterFailure(description))
                return
            }
            let interfaceName = self.adapter.interfaceName ?? "unknown"
            self.record("Tunnel interface is \(interfaceName)", isError: false)
            completionHandler(nil)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        record("Stopping tunnel (reason \(reason.rawValue))", isError: false)
        adapter.stop { [weak self] error in
            if let error {
                self?.record("Failed to stop WireGuard adapter: \(Self.describe(error))", isError: true)
            }
            self?.logQueue.sync {
                self?.tunnelStartedAt = nil
            }
            completionHandler()
        }
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)? = nil) {
        guard let completionHandler = completionHandler else { return }
        guard let kind = messageData.first.flatMap(TunnelMessageKind.init(rawValue:)) else {
            completionHandler(nil)
            return
        }

        switch kind {
        case .stats:
            let uptime: TimeInterval = logQueue.sync {
                guard let tunnelStartedAt = tunnelStartedAt else { return 0 }
                return Date().timeIntervalSince(tunnelStartedAt)
            }
            adapter.getRuntimeConfiguration { [weak self] settings in
                let parsed = settings.map { Self.parseRuntimeConfiguration($0) } ?? RuntimeStats.empty
                let stats = TunnelStats(
                    rxBytes: parsed.rxBytes,
                    txBytes: parsed.txBytes,
                    lastHandshake: parsed.lastHandshake,
                    interfaceName: self?.adapter.interfaceName,
                    uptime: uptime,
                    peerCount: parsed.peerCount
                )
                completionHandler(Self.encode(stats))
            }
        case .logs:
            let entries: [TunnelLogEntry] = logQueue.sync { logEntries }
            completionHandler(Self.encode(entries))
        case .clearLogs:
            logQueue.sync { logEntries.removeAll() }
            completionHandler(Data())
        }
    }

    // MARK: - Logging

    private func record(_ message: String, isError: Bool) {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let clipped = trimmed.count > 500 ? String(trimmed.prefix(500)) + "…" : trimmed
        let entry = TunnelLogEntry(isError: isError, message: clipped)
        logQueue.sync {
            logEntries.append(entry)
            if logEntries.count > maxLogEntries {
                logEntries.removeFirst(logEntries.count - maxLogEntries)
            }
        }
        if isError {
            osLogger.error("\(clipped, privacy: .public)")
        } else {
            osLogger.debug("\(clipped, privacy: .public)")
        }
    }

    // MARK: - Helpers

    private static func encode<T: Encodable>(_ value: T) -> Data? {
        try? JSONEncoder().encode(value)
    }

    private static func describe(_ error: WireGuardAdapterError) -> String {
        switch error {
        case .cannotLocateTunnelFileDescriptor:
            return "could not locate the tunnel file descriptor"
        case .invalidState:
            return "adapter is in an invalid state"
        case .dnsResolution(let errors):
            return "DNS resolution failed for " + errors.map { $0.address }.joined(separator: ", ")
        case .setNetworkSettings(let underlying):
            return "setTunnelNetworkSettings failed: \(underlying.localizedDescription)"
        case .startWireGuardBackend(let code):
            return "wgTurnOn returned \(code)"
        default:
            return "unknown adapter error"
        }
    }

    struct RuntimeStats {
        var rxBytes: UInt64 = 0
        var txBytes: UInt64 = 0
        var lastHandshake: Date?
        var peerCount: Int = 0

        static let empty = RuntimeStats()
    }

    /// Parses the WireGuard UAPI text returned by `WireGuardAdapter.getRuntimeConfiguration`.
    /// Lines look like `rx_bytes=1234`, `last_handshake_time_sec=1700000000`, `public_key=...`.
    static func parseRuntimeConfiguration(_ text: String) -> RuntimeStats {
        var result = RuntimeStats()
        var handshakeSeconds: Double?
        var handshakeNanoseconds: Double = 0

        for rawLine in text.split(whereSeparator: \.isNewline) {
            let parts = rawLine.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            let key = String(parts[0])
            let value = String(parts[1])
            switch key {
            case "rx_bytes":
                if let parsed = UInt64(value) { result.rxBytes &+= parsed }
            case "tx_bytes":
                if let parsed = UInt64(value) { result.txBytes &+= parsed }
            case "last_handshake_time_sec":
                handshakeSeconds = Double(value)
            case "last_handshake_time_nsec":
                handshakeNanoseconds = Double(value) ?? 0
            case "public_key":
                result.peerCount += 1
            default:
                break
            }
        }

        if let handshakeSeconds = handshakeSeconds, handshakeSeconds > 0 {
            result.lastHandshake = Date(timeIntervalSince1970: handshakeSeconds + handshakeNanoseconds / 1_000_000_000)
        }
        return result
    }
}
