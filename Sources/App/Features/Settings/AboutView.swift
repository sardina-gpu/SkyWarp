import SwiftUI

/// About sheet: app identity, honest description, source links and legal notes.
struct AboutView: View {
    @Environment(\.m3) private var m3
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        M3SheetScaffold(
            title: L10n.t("about.title"),
            onClose: { dismiss() }
        ) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    heroCard
                    descriptionCard
                    linksSection
                    legalSection
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        M3Card(
            variant: .filled,
            cornerRadius: M3Shape.extraLarge,
            padding: 24,
            fill: m3.primaryContainer
        ) {
            VStack(spacing: 12) {
                WarpLogoMark(size: 72)
                    .accessibilityHidden(true)

                Text("SkyWarp")
                    .font(M3Type.headlineLargeEmphasized)
                    .foregroundStyle(m3.onPrimaryContainer)

                Text(L10n.t("about.tagline"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onPrimaryContainer)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    M3Chip(title: "v\(SettingsView.appVersion)", systemImage: "tag.fill", tone: .primary)
                    M3Chip(title: "MIT", systemImage: "scale.3d", tone: .neutral)
                    M3Chip(title: "iOS 17+", systemImage: "iphone", tone: .outline)
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Description

    private var descriptionCard: some View {
        M3Card(variant: .elevated, padding: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("about.description.title"))
                    .font(M3Type.titleMediumEmphasized)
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

    private var linksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            M3SectionHeader(title: L10n.t("about.links.title"))
            M3ListGroup {
                linkRow(
                    position: .first,
                    destination: AppLinks.repository,
                    systemImage: "chevron.left.forwardslash.chevron.right",
                    title: L10n.t("about.link.source.title"),
                    subtitle: L10n.t("about.link.source.subtitle")
                )
                linkRow(
                    position: .middle,
                    destination: AppLinks.issues,
                    systemImage: "ladybug",
                    title: L10n.t("about.link.issues.title"),
                    subtitle: L10n.t("about.link.issues.subtitle")
                )
                linkRow(
                    position: .middle,
                    destination: AppLinks.wireGuard,
                    systemImage: "lock.shield",
                    title: L10n.t("about.link.wireguard.title"),
                    subtitle: L10n.t("about.link.wireguard.subtitle")
                )
                linkRow(
                    position: .last,
                    destination: AppLinks.cloudflareWarp,
                    systemImage: "bolt.horizontal.circle",
                    title: L10n.t("about.link.cloudflare.title"),
                    subtitle: L10n.t("about.link.cloudflare.subtitle")
                )
            }
        }
    }

    private func linkRow(
        position: M3ListPosition,
        destination: URL,
        systemImage: String,
        title: String,
        subtitle: String
    ) -> some View {
        M3ListButton(position: position) {
            openURL(destination)
        } content: {
            M3InfoRow(
                systemImage: systemImage,
                title: title,
                subtitle: subtitle,
                showsChevron: true
            )
        }
    }

    // MARK: - Legal

    private var legalSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("about.legal.title"))
                .font(M3Type.titleSmallEmphasized)
                .foregroundStyle(m3.onSurface)
            Text(L10n.t("about.legal.body"))
                .font(M3Type.bodySmall)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: AppLinks.license) {
                HStack(spacing: 6) {
                    Text(L10n.t("about.legal.license"))
                        .font(M3Type.labelLargeEmphasized)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(m3.primary)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
    }
}
