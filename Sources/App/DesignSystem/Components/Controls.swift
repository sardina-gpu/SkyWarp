import SwiftUI
import UIKit

/// Material 3 switch: outlined track when off, filled primary track with a larger
/// thumb when on. Exposes proper toggle semantics to VoiceOver.
struct M3Switch: View {
    @Binding var isOn: Bool
    let accessibilityLabel: String

    @Environment(\.m3) private var m3

    var body: some View {
        Button {
            withAnimation(M3Motion.spatialFast) { isOn.toggle() }
            Haptics.selection()
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? m3.primary : m3.surfaceContainerHighest)
                    .overlay {
                        if !isOn {
                            Capsule().strokeBorder(m3.outline, lineWidth: 2)
                        }
                    }
                Circle()
                    .fill(isOn ? m3.onPrimary : m3.outline)
                    .frame(width: isOn ? 24 : 16, height: isOn ? 24 : 16)
                    .padding(.horizontal, isOn ? 5 : 9)
            }
            .frame(width: 56, height: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: $isOn) { Text(accessibilityLabel) }
        }
    }
}

struct M3SegmentOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String

    var id: Value { value }
}

/// Connected segmented button group with an animated selection pill.
struct M3SegmentedControl<Value: Hashable>: View {
    let options: [M3SegmentOption<Value>]
    @Binding var selection: Value

    @Environment(\.m3) private var m3
    @Namespace private var indicator

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let selected = option.value == selection
                Button {
                    guard !selected else { return }
                    withAnimation(M3Motion.spatialFast) { selection = option.value }
                    Haptics.selection()
                } label: {
                    Text(option.title)
                        .font(M3Type.labelMedium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selected ? m3.onSecondaryContainer : m3.onSurfaceVariant)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(m3.secondaryContainer)
                                    .matchedGeometryEffect(id: "segment-indicator", in: indicator)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(m3.surfaceContainerHigh, in: Capsule())
        .overlay {
            Capsule().strokeBorder(m3.outlineVariant.opacity(0.6), lineWidth: 1)
        }
    }
}

/// Rounded filled text field with a Material-style focus outline.
struct M3TextField: View {
    let placeholder: String
    @Binding var text: String
    var systemImage: String? = nil
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .never
    var disablesAutocorrection: Bool = true
    var submitLabel: SubmitLabel = .done
    var showsClearButton: Bool = true
    var isEnabled: Bool = true
    var onSubmit: (() -> Void)? = nil

    @Environment(\.m3) private var m3
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isFocused ? m3.primary : m3.onSurfaceVariant)
                    .accessibilityHidden(true)
            }

            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(m3.onSurfaceVariant.opacity(0.8))
            )
            .font(M3Type.bodyLarge)
            .foregroundStyle(m3.onSurface)
            .keyboardType(keyboardType)
            .textInputAutocapitalization(autocapitalization)
            .autocorrectionDisabled(disablesAutocorrection)
            .submitLabel(submitLabel)
            .focused($isFocused)
            .onSubmit { onSubmit?() }
            .disabled(!isEnabled)

            if showsClearButton && !text.isEmpty && isEnabled {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(m3.onSurfaceVariant.opacity(0.75))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(L10n.t("common.clear")))
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .background(
            isEnabled ? m3.surfaceContainerHighest : m3.surfaceContainerHigh.opacity(0.6),
            in: M3Shape.rounded(M3Shape.medium)
        )
        .overlay {
            M3Shape.rounded(M3Shape.medium)
                .strokeBorder(
                    isFocused ? m3.primary : m3.outlineVariant.opacity(0.8),
                    lineWidth: isFocused ? 2 : 1
                )
        }
        .animation(M3Motion.effects, value: isFocused)
    }
}

/// Small tonal or plain icon + label badge used in headers.
struct M3Badge: View {
    let title: String
    var systemImage: String? = nil
    var tone: M3ChipTone = .primary

    var body: some View {
        M3Chip(title: title, systemImage: systemImage, tone: tone)
    }
}
