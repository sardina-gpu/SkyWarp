import SwiftUI

/// Sheet for choosing the WireGuard ingress endpoint. `automatic` uses the host
/// returned by the WARP registration API; the other rows are well-known Cloudflare
/// anycast edges on UDP 2408.
struct EndpointPickerView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var tunnel: TunnelManager
    @Environment(\.m3) private var m3
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        M3SheetScaffold(
            title: L10n.t("endpoint.title"),
            subtitle: L10n.t("endpoint.subtitle"),
            onClose: { dismiss() }
        ) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    currentCard

                    VStack(spacing: 10) {
                        ForEach(WarpEndpointCatalog.presets) { preset in
                            M3SelectRow(
                                title: title(for: preset),
                                subtitle: subtitle(for: preset),
                                isSelected: settings.selectedEndpointId == preset.id
                            ) {
                                select(preset)
                            }
                        }
                    }

                    Text(L10n.t("endpoint.footer"))
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Current endpoint

    private var currentCard: some View {
        M3Card(
            fill: m3.primaryContainer.opacity(m3.isDarkScheme ? 0.45 : 0.6),
            border: m3.primary.opacity(0.25),
            cornerRadius: M3Shape.large,
            padding: 16
        ) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 13, weight: .bold))
                        .accessibilityHidden(true)
                    Text(L10n.t("endpoint.current.label").uppercased())
                        .font(M3Type.labelSmall)
                        .tracking(0.7)
                }
                .foregroundStyle(m3.onPrimaryContainer)

                Text(app.resolvedEndpoint)
                    .font(M3Type.numericMedium)
                    .foregroundStyle(m3.onPrimaryContainer)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .textSelection(.enabled)

                if let host = app.profile?.endpointHost, !host.isEmpty {
                    Text(L10n.t("endpoint.apiHost", WarpEndpointCatalog.normalizedHostPort(host)))
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.onPrimaryContainer.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Rows

    private func title(for preset: WarpEndpointPreset) -> String {
        if preset.id == WarpEndpointCatalog.automaticId {
            return L10n.t("endpoint.auto.name")
        }
        return preset.address ?? preset.id
    }

    private func subtitle(for preset: WarpEndpointPreset) -> String {
        if preset.id == WarpEndpointCatalog.automaticId {
            if let host = app.profile?.endpointHost, !host.isEmpty {
                return L10n.t("endpoint.auto.subtitleWithHost", WarpEndpointCatalog.normalizedHostPort(host))
            }
            return L10n.t("endpoint.auto.subtitle")
        }
        return L10n.t("endpoint.preset.subtitle")
    }

    private func select(_ preset: WarpEndpointPreset) {
        settings.selectedEndpointId = preset.id
        Haptics.selection()
        let isActive = tunnel.status == .connected || tunnel.status == .connecting || tunnel.status == .reasserting
        if isActive {
            app.showNotice(.info, L10n.t("endpoint.notice.reconnect"))
        }
        dismiss()
    }
}
