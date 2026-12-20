import SwiftUI

/// Root of the UI: resolves the Material 3 scheme, switches between onboarding and
/// the main shell, and hosts global overlays (snackbar, dialogs).
struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var tunnel: TunnelManager
    @EnvironmentObject private var settings: AppSettings

    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var palette: M3Colors {
        switch settings.appearance {
        case .light:
            return .light
        case .dark:
            return .dark
        case .system:
            return systemColorScheme == .dark ? .dark : .light
        }
    }

    private var usesRail: Bool { horizontalSizeClass == .regular }

    var body: some View {
        ZStack {
            palette.surface.ignoresSafeArea()

            if settings.hasCompletedOnboarding {
                mainShell
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(onboardingTransition)
            }
        }
        .preferredColorScheme(settings.appearance.colorScheme)
        .animation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion), value: settings.hasCompletedOnboarding)
        .animation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion), value: app.notice)
        .animation(m3Motion(M3Motion.spatialFast, reduceMotion: reduceMotion), value: app.activeDialog)
        .overlay(alignment: .bottom) { snackbarOverlay }
        .overlay { dialogOverlay }
        .task { await app.bootstrap() }
        .environment(\.m3, palette)
    }

    private var onboardingTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .opacity.combined(with: .scale(scale: 0.98))
    }

    private var dialogTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .opacity.combined(with: .scale(scale: 0.96))
    }

    // MARK: - Main shell

    @ViewBuilder
    private var mainShell: some View {
        if usesRail {
            HStack(spacing: 0) {
                M3NavigationRail(selection: $app.selectedTab)
                tabContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    M3BottomBar(selection: $app.selectedTab)
                }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch app.selectedTab {
        case .connect:
            ConnectView()
        case .account:
            AccountView()
        case .settings:
            SettingsView()
        }
    }

    // MARK: - Snackbar

    @ViewBuilder
    private var snackbarOverlay: some View {
        if let notice = app.notice {
            M3Snackbar(notice: notice) {
                app.dismissNotice()
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 16)
            .padding(.bottom, snackbarBottomPadding)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
            .zIndex(10)
        }
    }

    private var snackbarBottomPadding: CGFloat {
        if !settings.hasCompletedOnboarding { return 24 }
        return usesRail ? 28 : 76
    }

    // MARK: - Dialog

    @ViewBuilder
    private var dialogOverlay: some View {
        if let dialog = app.activeDialog {
            ZStack {
                palette.scrim.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture { app.dismissDialog() }
                    .accessibilityHidden(true)

                switch dialog {
                case .resetDevice:
                    M3Dialog(
                        systemImage: "arrow.counterclockwise",
                        title: L10n.t("dialog.reset.title"),
                        message: L10n.t("dialog.reset.message"),
                        confirmTitle: L10n.t("dialog.reset.confirm"),
                        cancelTitle: L10n.t("common.cancel"),
                        isDestructive: true,
                        isLoading: app.isDeletingDevice,
                        onCancel: { app.dismissDialog() },
                        onConfirm: { Task { await app.confirmResetDevice() } }
                    )
                    .transition(dialogTransition)
                }
            }
            .zIndex(20)
        }
    }
}
