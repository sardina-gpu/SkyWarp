import Combine
import Foundation
import UIKit

enum AppDialog: Equatable {
    case resetDevice
}

/// Application state and use cases. Owns the WARP registration, drives the tunnel
/// through `TunnelManager` and keeps diagnostics up to date.
@MainActor
final class AppModel: ObservableObject {
    let tunnel: TunnelManager
    let settings: AppSettings

    // MARK: Navigation & transient UI

    @Published var selectedTab: AppTab = .connect
    @Published var notice: Notice?
    @Published var activeDialog: AppDialog?

    // MARK: Registration & account

    @Published private(set) var profile: WarpProfile?
    private var secrets: WarpSecrets?
    private let repository: ProfileRepository
    private let api = WarpAPI()

    // MARK: Connection details

    @Published private(set) var stats: TunnelStats?
    @Published private(set) var connectionInfo: ConnectionInfo?
    @Published var lastErrorText: String?
    @Published var checkErrorText: String?
    @Published private(set) var logs: [TunnelLogEntry] = []
    @Published private(set) var tunnelLogs: [TunnelLogEntry] = []

    // MARK: Busy flags

    @Published private(set) var isRegistering = false
    @Published private(set) var isSavingName = false
    @Published private(set) var isApplyingLicense = false
    @Published private(set) var isDeletingDevice = false
    @Published private(set) var isRefreshingAccount = false
    @Published private(set) var isCheckingConnection = false
    @Published private(set) var isRefreshingLogs = false

    private var cancellables = Set<AnyCancellable>()
    private var statsTask: Task<Void, Never>?
    private var connectTimeoutTask: Task<Void, Never>?
    private var noticeTask: Task<Void, Never>?
    private var traceTask: Task<Void, Never>?
    private var previousStatus: TunnelStatus = .disconnected
    private var isAppInitiatedConnect = false
    private var isAppInitiatedDisconnect = false

    // MARK: - Init

