import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.m3) private var m3
    @Environment(\.openURL) private var openURL

    @State private var showEndpointPicker = false
    @State private var showDiagnostics = false
    @State private var showExport = false
    @State private var showAbout = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    appearanceSection
                    connectionSection
                    toolsSection
                    aboutSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .background(m3.surface)
        }
        .sheet(isPresented: $showEndpointPicker) {
            EndpointPickerView()
                .environmentObject(app)
                .environmentObject(app.tunnel)
                .environmentObject(settings)
                .environment(\.m3, m3)
        }
        .sheet(isPresented: $showDiagnostics) {
            DiagnosticsView()
                .environmentObject(app)
                .environmentObject(app.tunnel)
                .environmentObject(settings)
                .environment(\.m3, m3)
        }
        .sheet(isPresented: $showExport) {
            ExportConfigView()
                .environmentObject(app)
                .environmentObject(settings)
                .environment(\.m3, m3)
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
                .environment(\.m3, m3)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.t("settings.eyebrow"))
                .font(M3Type.labelLargeEmphasized)
                .foregroundStyle(m3.tertiary)
            Text(L10n.t("settings.title"))
                .font(M3Type.displaySmall)
                .foregroundStyle(m3.onSurface)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.t("settings.subtitle"))
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Appearance

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            M3SectionHeader(
                title: L10n.t("settings.appearance.title"),
                subtitle: L10n.t("settings.appearance.subtitle")
            )
            M3ConnectedButtonGroup(
                options: AppAppearance.allCases.map { M3ConnectedOption(value: $0, title: $0.title) },
                selection: $settings.appearance
            )
            .accessibilityLabel(Text(L10n.t("settings.appearance.title")))
        }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            M3SectionHeader(
                title: L10n.t("settings.connection.title"),
                subtitle: L10n.t("settings.connection.subtitle")
            )
            M3ListGroup {
                M3ListButton(position: .first) {
                    showEndpointPicker = true
                } content: {
                    M3InfoRow(
                        systemImage: "globe",
                        title: L10n.t("settings.endpoint.title"),
                        subtitle: L10n.t("settings.endpoint.current", app.resolvedEndpoint),
                        value: endpointValue,
                        showsChevron: true
                    )
                }

                ipv6Row
                    .m3ListRowSurface(.last)
            }
        }
    }

    private var endpointValue: String {
        let preset = WarpEndpointCatalog.preset(for: settings.selectedEndpointId)
        if preset.id == WarpEndpointCatalog.automaticId {
            return L10n.t("endpoint.auto.name")
        }
        return preset.address ?? preset.id
    }

    private var ipv6Row: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(m3.secondaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: "network")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(m3.onSecondaryContainer)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("settings.ipv6.title"))
                    .font(M3Type.bodyLarge)
                    .foregroundStyle(m3.onSurface)
                Text(L10n.t("settings.ipv6.subtitle"))
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            M3Switch(isOn: $settings.ipv6Enabled, accessibilityLabel: L10n.t("settings.ipv6.title"))
        }
    }

    // MARK: - Tools

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            M3SectionHeader(
                title: L10n.t("settings.tools.title"),
                subtitle: L10n.t("settings.tools.subtitle")
            )
            M3ListGroup {
                M3ListButton(position: .first) {
                    showDiagnostics = true
                } content: {
                    M3InfoRow(
                        systemImage: "stethoscope",
                        title: L10n.t("settings.diagnostics.title"),
                        subtitle: L10n.t("settings.diagnostics.subtitle"),
                        showsChevron: true
                    )
                }

                M3ListButton(position: .last) {
                    showExport = true
                } content: {
                    M3InfoRow(
                        systemImage: "square.and.arrow.up",
                        title: L10n.t("settings.export.title"),
                        subtitle: app.hasRegistration
                            ? L10n.t("settings.export.subtitle")
                            : L10n.t("settings.export.subtitle.locked"),
                        showsChevron: true
                    )
                }
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            M3SectionHeader(title: L10n.t("settings.about.section"))
            M3ListGroup {
                M3ListButton(position: .first) {
                    showAbout = true
                } content: {
                    M3InfoRow(
                        systemImage: "info.circle",
                        title: L10n.t("settings.about.title"),
                        subtitle: L10n.t("settings.about.subtitle"),
                        value: Self.appVersion,
                        showsChevron: true
                    )
                }

                M3ListButton(position: .last) {
                    openURL(AppLinks.repository)
                } content: {
                    M3InfoRow(
                        systemImage: "chevron.left.forwardslash.chevron.right",
                        title: L10n.t("settings.source.title"),
                        subtitle: L10n.t("settings.source.subtitle"),
                        showsChevron: true
                    )
                }
            }

            Text(L10n.t("settings.disclaimer"))
                .font(M3Type.bodySmall)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
    }

    static var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
