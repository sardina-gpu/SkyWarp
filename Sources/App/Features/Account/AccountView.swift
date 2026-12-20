import SwiftUI

struct AccountView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.m3) private var m3
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var nameDraft = ""
    @State private var licenseDraft = ""

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    if let profile = app.profile {
                        registrationCard(profile)
                        deviceNameCard(profile)
                        licenseCard(profile)
                        dangerZone
                    } else {
                        emptyCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, bottomInset)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .background {
                AuroraBackdrop(top: m3.tertiaryContainer, bottom: m3.primaryContainer)
            }
        }
        .onAppear { syncDraft() }
        .onChange(of: app.profile?.deviceName) { _, _ in syncDraft() }
    }

    private var bottomInset: CGFloat {
        horizontalSizeClass == .regular ? 36 : 118
    }

    private func syncDraft() {
        nameDraft = app.profile?.deviceName ?? ""
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.t("account.eyebrow").uppercased())
                .font(M3Type.labelMedium)
                .tracking(1.0)
                .foregroundStyle(m3.tertiary)
            Text(L10n.t("account.title"))
                .font(M3Type.displaySmall)
                .foregroundStyle(m3.onSurface)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.t("account.subtitle"))
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Registration card

    private func registrationCard(_ profile: WarpProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    SealShape(lobes: 8, amplitude: 0.07)
                        .fill(
                            LinearGradient(
                                colors: m3.orbConnectedGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 58, height: 58)
                    Image(systemName: profile.isPremium ? "sparkles" : "shield.lefthalf.filled")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(profile.deviceName)
                        .font(M3Type.titleLarge)
                        .foregroundStyle(m3.onSurface)
                        .lineLimit(2)
                    Text(L10n.t("account.device.id", profile.shortRegistrationId))
                        .font(M3Type.numericSmall)
                        .foregroundStyle(m3.onSurfaceVariant)
                }

                Spacer(minLength: 6)

                M3Chip(
                    title: profile.isPremium ? "WARP+" : L10n.t("account.tier.free"),
                    systemImage: profile.isPremium ? "sparkles" : "shield",
                    tone: profile.isPremium ? .tertiary : .neutral
                )
            }

            Rectangle()
                .fill(m3.outlineVariant.opacity(0.5))
                .frame(height: 1)

            HStack(alignment: .top, spacing: 12) {
                factColumn(icon: "calendar", title: L10n.t("account.fact.created"), value: Formatting.dateTime(profile.createdAt))
                factColumn(icon: "number", title: L10n.t("account.fact.address"), value: profile.addressV4)
            }

            if profile.isPremium && (profile.quota ?? 0) > 0 {
                usageMeter(profile)
            }

            M3Button(
                title: L10n.t("account.refresh"),
                systemImage: "arrow.clockwise",
                variant: .tonal,
                size: .small,
                isLoading: app.isRefreshingAccount
            ) {
                Task { await app.refreshAccount() }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [m3.surfaceContainerHigh, m3.surfaceContainerLow],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: M3Shape.rounded(M3Shape.extraLarge)
        )
        .overlay {
            M3Shape.rounded(M3Shape.extraLarge)
                .strokeBorder(m3.outlineVariant.opacity(0.45), lineWidth: 1)
        }
    }

    private func factColumn(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .accessibilityHidden(true)
                Text(title.uppercased())
                    .font(M3Type.labelSmall)
                    .tracking(0.6)
            }
            .foregroundStyle(m3.onSurfaceVariant)
            Text(value)
                .font(M3Type.numericSmall)
                .foregroundStyle(m3.onSurface)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func usageMeter(_ profile: WarpProfile) -> some View {
        let quota = max(profile.quota ?? 0, 1)
        let usage = max(profile.usage ?? 0, 0)
        let fraction = min(max(usage / quota, 0), 1)
        let usageText = Formatting.bytes(UInt64(usage))
        let quotaText = Formatting.bytes(UInt64(quota))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("account.usage.title"))
                    .font(M3Type.labelMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                Spacer()
                Text(L10n.t("account.usage.value", usageText, quotaText))
                    .font(M3Type.numericSmall)
                    .foregroundStyle(m3.onSurface)
            }
            M3LinearProgress(fraction: fraction)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Device name

    private func deviceNameCard(_ profile: WarpProfile) -> some View {
        M3Card(
            fill: m3.surfaceContainerLow,
            border: m3.outlineVariant.opacity(0.35),
            cornerRadius: M3Shape.extraLarge,
            padding: 18
        ) {
            VStack(alignment: .leading, spacing: 14) {
                M3SectionHeader(title: L10n.t("account.name.title"), subtitle: L10n.t("account.name.subtitle"))
                M3TextField(
                    placeholder: L10n.t("account.name.placeholder"),
                    text: $nameDraft,
                    systemImage: "pencil",
                    autocapitalization: .words,
                    disablesAutocorrection: true,
                    submitLabel: .done,
                    showsClearButton: !app.isSavingName,
                    isEnabled: !app.isSavingName,
                    onSubmit: { Task { await saveName() } }
                )
                M3Button(
                    title: L10n.t("account.name.save"),
                    systemImage: "checkmark",
                    variant: .filled,
                    size: .medium,
                    expand: true,
                    isLoading: app.isSavingName,
                    isEnabled: canSaveName(profile)
                ) {
                    Task { await saveName() }
                }
            }
        }
    }

    private func canSaveName(_ profile: WarpProfile) -> Bool {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != profile.deviceName && !app.isSavingName
    }

    private func saveName() async {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let saved = await app.saveDeviceName(trimmed)
        if saved {
            nameDraft = app.profile?.deviceName ?? trimmed
        }
    }

    // MARK: - License

    private func licenseCard(_ profile: WarpProfile) -> some View {
        M3Card(
            fill: m3.surfaceContainerLow,
            border: m3.outlineVariant.opacity(0.35),
            cornerRadius: M3Shape.extraLarge,
            padding: 18
        ) {
            VStack(alignment: .leading, spacing: 14) {
                M3SectionHeader(
                    title: L10n.t("account.license.title"),
                    subtitle: profile.isPremium
                        ? L10n.t("account.license.subtitle.premium")
                        : L10n.t("account.license.subtitle.free")
                )

                if profile.isPremium {
                    premiumBadge(profile)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        M3TextField(
                            placeholder: L10n.t("account.license.placeholder"),
                            text: $licenseDraft,
                            systemImage: "key.fill",
                            autocapitalization: .never,
                            disablesAutocorrection: true,
                            submitLabel: .done,
                            showsClearButton: !app.isApplyingLicense,
                            isEnabled: !app.isApplyingLicense,
                            onSubmit: { Task { await applyLicense() } }
                        )
                        M3Button(
                            title: L10n.t("account.license.apply"),
                            systemImage: "sparkles",
                            variant: .filled,
                            size: .medium,
                            expand: true,
                            isLoading: app.isApplyingLicense,
                            isEnabled: !licenseDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ) {
                            Task { await applyLicense() }
                        }
                    }
                }

                Text(L10n.t("account.license.hint"))
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func premiumBadge(_ profile: WarpProfile) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(m3.onTertiaryContainer)
                .frame(width: 44, height: 44)
                .background(m3.tertiaryContainer, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("account.license.active"))
                    .font(M3Type.titleSmall)
                    .foregroundStyle(m3.onSurface)
                if let license = profile.license, !license.isEmpty {
                    Text(Formatting.maskedLicense(license))
                        .font(M3Type.numericSmall)
                        .foregroundStyle(m3.onSurfaceVariant)
                }
            }

            Spacer(minLength: 0)

            M3Chip(title: "WARP+", systemImage: "checkmark.seal.fill", tone: .tertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            m3.tertiaryContainer.opacity(m3.isDarkScheme ? 0.35 : 0.45),
            in: M3Shape.rounded(M3Shape.large)
        )
        .accessibilityElement(children: .combine)
    }

    private func applyLicense() async {
        await app.applyLicense(licenseDraft)
        if app.profile?.isPremium == true {
            licenseDraft = ""
        }
    }

    // MARK: - Empty state

    private var emptyCard: some View {
        M3Card(
            fill: m3.surfaceContainerLow,
            border: m3.outlineVariant.opacity(0.35),
            cornerRadius: M3Shape.extraLarge,
            padding: 22
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: "person.crop.circle.badge.plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(m3.onSecondaryContainer)
                    .frame(width: 52, height: 52)
                    .background(m3.secondaryContainer, in: Circle())
                    .accessibilityHidden(true)

                Text(L10n.t("account.empty.title"))
                    .font(M3Type.headlineSmall)
                    .foregroundStyle(m3.onSurface)

                Text(L10n.t("account.empty.body"))
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                M3Button(
                    title: L10n.t("account.empty.action"),
                    systemImage: "plus",
                    variant: .filled,
                    size: .medium,
                    isLoading: app.isRegistering
                ) {
                    Task { await app.registerFromAccount() }
                }
            }
        }
    }

    // MARK: - Danger zone

    private var dangerZone: some View {
        VStack(alignment: .leading, spacing: 10) {
            M3SectionHeader(title: L10n.t("account.danger.title"), subtitle: L10n.t("account.danger.subtitle"))
            M3Button(
                title: L10n.t("account.danger.action"),
                systemImage: "arrow.counterclockwise",
                variant: .destructive,
                size: .medium,
                expand: true
            ) {
                app.requestResetDevice()
            }
        }
        .padding(.top, 4)
    }
}
