import Observation
import SwiftUI
import UIKit

/// Applies the settings panel's choices to the window while the UIKit side shows: the theme,
/// right-to-left layout and the text size (catalog rows THM-02 to THM-04).
///
/// The SwiftUI side applies the same settings with SwiftUI's environment. The UIKit side sets
/// them on the window, so every screen, sheet and alert follows them, and a change keeps every
/// screen's state.
final class UKEnvironment {
    static let shared = UKEnvironment()

    private weak var window: UIWindow?
    private var observer: UKObserver?
    private var savedStyle = UIUserInterfaceStyle.unspecified
    private var savedTint: UIColor?

    func attach(to window: UIWindow) {
        self.window = window
        savedStyle = window.overrideUserInterfaceStyle
        savedTint = window.tintColor
        observer = UKObserver { [weak self] in self?.apply() }
    }

    func detach() {
        observer?.cancel()
        observer = nil
        guard let window else { return }
        window.overrideUserInterfaceStyle = savedStyle
        window.tintColor = savedTint
        window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
        setRightToLeft(false, in: window)
        self.window = nil
    }

    private func apply() {
        let settings = AppSettings.shared
        // Read every setting before the first early return, so that a change to any of them is seen.
        let mode = settings.themeMode
        let rightToLeft = settings.rightToLeft
        let textSize = settings.textSize
        guard let window else { return }
        window.tintColor = UKTheme.primary
        switch mode {
        case .system: window.overrideUserInterfaceStyle = .unspecified
        case .light: window.overrideUserInterfaceStyle = .light
        case .dark: window.overrideUserInterfaceStyle = .dark
        }
        if let textSize {
            window.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(textSize)
        } else {
            window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
        }
        setRightToLeft(rightToLeft, in: window)
    }

    /// True while the UIKit side lays every view out from right to left.
    private(set) var isRightToLeft = false

    /// Lays out every view from right to left, or back. New views take the direction from the
    /// appearance proxy; views that are already on the screen are changed one by one. A view
    /// that a sample fixes to one direction (`forceLeftToRight`) keeps it.
    private func setRightToLeft(_ on: Bool, in window: UIWindow) {
        guard on != isRightToLeft else { return }
        isRightToLeft = on
        let attribute: UISemanticContentAttribute = on ? .forceRightToLeft : .unspecified
        UIView.appearance().semanticContentAttribute = attribute
        UINavigationBar.appearance().semanticContentAttribute = attribute
        UITabBar.appearance().semanticContentAttribute = attribute
        func update(_ view: UIView) {
            if view.semanticContentAttribute == .unspecified || view.semanticContentAttribute == .forceRightToLeft {
                view.semanticContentAttribute = attribute
            }
            view.subviews.forEach(update)
            view.setNeedsLayout()
        }
        update(window)
        // A screen under a navigation controller or presented over another is not in the window
        // while it is covered. It is changed when it shows again, in `UKController`.
        window.layoutIfNeeded()
    }
}

/// Runs `apply` now, and again each time an observable value it read changes.
///
/// UIKit on iOS 17 does not follow `@Observable` objects by itself. A screen of the UIKit side
/// keeps one of these for as long as it shows something from `ShopState`, `AppSettings` or
/// `RecordingState`.
final class UKObserver {
    private var active = true
    private let apply: @MainActor () -> Void

    init(_ apply: @escaping @MainActor () -> Void) {
        self.apply = apply
        track()
    }

    func cancel() {
        active = false
    }

    private func track() {
        guard active else { return }
        withObservationTracking {
            apply()
        } onChange: { [weak self] in
            // Called before the value changes, on the thread that changes it.
            Task { @MainActor [weak self] in self?.track() }
        }
    }
}

extension AppTextStyle {
    /// The style as a font for UIKit. It grows with the text size when the label, field or
    /// button that shows it has `adjustsFontForContentSizeCategory`.
    var uiFont: UIFont {
        UIFontMetrics(forTextStyle: uiTextStyle).scaledFont(for: .systemFont(ofSize: size, weight: uiWeight))
    }

    var uiWeight: UIFont.Weight {
        switch weight {
        case .black: .black
        case .heavy: .heavy
        case .bold: .bold
        case .semibold: .semibold
        case .medium: .medium
        default: .regular
        }
    }

    var uiTextStyle: UIFont.TextStyle {
        switch relativeTo {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .body: .body
        case .subheadline: .subheadline
        case .footnote: .footnote
        case .caption2: .caption2
        default: .body
        }
    }
}
