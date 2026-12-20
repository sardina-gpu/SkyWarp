import SwiftUI

struct OnboardingPageContent {
    let icon: String
    let eyebrow: String
    let title: String
    let bodyText: String
    let highlights: [String]

    static var pages: [OnboardingPageContent] {
        [
            OnboardingPageContent(
                icon: "bolt.fill",
                eyebrow: L10n.t("onboarding.p1.eyebrow"),
                title: L10n.t("onboarding.p1.title"),
                bodyText: L10n.t("onboarding.p1.body"),
                highlights: [
                    L10n.t("onboarding.p1.b1"),
                    L10n.t("onboarding.p1.b2"),
                    L10n.t("onboarding.p1.b3")
                ]
            ),
            OnboardingPageContent(
                icon: "wand.and.stars",
                eyebrow: L10n.t("onboarding.p2.eyebrow"),
                title: L10n.t("onboarding.p2.title"),
                bodyText: L10n.t("onboarding.p2.body"),
                highlights: [
                    L10n.t("onboarding.p2.b1"),
                    L10n.t("onboarding.p2.b2"),
                    L10n.t("onboarding.p2.b3")
                ]
            ),
            OnboardingPageContent(
                icon: "lock.shield.fill",
                eyebrow: L10n.t("onboarding.p3.eyebrow"),
                title: L10n.t("onboarding.p3.title"),
                bodyText: L10n.t("onboarding.p3.body"),
                highlights: [
                    L10n.t("onboarding.p3.b1"),
                    L10n.t("onboarding.p3.b2"),
                    L10n.t("onboarding.p3.b3")
                ]
            )
        ]
    }
}

/// Three-step introduction shown on first launch. The final page is explicit about
/// what WARP does and does not protect against.
struct OnboardingView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var page = 0
    private let pages = OnboardingPageContent.pages

    private var pageCount: Int { pages.count }

    var body: some View {
        ZStack {
            backdrop
            VStack(spacing: 0) {
                topBar
                TabView(selection: $page) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, content in
                        OnboardingPageView(content: content)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                footer
            }
        }
    }

    private var backdrop: some View {
        ZStack {
            m3.surface
            RadialGradient(
                colors: [m3.primaryContainer.opacity(m3.isDarkScheme ? 0.55 : 0.85), .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 420
            )
            RadialGradient(
                colors: [m3.tertiaryContainer.opacity(m3.isDarkScheme ? 0.38 : 0.6), .clear],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            WarpLogoMark(size: 34)
            Text("SkyWarp")
                .font(M3Type.headlineSmall)
                .foregroundStyle(m3.onSurface)
            Spacer()
            if page < pageCount - 1 {
                Button {
                    finish()
                } label: {
                    Text(L10n.t("onboarding.skip"))
                        .font(M3Type.labelLarge)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    private var footer: some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? m3.primary : m3.outlineVariant)
                        .frame(width: index == page ? 30 : 8, height: 8)
                }
            }
            .animation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion), value: page)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(L10n.t("onboarding.pageA11y", page + 1, pageCount)))

            HStack(spacing: 12) {
                if page > 0 {
                    M3IconButton(
                        systemName: "arrow.left",
                        accessibilityLabel: L10n.t("onboarding.back"),
                        variant: .tonal,
                        diameter: 60
                    ) {
                        go(to: page - 1)
                    }
                }
                M3Button(
                    title: page == pageCount - 1 ? L10n.t("onboarding.start") : L10n.t("onboarding.next"),
                    systemImage: page == pageCount - 1 ? "checkmark" : "arrow.right",
                    variant: .filled,
                    size: .large,
                    expand: true
                ) {
                    if page == pageCount - 1 {
                        finish()
                    } else {
                        go(to: page + 1)
                    }
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func go(to index: Int) {
        Haptics.selection()
        withAnimation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion)) {
            page = min(max(index, 0), pageCount - 1)
        }
    }

    private func finish() {
        Haptics.impact(.medium)
        settings.hasCompletedOnboarding = true
    }
}

private struct OnboardingPageView: View {
    let content: OnboardingPageContent

    @Environment(\.m3) private var m3

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                OnboardingArtwork(icon: content.icon)
                    .padding(.top, 10)
                    .padding(.bottom, 26)

                VStack(alignment: .leading, spacing: 14) {
                    Text(content.eyebrow.uppercased())
                        .font(M3Type.labelMedium)
                        .tracking(1.0)
                        .foregroundStyle(m3.tertiary)

                    Text(content.title)
                        .font(M3Type.displaySmall)
                        .foregroundStyle(m3.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    Text(content.bodyText)
                        .font(M3Type.bodyLarge)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(content.highlights, id: \.self) { item in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(m3.primary)
                                    .accessibilityHidden(true)
                                Text(item)
                                    .font(M3Type.bodyMedium)
                                    .foregroundStyle(m3.onSurface)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }
}

private struct OnboardingArtwork: View {
    let icon: String

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(m3.primaryContainer.opacity(0.75))
                .frame(width: 220, height: 220)
                .blur(radius: 38)

            SealShape(lobes: 10, amplitude: 0.06)
                .stroke(m3.outlineVariant.opacity(0.7), lineWidth: 1.5)
                .frame(width: 228, height: 228)
                .rotationEffect(.degrees(12))

            SealShape(lobes: 10, amplitude: 0.07)
                .fill(
                    LinearGradient(
                        colors: m3.orbConnectedGradient,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 176, height: 176)
                .rotationEffect(.degrees(floating ? 8 : -6))
                .shadow(color: Color(hex: 0x0043D6, opacity: 0.28), radius: 26, x: 0, y: 14)
                .animation(
                    reduceMotion ? nil : .easeInOut(duration: 3.2).repeatForever(autoreverses: true),
                    value: floating
                )

            Image(systemName: icon)
                .font(.system(size: 62, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 5)
        }
        .frame(height: 236)
        .accessibilityHidden(true)
        .onAppear {
            if !reduceMotion {
                floating = true
            }
        }
    }
}
