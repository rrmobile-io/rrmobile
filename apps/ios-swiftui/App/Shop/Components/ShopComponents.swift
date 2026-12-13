import SwiftUI

/// The shop's name, as it is written at the top of its screens.
struct ShopWordmark: View {
    var body: some View {
        HStack(spacing: 2) {
            Text("SHOP")
                .appFont(.titleMedium)
                .tracking(6)
            Circle()
                .fill(Theme.accent)
                .frame(width: 8, height: 8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Shop")
    }
}

/// The frame every text field of the shop sits in: a small label, the field, and a line for an error.
/// SwiftUI has no outlined field, so the shop draws its own (catalog row INP-05).
struct ShopField<Field: View, Trailing: View>: View {
    let label: String
    var error: String?
    var isFocused = false
    @ViewBuilder var field: Field
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .appFont(.labelSmall)
                        .foregroundStyle(error == nil ? Theme.onSurfaceVariant : Theme.error)
                    field
                        .appFont(.bodyLarge)
                }
                trailing
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 60)
            .background(Theme.background, in: shape)
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: isFocused || error != nil ? 2 : 1)
            }
            if let error {
                Text(error)
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.error)
                    .padding(.horizontal, 16)
            }
        }
        .animation(.easeOut(duration: 0.15), value: isFocused)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
    }

    private var borderColor: Color {
        if error != nil { return Theme.error }
        return isFocused ? Theme.primary : Theme.outline
    }
}

extension ShopField where Trailing == EmptyView {
    init(label: String, error: String? = nil, isFocused: Bool = false, @ViewBuilder field: () -> Field) {
        self.init(label: label, error: error, isFocused: isFocused, field: field, trailing: { EmptyView() })
    }
}

/// The shop's main button: filled with ink, as wide as its container.
struct ShopPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(Theme.onPrimary)
            .background(Theme.primary, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// The shop's second button: an outline, as wide as its container.
struct ShopOutlinedButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(Theme.primary)
            .background(
                configuration.isPressed ? Theme.surfaceContainerHigh : Theme.background,
                in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .strokeBorder(Theme.outline, lineWidth: 1)
            }
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// A button that is only its text, for links such as "Forgot password?".
struct ShopTextButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .foregroundStyle(Theme.primary)
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

/// A checkbox. SwiftUI has no checkbox on iOS, so this is a `ToggleStyle` (catalog row SEL-01).
/// A toggle for several values that do not agree is "mixed" and shows a dash (SEL-54).
struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        let filled = configuration.isOn || configuration.isMixed
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(filled ? Theme.primary : Color.clear)
                    .overlay {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(filled ? Theme.primary : Theme.outline, lineWidth: 2)
                    }
                    .overlay {
                        if filled {
                            Image(systemName: configuration.isMixed ? "minus" : "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.onPrimary)
                        }
                    }
                    .frame(width: 22, height: 22)
                configuration.label
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

/// A line with a word in the middle, such as "or".
struct LabeledDivider: View {
    let text: String

    var body: some View {
        HStack(spacing: 16) {
            line
            Text(text)
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
            line
        }
    }

    private var line: some View {
        Rectangle()
            .fill(Theme.outlineVariant)
            .frame(height: 1)
    }
}

// MARK: - Snackbar

/// A short message at the bottom of the screen, with at most one action such as Undo.
struct ShopNotice: Identifiable, Equatable {
    let id = UUID()
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    /// How long the message stays.
    var seconds: Double = 3

    static func == (lhs: ShopNotice, rhs: ShopNotice) -> Bool {
        lhs.id == rhs.id
    }
}

/// The snackbar itself. iOS has no snackbar, so the shop draws its own (catalog row OVL-10).
/// It clears `notice` when its time is up or its action is tapped.
struct ShopSnackbar: View {
    @Binding var notice: ShopNotice?

    var body: some View {
        if let notice {
            HStack(spacing: 12) {
                Text(notice.message)
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.inverseOnSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let title = notice.actionTitle {
                    Button(title) {
                        notice.action?()
                        self.notice = nil
                    }
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.accentOnInverse)
                    .accessibilityIdentifier("SHOP-snackbar-action")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.inverseSurface, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .accessibilityIdentifier("SHOP-snackbar")
            .task(id: notice.id) {
                try? await Task.sleep(for: .seconds(notice.seconds))
                if !Task.isCancelled {
                    self.notice = nil
                }
            }
        }
    }
}

private struct ShopSnackbarModifier: ViewModifier {
    @Binding var notice: ShopNotice?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                ShopSnackbar(notice: $notice)
            }
            .animation(.spring(duration: 0.3), value: notice)
    }
}

extension View {
    /// Shows `notice` at the bottom of this view until its time is up, then clears it.
    func shopSnackbar(_ notice: Binding<ShopNotice?>) -> some View {
        modifier(ShopSnackbarModifier(notice: notice))
    }
}
