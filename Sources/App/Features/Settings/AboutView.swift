import SwiftUI

/// About sheet: app identity, honest description, source links and legal notes.
struct AboutView: View {
    @Environment(\.m3) private var m3
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        M3SheetScaffold(
            title: L10n.t("about.title"),
            onClose: { dismiss() }
        ) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    heroCard
                    descriptionCard
                    linksCard
                    legalCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        VStack(spacing: 12) {
            WarpLogoMark(size: 76)
                .accessibilityHidden(true)

            Text("SkyWarp")
                .font(M3Type.displaySmall)
                .foregroundStyle(m3.onSurface)

            Text(L10n.t("about.tagline"))
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                M3Chip(title: "v\(SettingsView.appVersion)", systemImage: "tag.fill", tone: .primary)
                M3Chip(title: "MIT", systemImage: "scale.3d", tone: .neutral)
                M3Chip(title: "iOS 17+", systemImage: "iphone", tone: .outline)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    m3.primaryContainer.opacity(m3.isDarkScheme ? 0.5 : 0.7),
                    m3.tertiaryContainer.opacity(m3.isDarkScheme ? 0.35 : 0.5)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: M3Shape.rounded(M3Shape.extraLarge)
        )
    }

    // MARK: - Description

    private var descriptionCard: some View {
        M3Card(
            fill: m3.surfaceContainerLow,
            border: m3.outlineVariant.opacity(0.35),
            cornerRadius: M3Shape.large,
            padding: 18
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("about.description.title"))
                    .font(M3Type.titleMedium)
                    .foregroundStyle(m3.onSurface)
                Text(L10n.t("about.description.body"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.t("about.description.privacy"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Links

    private var linksCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(title: L10n.t("about.links.title"))
            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.extraLarge,
                padding: 8
            ) {
                VStack(spacing: 0) {
                    linkRow(
                        destination: AppLinks.repository,
                        systemImage: "chevron.left.forwardslash.chevron.right",
                        title: L10n.t("about.link.source.title"),
                        subtitle: L10n.t("about.link.source.subtitle")
                    )
                    rowDivider
                    linkRow(
                        destination: AppLinks.issues,
                        systemImage: "ladybug",
                        title: L10n.t("about.link.issues.title"),
                        subtitle: L10n.t("about.link.issues.subtitle")
                    )
                    rowDivider
                    linkRow(
                        destination: AppLinks.wireGuard,
                        systemImage: "lock.shield",
                        title: L10n.t("about.link.wireguard.title"),
                        subtitle: L10n.t("about.link.wireguard.subtitle")
                    )
                    rowDivider
                    linkRow(
                        destination: AppLinks.cloudflareWarp,
                        systemImage: "bolt.horizontal.circle",
                        title: L10n.t("about.link.cloudflare.title"),
                        subtitle: L10n.t("about.link.cloudflare.subtitle")
                    )
                }
            }
        }
    }

    private func linkRow(destination: URL, systemImage: String, title: String, subtitle: String) -> some View {
        Link(destination: destination) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(m3.secondaryContainer)
                        .frame(width: 40, height: 40)
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(m3.onSecondaryContainer)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(M3Type.bodyMedium)
                        .foregroundStyle(m3.onSurface)
                    Text(subtitle)
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.outline)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)

                Spacer(minLength: 8)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(m3.outline)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(m3.outlineVariant.opacity(0.45))
            .frame(height: 1)
            .padding(.horizontal, 14)
            .accessibilityHidden(true)
    }

    // MARK: - Legal

    private var legalCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("about.legal.title"))
                .font(M3Type.titleSmall)
                .foregroundStyle(m3.onSurface)
            Text(L10n.t("about.legal.body"))
                .font(M3Type.bodySmall)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: AppLinks.license) {
                HStack(spacing: 6) {
                    Text(L10n.t("about.legal.license"))
                        .font(M3Type.labelMedium)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(m3.primary)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
    }
}
