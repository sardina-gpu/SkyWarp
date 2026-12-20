import Combine
import Foundation
#if !SKYWARP_LITE
import NetworkExtension
#endif

/// App-facing connection state. Mirrors `NEVPNStatus` without leaking NetworkExtension types.
enum TunnelStatus: Equatable {
    case disconnected
    case connecting
    case connected
    case disconnecting
    case reasserting
}

enum TunnelManagerError: LocalizedError {
    case encodingFailed
    case startFailed(String)
    case sessionUnavailable
    case nativeUnavailable

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            return L10n.t("error.invalidRequest")
        case .startFailed(let detail):
            return L10n.t("error.vpnStart", detail)
        case .sessionUnavailable:
            return L10n.t("error.sessionUnavailable")
        case .nativeUnavailable:
            return L10n.t("error.nativeTunnelUnavailable")
        }
    }
}

/// Owns the `NETunnelProviderManager` that points at the SkyWarp packet tunnel
/// extension and exposes connection state plus provider messaging to the app.
///
/// The `SKYWARP_LITE` build (SideStore / free provisioning) compiles out all
/// NetworkExtension code: `isNativeTunnelAvailable` stays `false` and the UI
/// falls back to exporting the WireGuard configuration for the official app.
@MainActor
final class TunnelManager: NSObject, ObservableObject {
    @Published private(set) var status: TunnelStatus = .disconnected
    @Published private(set) var connectedDate: Date?
    @Published private(set) var isPrepared = false
    #if SKYWARP_LITE
    @Published private(set) var isNativeTunnelAvailable = false
    #else
    @Published private(set) var isNativeTunnelAvailable = true

    private var manager: NETunnelProviderManager?
    private var cancellables = Set<AnyCancellable>()
    private var isObserving = false
    #endif

    // MARK: - Lifecycle

