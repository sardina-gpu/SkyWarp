import SwiftUI

/// The hero control of SkyWarp: a flat Material 3 Expressive orb.
///
/// Layers: a slowly rotating, morphing halo (`softBurst` ↔ `cookie`) behind a
/// tonal disk with the state icon or an expressive loading indicator. Pressing
/// the disk morphs it from a circle into a 28 pt rounded square with a state layer.
///
/// States:
/// - Idle: `secondaryContainer` halo, `primaryContainer` disk, `onPrimaryContainer` power icon.
/// - Busy (registering / connecting / reasserting): `primaryContainer` halo,
///   `tertiaryContainer` disk, `onTertiaryContainer` loading indicator.
/// - Connected: `tertiaryContainer` halo, `primary` disk, `onPrimary` bolt.
/// - Disconnecting: `secondaryContainer` halo, `surfaceContainerHigh` disk,
///   `onSurfaceVariant` power icon.
///
/// With Reduce Motion every loop is disabled and the halo rests as a static shape.
struct ConnectOrb: View {
    let status: TunnelStatus
    let isRegistering: Bool
    var diameter: CGFloat = 248
    /// Icon shown while idle (native builds use `power`, external builds share/export).
    var idleIconName: String = "power"
    var accessibilityLabelOverride: String? = nil
    var accessibilityHintOverride: String? = nil
    let action: () -> Void

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var haloMorphing = false
    @State private var haloSpinning = false

    private var isActive: Bool { status == .connected }
    private var isConnecting: Bool { status == .connecting || status == .reasserting || isRegistering }
    private var isDisconnecting: Bool { status == .disconnecting }
    private var isPendingRegistration: Bool { isRegistering && status == .disconnected }
    private var isBusy: Bool { isConnecting || isDisconnecting || isPendingRegistration }
    private var isEnabled: Bool { !isDisconnecting && !isRegistering }

    private var haloColor: Color {
        if isActive { return m3.tertiaryContainer }
        if isConnecting || isPendingRegistration { return m3.primaryContainer }
        return m3.secondaryContainer
    }

    private var diskColor: Color {
        if isActive { return m3.primary }
        if isConnecting || isPendingRegistration { return m3.tertiaryContainer }
        if isDisconnecting { return m3.surfaceContainerHigh }
        return m3.primaryContainer
    }

    private var contentColor: Color {
        if isActive { return m3.onPrimary }
        if isConnecting || isPendingRegistration { return m3.onTertiaryContainer }
        if isDisconnecting { return m3.onSurfaceVariant }
        return m3.onPrimaryContainer
    }

    private var showsLoader: Bool {
        status == .connecting || status == .reasserting || isPendingRegistration
    }

    private var iconName: String {
        isActive ? "bolt.fill" : idleIconName
    }

    var body: some View {
        let haloKinds: [M3ShapeKind] = [.softBurst, .cookie]
        let haloDiameter = diameter * 1.18

        Button(action: action) {
            ZStack {
                M3ExpressiveShape(
                    kinds: haloKinds,
                    progress: (haloMorphing && !reduceMotion) ? 1 : 0
                )
                .fill(haloColor)
                .frame(width: haloDiameter, height: haloDiameter)
                .rotationEffect(.degrees((haloSpinning && !reduceMotion) ? 360 : 0))
                .animation(
                    reduceMotion ? nil : .linear(duration: 18).repeatForever(autoreverses: false),
                    value: haloSpinning
                )
                .animation(
                    reduceMotion ? nil : .easeInOut(duration: 2.4).repeatForever(autoreverses: true),
                    value: haloMorphing
                )
                .accessibilityHidden(true)

                ZStack {
                    if showsLoader {
                        ExpressiveLoadingIndicator(color: contentColor, size: diameter * 0.22)
                            .transition(.opacity)
                    } else {
                        Image(systemName: iconName)
                            .font(.system(size: diameter * 0.26, weight: .heavy))
                            .foregroundStyle(contentColor)
                            .transition(.opacity)
                    }
                }
                .animation(
                    m3Motion(M3Motion.effectsFast, reduceMotion: reduceMotion),
                    value: showsLoader
                )
                .animation(
                    m3Motion(M3Motion.effectsFast, reduceMotion: reduceMotion),
                    value: iconName
                )
                .accessibilityHidden(true)
            }
        }
        .buttonStyle(
            OrbPressStyle(
                diameter: diameter,
                diskColor: diskColor,
                stateLayerColor: contentColor,
                isInteractive: isEnabled,
                reduceMotion: reduceMotion
            )
        )
        .frame(width: diameter + 48, height: diameter + 48)
        .contentShape(Rectangle())
        .animation(m3Motion(M3Motion.effectsDefault, reduceMotion: reduceMotion), value: haloColor)
        .animation(m3Motion(M3Motion.effectsDefault, reduceMotion: reduceMotion), value: diskColor)
        .disabled(!isEnabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
        .accessibilityAddTraits(.isButton)
        .onAppear { syncMotion() }
        .onChange(of: reduceMotion) { _, _ in syncMotion() }
    }

    private func syncMotion() {
        if reduceMotion {
            haloMorphing = false
            haloSpinning = false
        } else {
            haloMorphing = true
            haloSpinning = true
        }
    }

    private var accessibilityLabel: String {
        if let accessibilityLabelOverride, !isRegistering { return accessibilityLabelOverride }
        if isActive { return L10n.t("connect.orb.a11y.connected") }
        if isRegistering { return L10n.t("connect.orb.a11y.registering") }
        if isConnecting { return L10n.t("connect.orb.a11y.connecting") }
        if isDisconnecting { return L10n.t("connect.orb.a11y.disconnecting") }
        return L10n.t("connect.orb.a11y.idle")
    }

    private var accessibilityHint: String {
        if let accessibilityHintOverride, !isRegistering { return accessibilityHintOverride }
        if isActive || isConnecting { return L10n.t("connect.orb.hint.disconnect") }
        if isDisconnecting { return "" }
        return L10n.t("connect.orb.hint.connect")
    }
}

/// Flat tonal disk with a state layer; pressing morphs the circle into a 28 pt
/// rounded square using the fast spatial spring.
private struct OrbPressStyle: ButtonStyle {
    let diameter: CGFloat
    let diskColor: Color
    let stateLayerColor: Color
    let isInteractive: Bool
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isInteractive
        let radius = pressed ? M3Shape.extraLarge : diameter / 2
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return configuration.label
            .frame(width: diameter, height: diameter)
            .background {
                ZStack {
                    shape.fill(diskColor)
                    shape.fill(stateLayerColor.opacity(pressed ? M3StateLayer.pressed : 0))
                }
            }
            .contentShape(shape)
            .animation(reduceMotion ? nil : M3Motion.spatialFast, value: pressed)
    }
}