    init(
        tunnel: TunnelManager? = nil,
        repository: ProfileRepository = ProfileRepository(),
        settings: AppSettings? = nil
    ) {
        // Default argument expressions are evaluated in a nonisolated context,
        // so the @MainActor-isolated services are resolved inside the initializer.
        let resolvedTunnel = tunnel ?? TunnelManager()
        let resolvedSettings = settings ?? AppSettings()
        self.tunnel = resolvedTunnel
        self.repository = repository
        self.settings = resolvedSettings

        let loadedProfile = repository.loadProfile()
        let loadedSecrets = repository.loadSecrets()
        if let loadedProfile, let loadedSecrets {
            self.profile = loadedProfile
            self.secrets = loadedSecrets
        } else {
            // A profile without its Keychain secrets cannot be used — start clean.
            repository.clear()
            self.profile = nil
            self.secrets = nil
        }
        self.previousStatus = resolvedTunnel.status

        resolvedTunnel.$status
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                Task { @MainActor in
                    self?.handleStatusChange(status)
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Derived state

    var hasRegistration: Bool { profile != nil && secrets != nil }

    var isConnected: Bool { tunnel.status == .connected }

    /// `true` for the lite build or whenever the embedded tunnel extension is missing.
    var usesExternalTunnel: Bool { !tunnel.isNativeTunnelAvailable }

    var isBusy: Bool {
        switch tunnel.status {
        case .connecting, .disconnecting, .reasserting:
            return true
        case .disconnected, .connected:
            return isRegistering
        }
    }

    var canToggleConnection: Bool {
        tunnel.isPrepared && !isRegistering && tunnel.status != .disconnecting
    }

    var combinedLogs: [TunnelLogEntry] {
        (logs + tunnelLogs).sorted { $0.timestamp < $1.timestamp }
    }

    var resolvedEndpoint: String {
        WarpEndpointCatalog.resolve(
            selectedId: settings.selectedEndpointId,
            apiHost: profile?.endpointHost,
            apiFallback: profile?.endpointV4
        )
    }

    /// `wg-quick` text for the current registration, or `nil` before registration.
    var wgQuickConfiguration: String? {
        guard let profile, let secrets else { return nil }
        return makePayload(profile: profile, secrets: secrets).wgQuickConfiguration
    }

    func makePayload(profile: WarpProfile, secrets: WarpSecrets) -> TunnelConfigurationPayload {
        profile.makeTunnelPayload(
            secrets: secrets,
            endpointPresetId: settings.selectedEndpointId,
            ipv6Enabled: settings.ipv6Enabled
        )
    }

    // MARK: - Notices & log

    func showNotice(_ style: Notice.Style, _ message: String) {
        let newNotice = Notice(style: style, message: message)
        notice = newNotice
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            let nanoseconds: UInt64 = style == .error ? 6_000_000_000 : 4_000_000_000
            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled, let self = self else { return }
            if self.notice?.id == newNotice.id {
                self.notice = nil
            }
        }
    }

    func dismissNotice() {
        noticeTask?.cancel()
        notice = nil
    }

    private func appendLog(_ message: String, isError: Bool) {
        logs.append(TunnelLogEntry(isError: isError, message: message))
        if logs.count > 300 {
            logs.removeFirst(logs.count - 300)
        }
    }

    private func describe(_ error: Error) -> String {
        error.localizedDescription
    }

    private func updateProfile(_ transform: (inout WarpProfile) -> Void) {
        guard var current = profile else { return }
        transform(&current)
        do {
            try repository.saveProfile(current)
            profile = current
        } catch {
            appendLog(L10n.t("log.profileSaveFailed", describe(error)), isError: true)
        }
    }

    private func applyAccount(_ account: WarpAccountInfo, fallbackLicense: String? = nil) {
        guard let current = profile else { return }
        let updated = current.applying(account: account, fallbackLicense: fallbackLicense)
        do {
            try repository.saveProfile(updated)
            profile = updated
        } catch {
            appendLog(L10n.t("log.profileSaveFailed", describe(error)), isError: true)
        }
    }

    // MARK: - Lifecycle

    func bootstrap() async {
        await tunnel.prepare()
    }

    func handleScenePhaseActive() {
        guard tunnel.isPrepared, tunnel.status == .connected else { return }
        Task { [weak self] in
            guard let self = self else { return }
            if let fresh = await self.tunnel.fetchStats() {
                self.stats = fresh
            }
        }
    }

    // MARK: - Connect / disconnect

    func toggleConnection() {
        guard tunnel.isNativeTunnelAvailable else { return }
        switch tunnel.status {
        case .connected, .connecting, .reasserting:
            disconnect()
        case .disconnecting:
            break
        case .disconnected:
            Task { await connect() }
        }
    }

    func disconnect() {
        guard tunnel.status != .disconnected else { return }
        lastErrorText = nil
        isAppInitiatedDisconnect = true
        connectTimeoutTask?.cancel()
        appendLog(L10n.t("log.disconnecting"), isError: false)
        tunnel.stop()
    }

    func connect() async {
        guard tunnel.isNativeTunnelAvailable else { return }
        guard tunnel.status == .disconnected else { return }
        guard !isRegistering else { return }

        lastErrorText = nil
        isAppInitiatedDisconnect = false
        appendLog(L10n.t("log.connecting"), isError: false)

        if !hasRegistration {
            do {
                try await registerDevice()
            } catch {
                let message = describe(error)
                lastErrorText = message
                appendLog(L10n.t("log.registrationFailed", message), isError: true)
                showNotice(.error, message)
                Haptics.error()
                return
            }
        }

        guard let profile, let secrets else { return }
        let payload = makePayload(profile: profile, secrets: secrets)
        appendLog(L10n.t("log.endpoint", payload.endpoint), isError: false)

        isAppInitiatedConnect = true
        do {
            try await tunnel.start(payload: payload)
        } catch {
            isAppInitiatedConnect = false
            let message = describe(error)
            lastErrorText = message
            appendLog(L10n.t("log.startFailed", message), isError: true)
            showNotice(.error, message)
            Haptics.error()
            return
        }
        scheduleConnectTimeout()
    }

    /// Registers a brand new device, persists the profile + secrets and returns it.
    @discardableResult
    func registerDevice() async throws -> WarpProfile {
        guard !isRegistering else { throw WarpAPIError.incompleteRegistration }
        isRegistering = true
        defer { isRegistering = false }

        appendLog(L10n.t("log.generatingKeys"), isError: false)
        let keys = try WireGuardKeys.generateKeyPair()
        let response = try await api.register(
            publicKey: keys.publicKeyBase64,
            model: UIDevice.current.model,
            osVersion: Self.osVersionString
        )

        guard
            let peer = response.config?.peers?.first,
            let peerKey = peer.publicKey?.trimmingCharacters(in: .whitespacesAndNewlines), !peerKey.isEmpty,
            let addressV4 = response.config?.interface?.addresses?.v4?.trimmingCharacters(in: .whitespacesAndNewlines), !addressV4.isEmpty
        else {
            throw WarpAPIError.incompleteRegistration
        }

        let account = response.account
        let newProfile = WarpProfile(
            registrationId: response.id,
            deviceName: "SkyWarp \(UIDevice.current.model)",
            publicKey: keys.publicKeyBase64,
            addressV4: addressV4,
            addressV6: response.config?.interface?.addresses?.v6?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            peerPublicKey: peerKey,
            endpointHost: peer.endpoint?.host,
            endpointV4: peer.endpoint?.v4,
            endpointV6: peer.endpoint?.v6,
            accountType: account?.accountType ?? "free",
            license: account?.license,
            usage: account?.usage,
            quota: account?.quota,
            premiumData: account?.premiumData,
            createdAt: Date()
        )
        let newSecrets = WarpSecrets(accessToken: response.token, privateKey: keys.privateKeyBase64)

        do {
            try repository.save(profile: newProfile, secrets: newSecrets)
        } catch {
            throw WarpAPIError.invalidResponse(describe(error))
        }
        profile = newProfile
        secrets = newSecrets
        appendLog(L10n.t("log.registered", newProfile.shortRegistrationId), isError: false)

        // Best effort: flip the registration to "warp enabled" like the official client.
        do {
            try await api.setWarpEnabled(true, registrationId: response.id, token: response.token)
        } catch {
            appendLog(L10n.t("log.enableWarpWarning", describe(error)), isError: true)
        }
        return newProfile
    }

    /// Creates a registration from the Account tab without starting the tunnel.
    func registerFromAccount() async {
        guard !isRegistering, !hasRegistration else { return }
        _ = await registerForExternalTunnel()
    }

    /// Ensures a WARP registration exists for the external WireGuard handoff.
    @discardableResult
    func registerForExternalTunnel() async -> Bool {
        if hasRegistration { return true }
        guard !isRegistering else { return false }
        do {
            try await registerDevice()
            showNotice(.success, L10n.t("notice.registered"))
            return true
        } catch {
            let message = describe(error)
            appendLog(L10n.t("log.registrationFailed", message), isError: true)
            showNotice(.error, message)
            return false
        }
    }

    /// Writes the current `wg-quick` profile to `SkyWarp.conf` in the temporary
    /// directory so it can be handed to the official WireGuard app.
    func writeWGQuickConfigurationFile() -> URL? {
        guard let configuration = wgQuickConfiguration else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SkyWarp.conf")
        do {
            try configuration.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            showNotice(.error, L10n.t("notice.exportFailed"))
            return nil
        }
    }

    private func scheduleConnectTimeout() {
        connectTimeoutTask?.cancel()
        connectTimeoutTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard !Task.isCancelled, let self = self else { return }
            guard self.tunnel.status == .connecting || self.tunnel.status == .reasserting else { return }
            self.isAppInitiatedConnect = false
            self.tunnel.stop()
            let message = L10n.t("error.connectTimeout")
            self.lastErrorText = message
            self.appendLog(message, isError: true)
            self.showNotice(.error, message)
            Haptics.error()
        }
    }

