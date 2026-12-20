import SwiftUI

struct ConnectView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var tunnel: TunnelManager
    @Environment(\.m3) private var m3

    @State private var showsWireGuardSheet = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                    hero(diameter: orbDiameter(for: geometry.size))
                    if app.usesExternalTunnel {
                        externalCard
                    } else {
                        if let errorText = app.lastErrorText {
                            errorCard(errorText)
                        }
                        if tunnel.status == .connected {
                            connectedDetails
                        } else if app.lastErrorText == nil {
                            tipsCard
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .background(m3.surface)
        }
        .sheet(isPresented: $showsWireGuardSheet) {
            ExportConfigView()
                .environmentObject(app)
                .environment(\.m3, m3)
        }
    }

    private func orbDiameter(for size: CGSize) -> CGFloat {
        let width = min(size.width, 560)
        return min(max(width * 0.54, 188), 244)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            WarpLogoMark(size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text("SkyWarp")
                    .font(M3Type.titleLargeEmphasized)
                    .foregroundStyle(m3.onSurface)
                Text(L10n.t("connect.tagline"))
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onSurfaceVariant)
            }
            Spacer(minLength: 8)
            if app.hasRegistration {
                let premium = app.profile?.isPremium ?? false
                M3Chip(
                    title: premium ? "WARP+" : L10n.t("connect.tier.free"),
                    systemImage: premium ? "sparkles" : "shield.lefthalf.filled",
                    tone: premium ? .tertiary : .neutral
                )
            }
        }
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    // MARK: - Hero

    private func hero(diameter: CGFloat) -> some View {
        let external = app.usesExternalTunnel
        return VStack(spacing: 12) {
            statusPill
                .padding(.top, 8)

            ConnectOrb(
                status: tunnel.status,
                isRegistering: app.isRegistering,
                diameter: diameter,
                idleIconName: external ? "square.and.arrow.up" : "power",
                accessibilityLabelOverride: external ? L10n.t("connect.orb.a11y.external") : nil,
                accessibilityHintOverride: external ? L10n.t("connect.orb.hint.external") : nil
            ) {
                handleOrbTap()
            }
            .padding(.vertical, 2)

            Text(headline)
                .font(M3Type.headlineMediumEmphasized)
                .foregroundStyle(m3.onSurface)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text(caption)
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
    }

    private var statusPill: some View {
        HStack(spacing: 8) {
            M3StatusDot(color: statusColor, pulsing: isPulsing)
            Text(statusLabel)
                .font(M3Type.labelLargeEmphasized)
                .foregroundStyle(m3.onSurfaceVariant)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(m3.surfaceContainer, in: M3Shape.rounded(M3Shape.small))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.t("connect.status.a11y", statusLabel)))
    }

    private var isPulsing: Bool {
        tunnel.status == .connecting || tunnel.status == .reasserting || app.isRegistering
    }

    private var statusColor: Color {
        if app.usesExternalTunnel { return m3.tertiary }
        switch tunnel.status {
        case .connected: return m3.primary
        case .connecting, .reasserting: return m3.tertiary
        case .disconnecting, .disconnected: return m3.outline
        }
    }

    private var statusLabel: String {
        if app.isRegistering && tunnel.status == .disconnected {
            return L10n.t("status.registering")
        }
        if app.usesExternalTunnel {
            return L10n.t("status.external")
        }
        switch tunnel.status {
        case .disconnected: return L10n.t("status.disconnected")
        case .connecting: return L10n.t("status.connecting")
        case .connected: return L10n.t("status.connected")
        case .disconnecting: return L10n.t("status.disconnecting")
        case .reasserting: return L10n.t("status.reasserting")
        }
    }

    private var headline: String {
        if app.isRegistering && tunnel.status == .disconnected {
            return L10n.t("connect.headline.registering")
        }
        if app.usesExternalTunnel {
            return L10n.t("connect.headline.external")
        }
        switch tunnel.status {
        case .connected: return L10n.t("connect.headline.connected")
        case .connecting, .reasserting: return L10n.t("connect.headline.connecting")
        case .disconnecting: return L10n.t("connect.headline.disconnecting")
        case .disconnected: return L10n.t("connect.headline.idle")
        }
    }

    private var caption: String {
        if app.isRegistering && tunnel.status == .disconnected {
            return L10n.t("connect.caption.registering")
        }
        if app.usesExternalTunnel {
            return L10n.t("connect.caption.external")
        }
        switch tunnel.status {
        case .connected: return L10n.t("connect.caption.connected")
        case .connecting, .reasserting: return L10n.t("connect.caption.connecting")
        case .disconnecting: return L10n.t("connect.caption.disconnecting")
        case .disconnected: return L10n.t("connect.caption.idle")
        }
    }

    private func handleOrbTap() {
        guard !app.isRegistering else { return }
        Haptics.impact(.medium)
        if app.usesExternalTunnel {
            Task {
                if await app.registerForExternalTunnel() {
                    showsWireGuardSheet = true
                }
            }
        } else {
            app.toggleConnection()
        }
    }

    // MARK: - Error

    private func errorCard(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(m3.onErrorContainer)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.t("connect.error.title"))
                    .font(M3Type.titleSmallEmphasized)
                    .foregroundStyle(m3.onErrorContainer)
                Text(text)
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onErrorContainer)
                    .fixedSize(horizontal: false, vertical: true)
                if tunnel.status == .disconnected && !app.isRegistering {
                    VStack(alignment: .leading, spacing: 8) {
                        M3Button(
                            title: L10n.t("common.retry"),
                            systemImage: "arrow.clockwise",
                            variant: .filled,
                            size: .small
                        ) {
                            Task { await app.connect() }
                        }
                        if app.hasRegistration {
                            M3Button(
                                title: L10n.t("export.share"),
                                systemImage: "square.and.arrow.up",
                                variant: .tonal,
                                size: .small
                            ) {
                                showsWireGuardSheet = true
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(m3.errorContainer, in: M3Shape.rounded(M3Shape.large))
        .padding(.top, 18)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Connected details

    @ViewBuilder
    private var connectedDetails: some View {
        VStack(spacing: 16) {
            statsCard
            connectionInfoCard
        }
        .padding(.top, 24)
    }

    private var statsCard: some View {
        let rx = app.stats.map { Formatting.bytes($0.rxBytes) } ?? "—"
        let tx = app.stats.map { Formatting.bytes($0.txBytes) } ?? "—"
        let uptime = app.stats.map { Formatting.duration($0.uptime) } ?? "00:00:00"
        return M3Card(variant: .elevated, padding: 16) {
            HStack(alignment: .top, spacing: 0) {
                StatTile(systemImage: "arrow.down.left", title: L10n.t("connect.stats.received"), value: rx)
                statDivider
                StatTile(systemImage: "arrow.up.right", title: L10n.t("connect.stats.sent"), value: tx)
                statDivider
                StatTile(systemImage: "timer", title: L10n.t("connect.stats.uptime"), value: uptime)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(m3.outlineVariant)
            .frame(width: 1, height: 56)
            .accessibilityHidden(true)
    }

    private var connectionInfoCard: some View {
        M3Card(variant: .elevated, padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(L10n.t("connect.info.title"))
                        .font(M3Type.titleMediumEmphasized)
                        .foregroundStyle(m3.onSurface)
                    Spacer(minLength: 8)
                    M3IconButton(
                        systemName: "arrow.clockwise",
                        accessibilityLabel: L10n.t("connect.info.refresh"),
                        variant: .tonal,
                        diameter: 40,
                        isEnabled: !app.isCheckingConnection,
                        showsProgress: app.isCheckingConnection
                    ) {
                        Task { await app.checkConnection() }
                    }
                }

                if let info = app.connectionInfo {
                    infoRow(
                        icon: "network",
                        title: L10n.t("connect.info.ip"),
                        value: info.ip,
                        valueColor: m3.onSurface
                    )
                    infoRow(
                        icon: "mappin.and.ellipse",
                        title: L10n.t("connect.info.location"),
                        value: locationText(info),
                        valueColor: m3.onSurface
                    )
                    infoRow(
                        icon: "lock.shield",
                        title: L10n.t("connect.info.warp"),
                        value: info.isWarpOn ? L10n.t("connect.info.warpOn") : L10n.t("connect.info.warpOff"),
                        valueColor: info.isWarpOn ? m3.primary : m3.error
                    )
                } else if let checkError = app.checkErrorText {
                    Text(checkError)
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.error)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 10) {
                        ExpressiveLoadingIndicator(color: m3.primary, size: 18)
                        Text(L10n.t("connect.info.checking"))
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.onSurfaceVariant)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }

    private func locationText(_ info: ConnectionInfo) -> String {
        let code = Formatting.coloName(info.location)
        let colo = Formatting.coloName(info.colo)
        var parts: [String] = []
        if !info.flag.isEmpty { parts.append(info.flag) }
        if !code.isEmpty { parts.append(code) }
        if !colo.isEmpty { parts.append("· \(colo)") }
        return parts.isEmpty ? "—" : parts.joined(separator: " ")
    }

    private func infoRow(icon: String, title: String, value: String, valueColor: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(m3.secondaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(m3.onSecondaryContainer)
            }
            .accessibilityHidden(true)
            Text(title)
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
            Spacer(minLength: 8)
            Text(value)
                .font(M3Type.numericSmall)
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - External WireGuard mode

    private var externalCard: some View {
        M3Card(variant: .elevated, padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(m3.tertiaryContainer)
                            .frame(width: 40, height: 40)
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(m3.onTertiaryContainer)
                    }
                    .accessibilityHidden(true)
                    Text(L10n.t("connect.external.title"))
                        .font(M3Type.titleMediumEmphasized)
                        .foregroundStyle(m3.onSurface)
                }
                Text(L10n.t("connect.external.body"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                M3Button(
                    title: L10n.t("connect.external.action"),
                    systemImage: "square.and.arrow.up",
                    variant: .filled,
                    size: .medium,
                    expand: true,
                    isLoading: app.isRegistering
                ) {
                    handleOrbTap()
                }
            }
        }
        .padding(.top, 12)
    }

    // MARK: - Idle tips

    private var tipsCard: some View {
        M3Card(variant: .elevated, padding: 20) {
            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.t("connect.tips.title"))
                    .font(M3Type.titleMediumEmphasized)
                    .foregroundStyle(m3.onSurface)
                tipRow(icon: "bolt.fill", title: L10n.t("connect.tips.protocol.title"), text: L10n.t("connect.tips.protocol.text"))
                tipRow(icon: "wand.and.stars", title: L10n.t("connect.tips.setup.title"), text: L10n.t("connect.tips.setup.text"))
                tipRow(icon: "lock.fill", title: L10n.t("connect.tips.keys.title"), text: L10n.t("connect.tips.keys.text"))
            }
        }
        .padding(.top, 12)
    }

    private func tipRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(m3.primaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(m3.onPrimaryContainer)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(M3Type.titleSmallEmphasized)
                    .foregroundStyle(m3.onSurface)
                Text(text)
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One metric inside the connected stats card.
private struct StatTile: View {
    let systemImage: String
    let title: String
    let value: String

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(m3.onSecondaryContainer)
                .frame(width: 32, height: 32)
                .background(m3.secondaryContainer, in: Circle())
                .accessibilityHidden(true)
            Text(value)
                .font(M3Type.numericMedium)
                .foregroundStyle(m3.onSurface)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(title)
                .font(M3Type.labelSmall)
                .foregroundStyle(m3.onSurfaceVariant)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}
