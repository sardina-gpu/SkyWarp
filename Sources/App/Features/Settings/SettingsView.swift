import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.m3) private var m3
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.openURL) private var openURL

    @State private var showEndpointPicker = false
    @State private var showDiagnostics = false
    @State private var showExport = false
    @State private var showAbout = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    appearanceSection
                    connectionSection
                    toolsSection
                    aboutSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, bottomInset)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .background {
                AuroraBackdrop(top: m3.primaryContainer, bottom: m3.secondaryContainer)
            }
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

    private var bottomInset: CGFloat {
        horizontalSizeClass == .regular ? 36 : 118
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.t("settings.eyebrow").uppercased())
                .font(M3Type.labelMedium)
                .tracking(1.0)
                .foregroundStyle(m3.tertiary)
            Text(L10n.t("settings.title"))
                .font(M3Type.displaySmall)
                .foregroundStyle(m3.onSurface)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.t("settings.subtitle"))
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Appearance

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(
                title: L10n.t("settings.appearance.title"),
                subtitle: L10n.t("settings.appearance.subtitle")
            )
            M3SegmentedControl(
                options: AppAppearance.allCases.map { M3SegmentOption(value: $0, title: $0.title) },
                selection: $settings.appearance
            )
            .accessibilityLabel(Text(L10n.t("settings.appearance.title")))
        }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(
                title: L10n.t("settings.connection.title"),
                subtitle: L10n.t("settings.connection.subtitle")
            )
            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.extraLarge,
                padding: 8
            ) {
                VStack(spacing: 0) {
                    Button {
                        showEndpointPicker = true
                    } label: {
                        M3InfoRow(
                            systemImage: "globe",
                            title: L10n.t("settings.endpoint.title"),
                            subtitle: L10n.t("settings.endpoint.current", app.resolvedEndpoint),
                            value: endpointValue,
                            showsChevron: true
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(RowPressStyle())

                    sectionDivider

                    ipv6Row
                }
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
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(m3.secondaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: "network")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(m3.onSecondaryContainer)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("settings.ipv6.title"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                Text(L10n.t("settings.ipv6.subtitle"))
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.outline)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            M3Switch(isOn: $settings.ipv6Enabled, accessibilityLabel: L10n.t("settings.ipv6.title"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
    }

    private var sectionDivider: some View {
        Rectangle()
            .fill(m3.outlineVariant.opacity(0.45))
            .frame(height: 1)
            .padding(.horizontal, 14)
    }

    // MARK: - Tools

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(
                title: L10n.t("settings.tools.title"),
                subtitle: L10n.t("settings.tools.subtitle")
            )
            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.extraLarge,
                padding: 8
            ) {
                VStack(spacing: 0) {
                    Button {
                        showDiagnostics = true
                    } label: {
                        M3InfoRow(
                            systemImage: "stethoscope",
                            title: L10n.t("settings.diagnostics.title"),
                            subtitle: L10n.t("settings.diagnostics.subtitle"),
                            showsChevron: true
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(RowPressStyle())

                    sectionDivider

                    Button {
                        showExport = true
                    } label: {
                        M3InfoRow(
                            systemImage: "square.and.arrow.up",
                            title: L10n.t("settings.export.title"),
                            subtitle: app.hasRegistration
                                ? L10n.t("settings.export.subtitle")
                                : L10n.t("settings.export.subtitle.locked"),
                            showsChevron: true
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(title: L10n.t("settings.about.section"))
            M3Card(
                fill: m3.surfaceContainerLow,
                border: m3.outlineVariant.opacity(0.35),
                cornerRadius: M3Shape.extraLarge,
                padding: 8
            ) {
                VStack(spacing: 0) {
                    Button {
                        showAbout = true
                    } label: {
                        M3InfoRow(
                            systemImage: "info.circle",
                            title: L10n.t("settings.about.title"),
                            subtitle: L10n.t("settings.about.subtitle"),
                            value: Self.appVersion,
                            showsChevron: true
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(RowPressStyle())

                    sectionDivider

                    Button {
                        openURL(AppLinks.repository)
                    } label: {
                        M3InfoRow(
                            systemImage: "chevron.left.forwardslash.chevron.right",
                            title: L10n.t("settings.source.title"),
                            subtitle: L10n.t("settings.source.subtitle"),
                            showsChevron: true
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(RowPressStyle())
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
