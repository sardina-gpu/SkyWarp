import SwiftUI

/// The hero control of SkyWarp: a cobalt "warp bloom" that morphs between states.
///
/// - Idle: a calm, softly scalloped bloom.
/// - Connecting: the bloom spins and swells while a scalloped loader pulses.
/// - Connected: a bright gradient bloom with a bolt and expanding ripples.
///
/// Every continuous animation is disabled when Reduce Motion is on; state changes then
/// fall back to a short cross-fade.
struct ConnectOrb: View {
    let status: TunnelStatus
    let isRegistering: Bool
    var diameter: CGFloat = 248
    let action: () -> Void

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var breathing = false
    @State private var spinning = false
    @State private var rippling = false

    private var isActive: Bool { status == .connected }
    private var isConnecting: Bool { status == .connecting || status == .reasserting || isRegistering }
    private var isDisconnecting: Bool { status == .disconnecting }
    private var isBusy: Bool { isConnecting || isDisconnecting }
    private var isEnabled: Bool { !isDisconnecting && !isRegistering }

    private var lobes: Double {
        if isActive { return 8 }
        if isBusy { return 6.5 }
        return 7
    }

    private var amplitude: Double {
        if isActive { return breathing ? 0.084 : 0.052 }
        if isBusy { return breathing ? 0.112 : 0.072 }
        return breathing ? 0.052 : 0.028
    }

    private var gradientColors: [Color] {
        if isActive { return m3.orbConnectedGradient }
        if isConnecting { return m3.orbConnectingGradient }
        return m3.orbIdleGradient
    }

    private var foregroundColor: Color {
        if isActive { return m3.orbConnectedIcon }
        if isConnecting { return m3.onPrimaryContainer }
        return m3.onSurfaceVariant
    }

    private var glowColor: Color {
        if isActive { return m3.orbConnectedHalo }
        return m3.primary.opacity(0.22)
    }

    private var glowOpacity: Double {
        if isActive { return 0.9 }
        if isConnecting { return 0.5 }
        return 0
    }

    private var ringColor: Color {
        m3.outlineVariant.opacity(0.7)
    }

    private var shadowColor: Color {
        if isActive { return Color(hex: 0x0043D6, opacity: m3.isDarkScheme ? 0.5 : 0.32) }
        return Color.black.opacity(m3.isDarkScheme ? 0.3 : 0.1)
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(glowColor)
                    .frame(width: diameter * 1.16, height: diameter * 1.16)
                    .blur(radius: 44)
                    .opacity(glowOpacity)
                    .animation(m3Motion(M3Motion.effects, reduceMotion: reduceMotion), value: glowOpacity)

                if isActive && !reduceMotion {
                    ForEach(0..<2, id: \.self) { index in
                        Circle()
                            .strokeBorder(m3.primary.opacity(0.6), lineWidth: 2)
                            .frame(width: diameter, height: diameter)
                            .scaleEffect(rippling ? 1.36 : 1.0)
                            .opacity(rippling ? 0.0 : 0.5)
                            .animation(
                                Animation.easeOut(duration: 2.8)
                                    .repeatForever(autoreverses: false)
                                    .delay(Double(index) * 1.4),
                                value: rippling
                            )
                    }
                    .allowsHitTesting(false)
                }

                Circle()
                    .strokeBorder(ringColor, lineWidth: 1.5)
                    .frame(width: diameter + 26, height: diameter + 26)
                    .opacity(isBusy || isActive ? 0 : 1)
                    .animation(m3Motion(M3Motion.effects, reduceMotion: reduceMotion), value: isBusy)
                    .animation(m3Motion(M3Motion.effects, reduceMotion: reduceMotion), value: isActive)

                WarpBloomShape(lobes: lobes, amplitude: amplitude)
                    .fill(
                        LinearGradient(
                            colors: gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        WarpBloomShape(lobes: lobes, amplitude: amplitude)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(isBusy ? 0.32 : 0.5),
                                        Color.white.opacity(0.02)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    }
                    .frame(width: diameter, height: diameter)
                    .rotationEffect(.degrees(spinning ? 360 : 0))
                    .animation(
                        spinning
                            ? .linear(duration: 8).repeatForever(autoreverses: false)
                            : .easeOut(duration: 0.45),
                        value: spinning
                    )
                    .shadow(color: shadowColor, radius: isActive ? 30 : 14, x: 0, y: isActive ? 16 : 8)
                    .animation(m3Motion(M3Motion.expressive, reduceMotion: reduceMotion), value: status)
                    .animation(m3Motion(M3Motion.expressive, reduceMotion: reduceMotion), value: isRegistering)
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 2.4).repeatForever(autoreverses: true),
                        value: breathing
                    )

                ZStack {
                    if isConnecting {
                        ExpressiveLoadingIndicator(color: foregroundColor, size: diameter * 0.2)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    } else {
                        Image(systemName: isActive ? "bolt.fill" : "power")
                            .font(.system(size: diameter * 0.26, weight: .heavy))
                            .foregroundStyle(foregroundColor)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .animation(m3Motion(M3Motion.spatialFast, reduceMotion: reduceMotion), value: isConnecting)
                .animation(m3Motion(M3Motion.spatialFast, reduceMotion: reduceMotion), value: isActive)
                .shadow(color: isActive ? Color.black.opacity(0.18) : Color.clear, radius: 8, x: 0, y: 4)
            }
            .frame(width: diameter + 64, height: diameter + 64)
            .contentShape(Circle())
        }
        .buttonStyle(OrbPressStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
        .onAppear {
            breathing = !reduceMotion
            rippling = isActive && !reduceMotion
            updateSpin()
        }
        .onChange(of: reduceMotion) { _, newValue in
            breathing = !newValue
            rippling = isActive && !newValue
            updateSpin()
        }
        .onChange(of: isActive) { _, newValue in
            rippling = newValue && !reduceMotion
        }
        .onChange(of: isConnecting) { _, _ in
            updateSpin()
        }
        .onChange(of: isDisconnecting) { _, _ in
            updateSpin()
        }
    }

    private func updateSpin() {
        spinning = !reduceMotion && isConnecting
    }

    private var accessibilityLabel: String {
        if isActive { return L10n.t("connect.orb.a11y.connected") }
        if isRegistering { return L10n.t("connect.orb.a11y.registering") }
        if isConnecting { return L10n.t("connect.orb.a11y.connecting") }
        if isDisconnecting { return L10n.t("connect.orb.a11y.disconnecting") }
        return L10n.t("connect.orb.a11y.idle")
    }

    private var accessibilityHint: String {
        if isActive || isConnecting { return L10n.t("connect.orb.hint.disconnect") }
        if isDisconnecting { return "" }
        return L10n.t("connect.orb.hint.connect")
    }
}

private struct OrbPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(M3Motion.spatialFast, value: configuration.isPressed)
    }
}
