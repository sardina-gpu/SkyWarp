import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case connect
    case account
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .connect: return L10n.t("tab.connect")
        case .account: return L10n.t("tab.account")
        case .settings: return L10n.t("tab.settings")
        }
    }

    var icon: String {
        switch self {
        case .connect: return "power"
        case .account: return "person"
        case .settings: return "gearshape"
        }
    }

    var selectedIcon: String {
        switch self {
        case .connect: return "power"
        case .account: return "person.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

/// Press state layer for navigation items.
struct M3NavigationItemStyle: ButtonStyle {
    let palette: M3Colors

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: M3Shape.large, style: .continuous)
                    .fill(palette.onSurface.opacity(configuration.isPressed ? M3StateLayer.pressed : 0))
            )
    }
}

/// Material 3 Expressive flexible navigation bar for compact widths: 64 pt tall on
/// `surfaceContainer`, 56×32 pt `secondaryContainer` active indicator, 24 pt icons,
/// and an active label tinted `secondary` without bold emphasis.
struct M3BottomBar: View {
    @Binding var selection: AppTab

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var indicator

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                navItem(tab)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 64)
        .frame(maxWidth: .infinity)
        .background(m3.surfaceContainer.ignoresSafeArea(edges: .bottom))
        .accessibilityElement(children: .contain)
    }

    private func navItem(_ tab: AppTab) -> some View {
        let selected = tab == selection
        return Button {
            guard !selected else { return }
            withAnimation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion)) {
                selection = tab
            }
            Haptics.selection()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if selected {
                        Capsule()
                            .fill(m3.secondaryContainer)
                            .frame(width: 56, height: 32)
                            .matchedGeometryEffect(id: "bottom-indicator", in: indicator)
                    }
                    Image(systemName: selected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(selected ? m3.onSecondaryContainer : m3.onSurfaceVariant)
                        .frame(width: 56, height: 32)
                }
                Text(tab.title)
                    .font(M3Type.labelMedium)
                    .foregroundStyle(selected ? m3.secondary : m3.onSurfaceVariant)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(M3NavigationItemStyle(palette: m3))
        .accessibilityLabel(Text(tab.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Material 3 Expressive navigation rail for regular widths: 80 pt wide on
/// `surface`, items 56 pt tall with a 56×32 pt active indicator.
struct M3NavigationRail: View {
    @Binding var selection: AppTab

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var indicator

    var body: some View {
        VStack(spacing: 8) {
            WarpLogoMark(size: 44)
                .padding(.top, 8)
                .padding(.bottom, 16)

            ForEach(AppTab.allCases) { tab in
                railItem(tab)
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 8)
        .padding(.horizontal, 8)
        .frame(width: 80)
        .frame(maxHeight: .infinity)
        .background(m3.surface)
        .accessibilityElement(children: .contain)
    }

    private func railItem(_ tab: AppTab) -> some View {
        let selected = tab == selection
        return Button {
            guard !selected else { return }
            withAnimation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion)) {
                selection = tab
            }
            Haptics.selection()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if selected {
                        Capsule()
                            .fill(m3.secondaryContainer)
                            .frame(width: 56, height: 32)
                            .matchedGeometryEffect(id: "rail-indicator", in: indicator)
                    }
                    Image(systemName: selected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(selected ? m3.onSecondaryContainer : m3.onSurfaceVariant)
                        .frame(width: 56, height: 32)
                }
                Text(tab.title)
                    .font(M3Type.labelMedium)
                    .foregroundStyle(selected ? m3.secondary : m3.onSurfaceVariant)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(M3NavigationItemStyle(palette: m3))
        .accessibilityLabel(Text(tab.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The SkyWarp mark: a white-on-primary bolt inside a flat Material 3 Expressive
/// cookie shape. No gradients or glows.
struct WarpLogoMark: View {
    var size: CGFloat = 40

    @Environment(\.m3) private var m3

    var body: some View {
        ZStack {
            M3ExpressiveShape(.cookie)
                .fill(m3.primary)
            Image(systemName: "bolt.fill")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(m3.onPrimary)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