    /// Loads the saved VPN configuration and starts observing status changes.
    func prepare() async {
        #if SKYWARP_LITE
        isNativeTunnelAvailable = false
        isPrepared = true
        #else
        guard Self.bundledTunnelExtensionExists else {
            isNativeTunnelAvailable = false
            isPrepared = true
            return
        }
        await reloadManager()
        if !isObserving {
            isObserving = true
            NotificationCenter.default.publisher(for: .NEVPNStatusDidChange)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    Task { @MainActor in
                        self?.syncStatus()
                    }
                }
                .store(in: &cancellables)
        }
        isPrepared = true
        #endif
    }

    #if !SKYWARP_LITE
    private static var bundledTunnelExtensionExists: Bool {
        guard let pluginsURL = Bundle.main.builtInPlugInsURL else { return false }
        return FileManager.default.fileExists(
            atPath: pluginsURL.appendingPathComponent("SkyWarpTunnel.appex").path
        )
    }

    private func reloadManager() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            manager = managers.first { candidate in
                (candidate.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == TunnelConstants.providerBundleIdentifier
            }
        } catch {
            manager = nil
        }
        syncStatus()
    }

    private func loadOrCreateManager() async throws -> NETunnelProviderManager {
        if let manager {
            return manager
        }
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        if let match = managers.first(where: {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == TunnelConstants.providerBundleIdentifier
        }) {
            manager = match
            return match
        }
        let created = NETunnelProviderManager()
        manager = created
        return created
    }

    private func syncStatus() {
        guard let connection = manager?.connection else {
            status = .disconnected
            connectedDate = nil
            return
        }
        switch connection.status {
        case .connected:
            status = .connected
            connectedDate = connection.connectedDate ?? connectedDate ?? Date()
        case .connecting:
            status = .connecting
            connectedDate = nil
        case .disconnecting:
            status = .disconnecting
        case .reasserting:
            status = .reasserting
        case .disconnected, .invalid:
            status = .disconnected
            connectedDate = nil
        @unknown default:
            status = .disconnected
            connectedDate = nil
        }
    }
    #endif

    // MARK: - Control

    #if SKYWARP_LITE
    /// The lite build ships without `SkyWarpTunnel.appex`, so there is nothing to start.
    func start(payload: TunnelConfigurationPayload) async throws {
        _ = payload
        throw TunnelManagerError.nativeUnavailable
    }

    func stop() {}

    func removeConfiguration() async {}
    #else
    /// Saves the WireGuard payload into the VPN configuration and starts the tunnel.
    func start(payload: TunnelConfigurationPayload) async throws {
        let encoded: Data
        do {
            encoded = try JSONEncoder().encode(payload)
        } catch {
            throw TunnelManagerError.encodingFailed
        }

        let target: NETunnelProviderManager
        do {
            target = try await loadOrCreateManager()
        } catch {
            throw TunnelManagerError.startFailed(error.localizedDescription)
        }

        let protocolConfiguration = NETunnelProviderProtocol()
        protocolConfiguration.providerBundleIdentifier = TunnelConstants.providerBundleIdentifier
        protocolConfiguration.serverAddress = payload.endpoint
        protocolConfiguration.providerConfiguration = [TunnelConstants.configurationKey: encoded]
        protocolConfiguration.disconnectOnSleep = false

        target.protocolConfiguration = protocolConfiguration
        target.localizedDescription = "SkyWarp"
        target.isEnabled = true

        do {
            try await target.saveToPreferences()
            // Reload so the connection object is bound to the freshly saved configuration.
            try await target.loadFromPreferences()
        } catch {
            throw TunnelManagerError.startFailed(error.localizedDescription)
        }

        self.manager = target
        do {
            try target.connection.startVPNTunnel()
        } catch {
            throw TunnelManagerError.startFailed(error.localizedDescription)
        }
        syncStatus()
    }

    /// Asks the system to tear the tunnel down. Status updates arrive via notifications.
    func stop() {
        manager?.connection.stopVPNTunnel()
        syncStatus()
    }

    /// Stops the tunnel and removes the VPN configuration from iOS Settings.
    func removeConfiguration() async {
        guard let manager else {
            syncStatus()
            return
        }
        manager.connection.stopVPNTunnel()
        do {
            try await manager.removeFromPreferences()
        } catch {
            // If the system refuses (e.g. the connection is still tearing down) the local
            // registration is still cleared and the next connect overwrites the payload.
        }
        self.manager = nil
        syncStatus()
    }
    #endif

    // MARK: - Provider messaging

    #if SKYWARP_LITE
    /// Runtime counters from the extension (not available without the extension).
    func fetchStats() async -> TunnelStats? { nil }

    /// Log lines buffered inside the extension.
    func fetchLogs() async -> [TunnelLogEntry] { [] }

    /// Clears the log buffer inside the extension.
    func clearProviderLogs() async {}
    #else
    private func sendProviderMessage(_ payload: Data) async throws -> Data? {
        guard let session = manager?.connection as? NETunnelProviderSession else {
            throw TunnelManagerError.sessionUnavailable
        }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data?, Error>) in
            do {
                try session.sendProviderMessage(payload) { response in
                    continuation.resume(returning: response)
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private var canMessageProvider: Bool {
        guard let connection = manager?.connection else { return false }
        switch connection.status {
        case .connected, .connecting, .reasserting:
            return true
        default:
            return false
        }
    }

    /// Runtime counters from the extension (rx/tx bytes, last handshake, uptime).
    func fetchStats() async -> TunnelStats? {
        guard canMessageProvider else { return nil }
        do {
            guard let data = try await sendProviderMessage(Data([TunnelMessageKind.stats.rawValue])) else { return nil }
            return try JSONDecoder().decode(TunnelStats.self, from: data)
        } catch {
            return nil
        }
    }

    /// Log lines buffered inside the extension.
    func fetchLogs() async -> [TunnelLogEntry] {
        guard canMessageProvider else { return [] }
        do {
            guard let data = try await sendProviderMessage(Data([TunnelMessageKind.logs.rawValue])) else { return [] }
            return try JSONDecoder().decode([TunnelLogEntry].self, from: data)
        } catch {
            return []
        }
    }

    /// Clears the log buffer inside the extension.
    func clearProviderLogs() async {
        guard canMessageProvider else { return }
        _ = try? await sendProviderMessage(Data([TunnelMessageKind.clearLogs.rawValue]))
    }
    #endif
}
