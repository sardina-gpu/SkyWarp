import SwiftUI

/// A transient message shown in the Material 3 snackbar at the bottom of the app.
struct Notice: Identifiable, Equatable {
    enum Style: Equatable {
        case info
        case success
        case error
    }

    let id = UUID()
    let style: Style
    let message: String
}

/// Material 3 snackbar: `inverseSurface` container with 4 pt extra-small corners,
/// 48 pt minimum height, level-3 elevation and a 48 pt close target.
struct M3Snackbar: View {
    let notice: Notice
    let onDismiss: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)

            Text(notice.message)
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.inverseOnSurface)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(m3.inverseOnSurface)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(L10n.t("common.close")))
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .frame(minHeight: 48)
        .background(m3.inverseSurface, in: M3Shape.rounded(M3Shape.extraSmall))
        .m3Shadow(M3Elevation.level3)
    }

    private var iconName: String {
        switch notice.style {
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    private var iconColor: Color {
        switch notice.style {
        case .info, .success: return m3.inversePrimary
        case .error: return m3.inverseErrorAccent
        }
    }
}
