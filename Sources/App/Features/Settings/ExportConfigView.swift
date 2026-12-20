import SwiftUI
import UIKit

/// Shows the generated `wg-quick` configuration for the current registration and
/// lets the user copy or share it. The text embeds the WireGuard private key, so the
/// screen warns about it before exposing anything.
struct ExportConfigView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.m3) private var m3
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var shareURL: URL?

    var body: some View {
        M3SheetScaffold(
            title: L10n.t("export.title"),
            subtitle: L10n.t("export.subtitle"),
            onClose: { dismiss() }
        ) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    warningCard

                    if let configuration = app.wgQuickConfiguration {
                        configCard(configuration)
                        actions
                        Text(L10n.t("export.footer"))
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 4)
                    } else {
                        M3EmptyState(
                            systemImage: "doc.badge.plus",
                            title: L10n.t("export.empty.title"),
                            message: L10n.t("export.empty.message")
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            shareURL = app.writeWGQuickConfigurationFile()
        }
        .onChange(of: app.wgQuickConfiguration) { _, _ in
            shareURL = app.writeWGQuickConfigurationFile()
        }
    }

    // MARK: - Sections

    private var warningCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(m3.onErrorContainer)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("export.warning.title"))
                    .font(M3Type.titleSmallEmphasized)
                    .foregroundStyle(m3.onErrorContainer)
                Text(L10n.t("export.warning.body"))
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onErrorContainer)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(m3.errorContainer, in: M3Shape.rounded(M3Shape.large))
        .accessibilityElement(children: .combine)
    }

    private func configCard(_ configuration: String) -> some View {
        M3Card(variant: .filled, cornerRadius: M3Shape.large, padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .accessibilityHidden(true)
                    Text("wg-quick")
                        .font(M3Type.labelLargeEmphasized)
                }
                .foregroundStyle(m3.onSurfaceVariant)

                Text(configuration)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(m3.onSurface)
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 12) {
            if let shareURL {
                ShareLink(item: shareURL) {
                    HStack(spacing: M3ButtonSize.large.iconSpacing) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: M3ButtonSize.large.iconSize, weight: .semibold))
                            .accessibilityHidden(true)
                        Text(L10n.t("export.share"))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .buttonStyle(
                    M3ButtonStyle(
                        variant: .filled,
                        size: .large,
                        palette: m3,
                        isEnabled: true,
                        expand: true,
                        reduceMotion: reduceMotion
                    )
                )
                .accessibilityHint(Text(L10n.t("export.share.hint")))
            }

            M3Button(
                title: L10n.t("export.copy"),
                systemImage: "doc.on.doc",
                variant: .tonal,
                size: .medium,
                expand: true
            ) {
                copy(app.wgQuickConfiguration ?? "")
            }
        }
    }

    private func copy(_ configuration: String) {
        UIPasteboard.general.string = configuration
        Haptics.selection()
        app.showNotice(.success, L10n.t("notice.configCopied"))
    }
}
