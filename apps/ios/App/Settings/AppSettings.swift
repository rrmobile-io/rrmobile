import SwiftUI

enum ThemeMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    /// The color scheme to force, or nil to follow the phone.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Conditions that change how every screen renders (catalog rows THM-02 to THM-04).
/// Kept in memory only, so each new process starts from the same state.
@Observable
final class AppSettings {
    /// The one copy, shared by the SwiftUI side and the UIKit side.
    static let shared = AppSettings()

    var themeMode: ThemeMode = .system
    var rightToLeft = false
    /// The text size to force, or nil to follow the phone's setting.
    var textSize: DynamicTypeSize?

    init() {
        // Launch arguments for checks: "-theme dark", "-rtl YES", "-textSize 7" (0 to 11).
        let defaults = UserDefaults.standard
        if let theme = defaults.string(forKey: "theme"),
           let mode = ThemeMode.allCases.first(where: { $0.rawValue.lowercased() == theme.lowercased() }) {
            themeMode = mode
        }
        rightToLeft = defaults.bool(forKey: "rtl")
        if defaults.object(forKey: "textSize") != nil {
            let index = defaults.integer(forKey: "textSize")
            if DynamicTypeSize.allCases.indices.contains(index) {
                textSize = DynamicTypeSize.allCases[index]
            }
        }
    }
}

extension DynamicTypeSize {
    /// A short name for the settings panel.
    var label: String {
        switch self {
        case .xSmall: "Extra small"
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large (the default)"
        case .xLarge: "Extra large"
        case .xxLarge: "Extra extra large"
        case .xxxLarge: "Extra extra extra large"
        case .accessibility1: "Accessibility 1"
        case .accessibility2: "Accessibility 2"
        case .accessibility3: "Accessibility 3"
        case .accessibility4: "Accessibility 4"
        case .accessibility5: "Accessibility 5"
        @unknown default: "Unknown"
        }
    }
}

/// Applies the tint, the color scheme, the layout direction and the text size chosen in the
/// settings panel. The values are always set, never added or removed, so a change keeps every
/// screen's state.
private struct AppEnvironmentModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings
    @Environment(\.layoutDirection) private var systemDirection
    @Environment(\.dynamicTypeSize) private var systemTextSize

    func body(content: Content) -> some View {
        content
            .tint(Theme.primary)
            .environment(\.layoutDirection, settings.rightToLeft ? .rightToLeft : systemDirection)
            .environment(\.dynamicTypeSize, settings.textSize ?? systemTextSize)
            .preferredColorScheme(settings.themeMode.colorScheme)
            .background(WindowDirection(rightToLeft: settings.rightToLeft))
    }
}

/// Marks the window right to left while the settings ask for it, as the window of an app that runs in
/// a right-to-left language is. SwiftUI lays out from its environment; the window says the direction
/// to what reads the app from UIKit, such as a recording's description of the screen.
private struct WindowDirection: UIViewRepresentable {
    var rightToLeft: Bool

    func makeUIView(context: Context) -> Marker { Marker() }

    func updateUIView(_ view: Marker, context: Context) {
        view.rightToLeft = rightToLeft
    }

    final class Marker: UIView {
        var rightToLeft = false {
            didSet { apply() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard let window else { return }
            let attribute: UISemanticContentAttribute = rightToLeft ? .forceRightToLeft : .unspecified
            if window.semanticContentAttribute != attribute { window.semanticContentAttribute = attribute }
        }
    }
}

extension View {
    /// Makes the view follow the settings panel. The root of the app has it, and so must the
    /// content of every sheet, cover and popover: a presentation starts again from the phone's
    /// own layout direction and text size, not from those of the view that presents it.
    func appEnvironment() -> some View {
        modifier(AppEnvironmentModifier())
    }
}
