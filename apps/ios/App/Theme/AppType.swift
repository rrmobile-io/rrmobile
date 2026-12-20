import SwiftUI

/// The app's type scale: heavy, tight headings and quiet body text, in the system font.
/// The names are those of the Android app's scale, so a screen reads the same in both.
/// Every size follows the system text size.
nonisolated enum AppTextStyle: String, CaseIterable {
    case displayLarge, displayMedium, displaySmall
    case headlineLarge, headlineMedium, headlineSmall
    case titleLarge, titleMedium, titleSmall
    case bodyLarge, bodyMedium, bodySmall
    case labelLarge, labelMedium, labelSmall

    var size: CGFloat {
        switch self {
        case .displayLarge: 54
        case .displayMedium: 44
        case .displaySmall: 36
        case .headlineLarge: 32
        case .headlineMedium: 28
        case .headlineSmall: 24
        case .titleLarge: 22
        case .titleMedium: 17
        case .titleSmall: 15
        case .bodyLarge: 17
        case .bodyMedium: 15
        case .bodySmall: 13
        case .labelLarge: 15
        case .labelMedium: 13
        case .labelSmall: 11
        }
    }

    var weight: Font.Weight {
        switch self {
        case .displayLarge, .displayMedium: .black
        case .displaySmall, .headlineLarge: .heavy
        case .headlineMedium, .headlineSmall, .titleLarge: .bold
        case .titleMedium, .titleSmall, .labelLarge: .semibold
        case .labelMedium, .labelSmall: .medium
        case .bodyLarge, .bodyMedium, .bodySmall: .regular
        }
    }

    var tracking: CGFloat {
        switch self {
        case .displayLarge: -1.5
        case .displayMedium: -1
        case .displaySmall, .headlineLarge: -0.5
        case .labelLarge: 0.3
        default: 0
        }
    }

    /// The system text style whose growth this size follows.
    var relativeTo: Font.TextStyle {
        switch self {
        case .displayLarge, .displayMedium, .displaySmall: .largeTitle
        case .headlineLarge, .headlineMedium: .title
        case .headlineSmall, .titleLarge: .title2
        case .titleMedium, .bodyLarge: .body
        case .titleSmall, .bodyMedium, .labelLarge: .subheadline
        case .bodySmall, .labelMedium: .footnote
        case .labelSmall: .caption2
        }
    }
}

private struct AppFontModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let style: AppTextStyle

    init(style: AppTextStyle) {
        self.style = style
        _size = ScaledMetric(wrappedValue: style.size, relativeTo: style.relativeTo)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: style.weight))
            .tracking(style.tracking)
    }
}

extension View {
    /// Sets one of the app's text styles.
    func appFont(_ style: AppTextStyle) -> some View {
        modifier(AppFontModifier(style: style))
    }
}
