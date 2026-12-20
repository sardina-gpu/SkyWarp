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
            m3.surface.ignoresSafeArea()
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

    private var topBar: some View {
        HStack(spacing: 12) {
            WarpLogoMark(size: 36)
            Text("SkyWarp")
                .font(M3Type.titleLargeEmphasized)
                .foregroundStyle(m3.onSurface)
            Spacer()
            if page < pageCount - 1 {
                Button {
                    finish()
                } label: {
                    Text(L10n.t("onboarding.skip"))
                        .font(M3Type.labelLargeEmphasized)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    private var footer: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? m3.primary : m3.outlineVariant)
                        .frame(width: index == page ? 28 : 8, height: 8)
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
                        diameter: 56
                    ) {
                        go(to: page - 1)
                    }
                }
                M3Button(
                    title: page == pageCount - 1 ? L10n.t("onboarding.start") : L10n.t("onboarding.next"),
                    systemImage: page == pageCount - 1 ? "checkmark" : "arrow.right",
                    variant: .filled,
                    size: .medium,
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
                    .padding(.top, 12)
                    .padding(.bottom, 28)

                VStack(alignment: .leading, spacing: 12) {
                    Text(content.eyebrow)
                        .font(M3Type.labelLargeEmphasized)
                        .foregroundStyle(m3.tertiary)

                    Text(content.title)
                        .font(M3Type.headlineLargeEmphasized)
                        .foregroundStyle(m3.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    Text(content.bodyText)
                        .font(M3Type.bodyLarge)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(content.highlights, id: \.self) { item in
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(m3.primaryContainer)
                                        .frame(width: 24, height: 24)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .heavy))
                                        .foregroundStyle(m3.onPrimaryContainer)
                                }
                                .accessibilityHidden(true)
                                Text(item)
                                    .font(M3Type.bodyMedium)
                                    .foregroundStyle(m3.onSurface)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.top, 8)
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

/// Flat onboarding artwork: an outer morphing expressive shape (`softBurst` →
/// `cookie` → `sunny` → `softBurst`) in `primaryContainer` behind a static
/// `cookie` disk in `primary` with the page icon. No blur, gradients or shadows.
private struct OnboardingArtwork: View {
    let icon: String

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var morphing = false

    private let kinds: [M3ShapeKind] = [.softBurst, .cookie, .sunny, .softBurst]

    var body: some View {
        ZStack {
            M3ExpressiveShape(kinds: kinds, progress: morphing && !reduceMotion ? Double(kinds.count - 1) : 0)
                .fill(m3.primaryContainer)
                .frame(width: 232, height: 232)
                .animation(
                    reduceMotion ? nil : .linear(duration: 6).repeatForever(autoreverses: false),
                    value: morphing
                )

            M3ExpressiveShape(.cookie)
                .fill(m3.primary)
                .frame(width: 148, height: 148)

            Image(systemName: icon)
                .font(.system(size: 56, weight: .heavy))
                .foregroundStyle(m3.onPrimary)
        }
        .frame(height: 236)
        .accessibilityHidden(true)
        .onAppear { syncMotion() }
        .onChange(of: reduceMotion) { _, _ in syncMotion() }
    }

    private func syncMotion() {
        morphing = !reduceMotion
    }
}
