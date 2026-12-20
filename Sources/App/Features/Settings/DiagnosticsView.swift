import SwiftUI
import UIKit

/// Diagnostics sheet: what Cloudflare sees (`/cdn-cgi/trace`), live tunnel counters
/// and the merged app + extension log.
struct DiagnosticsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var tunnel: TunnelManager
    @Environment(\.m3) private var m3
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        M3SheetScaffold(
            title: L10n.t("diagnostics.title"),
            subtitle: L10n.t("diagnostics.subtitle"),
            onClose: { dismiss() }
        ) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    traceSection
                    if let stats = app.stats {
                        statsSection(stats)
                    }
                    logsSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .task {
            await app.refreshLogs()
        }
    }

    // MARK: - Trace

    private var traceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                M3SectionHeader(
                    title: L10n.t("diagnostics.trace.title"),
                    subtitle: L10n.t("diagnostics.trace.subtitle")
                )
                M3IconButton(
                    systemName: "arrow.clockwise",
                    accessibilityLabel: L10n.t("diagnostics.trace.refresh"),
                    variant: .tonal,
                    diameter: 40,
                    isEnabled: !app.isCheckingConnection,
                    showsProgress: app.isCheckingConnection
                ) {
                    Task { await app.checkConnection() }
                }
            }

            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.large,
                padding: 16
            ) {
                if let info = app.connectionInfo {
                    VStack(spacing: 12) {
                        traceRow(title: L10n.t("diagnostics.trace.ip"), value: info.ip, color: m3.onSurface)
                        divider
                        traceRow(
                            title: L10n.t("diagnostics.trace.location"),
                            value: traceLocation(info),
                            color: m3.onSurface
                        )
                        divider
                        traceRow(
                            title: L10n.t("diagnostics.trace.warp"),
                            value: info.isWarpOn ? L10n.t("connect.info.warpOn") : L10n.t("connect.info.warpOff"),
                            color: info.isWarpOn ? m3.primary : m3.error
                        )
                        divider
                        traceRow(
                            title: L10n.t("diagnostics.trace.checked"),
                            value: Formatting.dateTime(info.checkedAt),
                            color: m3.onSurfaceVariant
                        )
                    }
                } else if let errorText = app.checkErrorText {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(errorText)
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.error)
                            .fixedSize(horizontal: false, vertical: true)
                        M3Button(
                            title: L10n.t("common.retry"),
                            systemImage: "arrow.clockwise",
                            variant: .tonal,
                            size: .small
                        ) {
                            Task { await app.checkConnection() }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: 10) {
                        ExpressiveLoadingIndicator(color: m3.primary, size: 18)
                        Text(L10n.t("diagnostics.trace.idle"))
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func traceLocation(_ info: ConnectionInfo) -> String {
        var parts: [String] = []
        if !info.flag.isEmpty { parts.append(info.flag) }
        let code = Formatting.coloName(info.location)
        if !code.isEmpty { parts.append(code) }
        let colo = Formatting.coloName(info.colo)
        if !colo.isEmpty { parts.append("· \(colo)") }
        return parts.isEmpty ? "—" : parts.joined(separator: " ")
    }

    private func traceRow(title: String, value: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(M3Type.bodySmall)
                .foregroundStyle(m3.onSurfaceVariant)
            Spacer(minLength: 8)
            Text(value)
                .font(M3Type.numericSmall)
                .foregroundStyle(color)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
    }

    private var divider: some View {
        Rectangle()
            .fill(m3.outlineVariant.opacity(0.45))
            .frame(height: 1)
            .accessibilityHidden(true)
    }

    // MARK: - Tunnel stats

    private func statsSection(_ stats: TunnelStats) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(
                title: L10n.t("diagnostics.stats.title"),
                subtitle: L10n.t("diagnostics.stats.subtitle")
            )
            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.large,
                padding: 16
            ) {
                VStack(spacing: 12) {
                    traceRow(title: L10n.t("diagnostics.stats.interface"), value: stats.interfaceName ?? "—", color: m3.onSurface)
                    divider
                    traceRow(title: L10n.t("diagnostics.stats.handshake"), value: handshakeText(stats.lastHandshake), color: m3.onSurface)
                    divider
                    traceRow(title: L10n.t("diagnostics.stats.uptime"), value: Formatting.duration(stats.uptime), color: m3.onSurface)
                    divider
                    traceRow(
                        title: L10n.t("diagnostics.stats.transfer"),
                        value: "↓ \(Formatting.bytes(stats.rxBytes))  ↑ \(Formatting.bytes(stats.txBytes))",
                        color: m3.onSurface
                    )
                }
            }
        }
    }

    private func handshakeText(_ date: Date?) -> String {
        guard let date else { return L10n.t("diagnostics.stats.handshake.none") }
        return Formatting.dateTime(date)
    }

    // MARK: - Logs

    private var logsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                M3SectionHeader(
                    title: L10n.t("diagnostics.logs.title"),
                    subtitle: L10n.t("diagnostics.logs.count", app.combinedLogs.count)
                )
                M3IconButton(
                    systemName: "doc.on.doc",
                    accessibilityLabel: L10n.t("diagnostics.logs.copy"),
                    variant: .tonal,
                    diameter: 40,
                    isEnabled: !app.combinedLogs.isEmpty
                ) {
                    copyLogs()
                }
                M3IconButton(
                    systemName: "arrow.clockwise",
                    accessibilityLabel: L10n.t("diagnostics.logs.refresh"),
                    variant: .tonal,
                    diameter: 40,
                    isEnabled: !app.isRefreshingLogs,
                    showsProgress: app.isRefreshingLogs
                ) {
                    Task { await app.refreshLogs() }
                }
                M3IconButton(
                    systemName: "trash",
                    accessibilityLabel: L10n.t("diagnostics.logs.clear"),
                    variant: .tonal,
                    diameter: 40,
                    isEnabled: !app.combinedLogs.isEmpty
                ) {
                    Task { await app.clearLogs() }
                }
            }

            if app.combinedLogs.isEmpty {
                M3EmptyState(
                    systemImage: "text.alignleft",
                    title: L10n.t("diagnostics.logs.empty.title"),
                    message: L10n.t("diagnostics.logs.empty.message")
                )
            } else {
                M3Card(
                    fill: m3.surfaceContainerLow,
                    border: m3.outlineVariant.opacity(0.35),
                    cornerRadius: M3Shape.large,
                    padding: 14
                ) {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(app.combinedLogs) { entry in
                            logRow(entry)
                        }
                    }
                }
            }
        }
    }

    private func logRow(_ entry: TunnelLogEntry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(Formatting.shortTime(entry.timestamp))
                .font(.system(.caption2, design: .monospaced, weight: .semibold))
                .foregroundStyle(m3.outline)
            Circle()
                .fill(entry.isError ? m3.error : m3.primary)
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(entry.message)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(entry.isError ? m3.error : m3.onSurface)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var plainLogText: String {
        app.combinedLogs.map { entry in
            let level = entry.isError ? "ERROR" : "INFO "
            return "\(Formatting.dateTime(entry.timestamp))  \(level)  \(entry.message)"
        }.joined(separator: "\n")
    }

    private func copyLogs() {
        let text = plainLogText
        guard !text.isEmpty else { return }
        UIPasteboard.general.string = text
        Haptics.selection()
        app.showNotice(.success, L10n.t("notice.logsCopied"))
    }
}