    private func handleStatusChange(_ newStatus: TunnelStatus) {
        let oldStatus = previousStatus
        previousStatus = newStatus
        guard oldStatus != newStatus else { return }

        switch newStatus {
        case .connecting:
            if oldStatus == .disconnected {
                appendLog(L10n.t("log.stateConnecting"), isError: false)
            }
        case .connected:
            connectTimeoutTask?.cancel()
            isAppInitiatedConnect = false
            isAppInitiatedDisconnect = false
            lastErrorText = nil
            appendLog(L10n.t("log.stateConnected"), isError: false)
            Haptics.success()
            startStatsPolling()
            scheduleConnectionInfoRefresh()
        case .disconnecting:
            break
        case .reasserting:
            appendLog(L10n.t("log.stateReasserting"), isError: false)
        case .disconnected:
            connectTimeoutTask?.cancel()
            stopStatsPolling()
            stats = nil
            connectionInfo = nil
            checkErrorText = nil
            traceTask?.cancel()
            if isAppInitiatedConnect {
                isAppInitiatedConnect = false
                let message = L10n.t("error.connectFailed")
                lastErrorText = message
                appendLog(message, isError: true)
                showNotice(.error, message)
                Haptics.error()
            } else if isAppInitiatedDisconnect || oldStatus == .disconnecting {
                appendLog(L10n.t("log.stateDisconnected"), isError: false)
            } else if oldStatus == .connected || oldStatus == .connecting || oldStatus == .reasserting {
                appendLog(L10n.t("log.tunnelStoppedUnexpectedly"), isError: true)
            }
            isAppInitiatedDisconnect = false
        }
    }

