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

/// Floating Material 3 Expressive bottom navigation bar for compact widths.
struct M3BottomBar: View {
    @Binding var selection: AppTab

    @Environment(\.m3) private var m3
    @Namespace private var indicator

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                navItem(tab)
            }
        }
        .padding(8)
        .background(m3.surfaceContainerHigh, in: M3Shape.rounded(M3Shape.extraLarge))
        .overlay {
            M3Shape.rounded(M3Shape.extraLarge)
                .strokeBorder(m3.outlineVariant.opacity(0.45), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(m3.isDarkScheme ? 0.35 : 0.10), radius: 18, x: 0, y: 8)
        .accessibilityElement(children: .contain)
    }

    private func navItem(_ tab: AppTab) -> some View {
        let selected = tab == selection
        return Button {
            guard !selected else { return }
            withAnimation(M3Motion.spatialDefault) { selection = tab }
            Haptics.selection()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if selected {
                        Capsule()
                            .fill(m3.secondaryContainer)
                            .frame(width: 62, height: 32)
                            .matchedGeometryEffect(id: "bottom-indicator", in: indicator)
                    }
                    Image(systemName: selected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 18, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? m3.onSecondaryContainer : m3.onSurfaceVariant)
                        .frame(width: 62, height: 32)
                }
                Text(tab.title)
                    .font(.system(.caption, weight: selected ? .bold : .medium))
                    .foregroundStyle(selected ? m3.onSurface : m3.onSurfaceVariant)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(tab.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Navigation rail for regular widths (iPad, iPhone landscape in Plus/Max sizes).
struct M3NavigationRail: View {
    @Binding var selection: AppTab

    @Environment(\.m3) private var m3
    @Namespace private var indicator

    var body: some View {
        VStack(spacing: 10) {
            WarpLogoMark(size: 44)
                .padding(.bottom, 18)

            ForEach(AppTab.allCases) { tab in
                railItem(tab)
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 20)
        .padding(.horizontal, 6)
        .frame(width: 92)
        .frame(maxHeight: .infinity)
        .background(m3.surfaceContainerLow)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(m3.outlineVariant.opacity(0.4))
                .frame(width: 1)
        }
        .accessibilityElement(children: .contain)
    }

    private func railItem(_ tab: AppTab) -> some View {
        let selected = tab == selection
        return Button {
            guard !selected else { return }
            withAnimation(M3Motion.spatialDefault) { selection = tab }
            Haptics.selection()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if selected {
                        Capsule()
                            .fill(m3.secondaryContainer)
                            .frame(width: 60, height: 32)
                            .matchedGeometryEffect(id: "rail-indicator", in: indicator)
                    }
                    Image(systemName: selected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 18, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? m3.onSecondaryContainer : m3.onSurfaceVariant)
                        .frame(width: 60, height: 32)
                }
                Text(tab.title)
                    .font(.system(.caption, weight: selected ? .bold : .medium))
                    .foregroundStyle(selected ? m3.onSurface : m3.onSurfaceVariant)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(tab.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The SkyWarp mark: a white bolt inside the signature cobalt bloom.
struct WarpLogoMark: View {
    var size: CGFloat = 36

    @Environment(\.m3) private var m3

    var body: some View {
        ZStack {
            WarpBloomShape(lobes: 8, amplitude: 0.08)
                .fill(
                    LinearGradient(
                        colors: m3.orbConnectedGradient,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "bolt.fill")
                .font(.system(size: size * 0.42, weight: .heavy))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
