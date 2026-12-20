import SwiftUI
import UIKit

/// Material 3 switch: 52×32 pt track, 16 pt outline thumb when off, 24 pt primary
/// thumb with a checkmark when on, inside a 48 pt tall touch target. Exposes proper
/// toggle semantics to VoiceOver.
struct M3Switch: View {
    @Binding var isOn: Bool
    let accessibilityLabel: String

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            withAnimation(m3Motion(M3Motion.spatialFast, reduceMotion: reduceMotion)) {
                isOn.toggle()
            }
            Haptics.selection()
        } label: {
            Capsule()
                .fill(isOn ? m3.primary : m3.surfaceContainerHighest)
                .overlay {
                    if !isOn {
                        Capsule().strokeBorder(m3.outline, lineWidth: 2)
                    }
                }
                .frame(width: 52, height: 32)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    ZStack {
                        Circle()
                            .fill(isOn ? m3.onPrimary : m3.outline)
                        if isOn {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(m3.primary)
                        }
                    }
                    .frame(width: isOn ? 24 : 16, height: isOn ? 24 : 16)
                    .padding(.horizontal, isOn ? 4 : 8)
                }
                .frame(width: 52, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: $isOn) { Text(accessibilityLabel) }
        }
    }
}

/// Material 3 Expressive connected button group lives in
/// `M3ConnectedButtonGroup.swift`.