    // MARK: - Stats & diagnostics

    private func startStatsPolling() {
        statsTask?.cancel()
        statsTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self = self else { return }
                guard self.tunnel.status == .connected else { break }
                if let fresh = await self.tunnel.fetchStats() {
                    self.stats = fresh
                }
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
    }

    private func stopStatsPolling() {
        statsTask?.cancel()
        statsTask = nil
    }

    private func scheduleConnectionInfoRefresh() {
        traceTask?.cancel()
        traceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled, let self = self else { return }
            guard self.tunnel.status == .connected else { return }
            await self.checkConnection(silent: true)
        }
    }

    /// Queries `https://1.1.1.1/cdn-cgi/trace`. When `silent` is true failures are not surfaced.
    func checkConnection(silent: Bool = false) async {
        if isCheckingConnection && silent { return }
        isCheckingConnection = true
        checkErrorText = nil
        defer { isCheckingConnection = false }
        do {
            let info = try await ConnectionChecker.fetch()
            connectionInfo = info
            appendLog(L10n.t("log.traceResult", info.ip, info.warp), isError: false)
        } catch {
            if silent {
                connectionInfo = nil
            } else {
                let message = describe(error)
                checkErrorText = message
                appendLog(L10n.t("log.traceFailed", message), isError: true)
            }
        }
    }

    func refreshLogs() async {
        guard !isRefreshingLogs else { return }
        isRefreshingLogs = true
        defer { isRefreshingLogs = false }
        switch tunnel.status {
        case .connected, .connecting, .reasserting:
            let fetched = await tunnel.fetchLogs()
            if !fetched.isEmpty || tunnel.status == .connected || tunnel.status == .connecting || tunnel.status == .reasserting {
                tunnelLogs = fetched
            }
        case .disconnecting, .disconnected:
            break
        }
    }

    func clearLogs() async {
        logs.removeAll()
        await tunnel.clearProviderLogs()
        tunnelLogs.removeAll()
    }

    // MARK: - Account

    func refreshAccount(showNotice shouldNotify: Bool = true) async {
        guard !isRefreshingAccount, let profile, let secrets else { return }
        isRefreshingAccount = true
        defer { isRefreshingAccount = false }
        do {
            let account = try await api.fetchAccount(registrationId: profile.registrationId, token: secrets.accessToken)
            applyAccount(account)
            appendLog(L10n.t("log.accountRefreshed"), isError: false)
            if shouldNotify {
                showNotice(.success, L10n.t("notice.accountRefreshed"))
            }
        } catch {
            let message = describe(error)
            appendLog(L10n.t("log.accountRefreshFailed", message), isError: true)
            if shouldNotify {
                showNotice(.error, message)
            }
        }
    }

    func applyLicense(_ raw: String) async {
        let license = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let profile, let secrets else { return }
        guard !license.isEmpty else {
            showNotice(.error, L10n.t("notice.licenseEmpty"))
            return
        }
        guard !isApplyingLicense else { return }
        isApplyingLicense = true
        defer { isApplyingLicense = false }

        appendLog(L10n.t("log.applyingLicense"), isError: false)
        do {
            let returned = try await api.applyLicense(license, registrationId: profile.registrationId, token: secrets.accessToken)
            var confirmed = false
            if let returned {
                applyAccount(returned, fallbackLicense: license)
                confirmed = self.profile?.isPremium ?? false
            }
            if !confirmed {
                do {
                    let account = try await api.fetchAccount(registrationId: profile.registrationId, token: secrets.accessToken)
                    applyAccount(account, fallbackLicense: license)
                    confirmed = self.profile?.isPremium ?? false
                } catch {
                    appendLog(L10n.t("log.accountFetchAfterLicenseFailed", describe(error)), isError: true)
                }
            }
            if confirmed {
                appendLog(L10n.t("log.licenseActivated"), isError: false)
                showNotice(.success, L10n.t("notice.licenseActivated"))
                Haptics.success()
            } else {
                updateProfile { current in
                    if current.license == nil || current.license?.isEmpty == true {
                        current.license = license
                    }
                }
                showNotice(.info, L10n.t("notice.licensePending"))
            }
        } catch {
            let message = describe(error)
            appendLog(L10n.t("log.licenseFailed", message), isError: true)
            showNotice(.error, message)
            Haptics.error()
        }
    }

    /// Renames the device on Cloudflare. Returns `true` when the name was saved.
    @discardableResult
    func saveDeviceName(_ raw: String) async -> Bool {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let profile, let secrets else { return false }
        guard !name.isEmpty else {
            showNotice(.error, L10n.t("notice.nameEmpty"))
            return false
        }
        guard name.count <= 48 else {
            showNotice(.error, L10n.t("notice.nameTooLong"))
            return false
        }
        guard name != profile.deviceName else { return true }
        guard !isSavingName else { return false }
        isSavingName = true
        defer { isSavingName = false }
        do {
            try await api.updateDeviceName(name, registrationId: profile.registrationId, token: secrets.accessToken)
            updateProfile { $0.deviceName = name }
            appendLog(L10n.t("log.nameUpdated", name), isError: false)
            showNotice(.success, L10n.t("notice.nameSaved"))
            return true
        } catch {
            let message = describe(error)
            appendLog(L10n.t("log.nameUpdateFailed", message), isError: true)
            showNotice(.error, message)
            return false
        }
    }

    // MARK: - Reset

    func requestResetDevice() {
        activeDialog = .resetDevice
    }

    func dismissDialog() {
        guard !isDeletingDevice else { return }
        activeDialog = nil
    }

    /// Deletes the WARP registration on Cloudflare, removes the VPN configuration and
    /// clears all local data. The next connect creates a fresh registration.
    func confirmResetDevice() async {
        guard !isDeletingDevice else { return }
        isDeletingDevice = true

        let oldProfile = profile
        let oldSecrets = secrets
        let wasConnected = tunnel.status != .disconnected
        if wasConnected {
            isAppInitiatedDisconnect = true
        }
        await tunnel.removeConfiguration()

        if let oldProfile, let oldSecrets {
            do {
                try await api.deleteDevice(registrationId: oldProfile.registrationId, token: oldSecrets.accessToken)
                appendLog(L10n.t("log.deviceDeleted"), isError: false)
            } catch {
                appendLog(L10n.t("log.deviceDeleteWarning", describe(error)), isError: true)
            }
        }

        repository.clear()
        profile = nil
        secrets = nil
        stats = nil
        connectionInfo = nil
        checkErrorText = nil
        lastErrorText = nil
        tunnelLogs = []
        appendLog(L10n.t("log.registrationCleared"), isError: false)

        isDeletingDevice = false
        activeDialog = nil
        isAppInitiatedConnect = false
        showNotice(.success, L10n.t("notice.deviceReset"))
    }

    // MARK: - Helpers

    static var osVersionString: String {
        let version = UIDevice.current.systemVersion
        let parts = version.split(separator: ".").count
        return parts >= 3 ? version : version + ".0"
    }
}
