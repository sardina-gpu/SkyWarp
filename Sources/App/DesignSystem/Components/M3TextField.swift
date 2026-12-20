import SwiftUI
import UIKit

/// Material 3 filled text field: 56 pt container on `surfaceContainerHighest`,
/// 4 pt top corners, 1 pt active indicator that grows to 2 pt and turns `primary`
/// while focused, plus a 48 pt clear button when editing.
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFocused: Bool

    private var fieldShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: M3Shape.extraSmall,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: M3Shape.extraSmall,
            style: .continuous
        )
    }

    private var hasClearButton: Bool {
        showsClearButton && !text.isEmpty && isEnabled
    }

    private var leadingColor: Color {
        guard isEnabled else { return m3.onSurface.opacity(M3StateLayer.disabledContent) }
        return isFocused ? m3.primary : m3.onSurfaceVariant
    }

    private var indicatorColor: Color {
        guard isEnabled else { return m3.onSurface.opacity(M3StateLayer.disabledContent) }
        return isFocused ? m3.primary : m3.onSurfaceVariant
    }

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(leadingColor)
                    .accessibilityHidden(true)
            }

            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(
                    m3.onSurfaceVariant.opacity(isEnabled ? 1 : 0.6)
                )
            )
            .font(M3Type.bodyLarge)
            .foregroundStyle(m3.onSurface.opacity(isEnabled ? 1 : M3StateLayer.disabledContent))
            .keyboardType(keyboardType)
            .textInputAutocapitalization(autocapitalization)
            .autocorrectionDisabled(disablesAutocorrection)
            .submitLabel(submitLabel)
            .focused($isFocused)
            .onSubmit { onSubmit?() }
            .disabled(!isEnabled)

            if hasClearButton {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(m3.onSurfaceVariant)
                        .frame(width: 48, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(L10n.t("common.clear")))
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, hasClearButton ? 4 : 16)
        .frame(minHeight: 56)
        .background(
            isEnabled ? m3.surfaceContainerHighest : m3.onSurface.opacity(0.04),
            in: fieldShape
        )
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(indicatorColor)
                .frame(height: isFocused && isEnabled ? 2 : 1)
        }
        .clipShape(fieldShape)
        .animation(m3Motion(M3Motion.effectsFast, reduceMotion: reduceMotion), value: isFocused)
    }
}
