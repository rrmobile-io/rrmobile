import SwiftUI
import UIKit

/// The app's colors: near-black ink on warm off-white paper, with one strong accent.
/// The values are those of the Android app's light and dark color schemes. Each color
/// follows the color scheme by itself, so no view has to ask which one is on. The values
/// live in `UKTheme`, which the UIKit side uses as they are.
nonisolated enum Theme {
    // Ink: buttons and switches read as black, so the accent stays rare.
    static let primary = Color(uiColor: UKTheme.primary)
    static let onPrimary = Color(uiColor: UKTheme.onPrimary)
    static let primaryContainer = Color(uiColor: UKTheme.primaryContainer)
    static let onPrimaryContainer = Color(uiColor: UKTheme.onPrimaryContainer)

    static let secondary = Color(uiColor: UKTheme.secondary)
    static let secondaryContainer = Color(uiColor: UKTheme.secondaryContainer)
    static let onSecondaryContainer = Color(uiColor: UKTheme.onSecondaryContainer)

    static let accent = Color(uiColor: UKTheme.accent)
    static let onAccent = Color(uiColor: UKTheme.onAccent)
    static let accentContainer = Color(uiColor: UKTheme.accentContainer)
    static let onAccentContainer = Color(uiColor: UKTheme.onAccentContainer)

    static let background = Color(uiColor: UKTheme.background)
    static let onSurface = Color(uiColor: UKTheme.onSurface)
    static let surfaceVariant = Color(uiColor: UKTheme.surfaceVariant)
    static let onSurfaceVariant = Color(uiColor: UKTheme.onSurfaceVariant)
    static let inverseSurface = Color(uiColor: UKTheme.inverseSurface)
    static let inverseOnSurface = Color(uiColor: UKTheme.inverseOnSurface)
    /// The accent on the inverse surface, for the action of a snackbar.
    static let accentOnInverse = Color(uiColor: UKTheme.accentOnInverse)

    static let error = Color(uiColor: UKTheme.error)
    static let onError = Color(uiColor: UKTheme.onError)
    static let errorContainer = Color(uiColor: UKTheme.errorContainer)
    static let onErrorContainer = Color(uiColor: UKTheme.onErrorContainer)

    static let outline = Color(uiColor: UKTheme.outline)
    static let outlineVariant = Color(uiColor: UKTheme.outlineVariant)

    static let surfaceContainerLowest = Color(uiColor: UKTheme.surfaceContainerLowest)
    static let surfaceContainerLow = Color(uiColor: UKTheme.surfaceContainerLow)
    static let surfaceContainer = Color(uiColor: UKTheme.surfaceContainer)
    static let surfaceContainerHigh = Color(uiColor: UKTheme.surfaceContainerHigh)
    static let surfaceContainerHighest = Color(uiColor: UKTheme.surfaceContainerHighest)
}

/// The app's colors for UIKit: the same names as `Theme`, as `UIColor`s that follow the
/// trait collection's appearance.
nonisolated enum UKTheme {
    // Ink: buttons and switches read as black, so the accent stays rare.
    static let primary = UIColor(light: 0x121212, dark: 0xF3EEE7)
    static let onPrimary = UIColor(light: 0xFFFFFF, dark: 0x1A1917)
    static let primaryContainer = UIColor(light: 0xE7E2DA, dark: 0x34312D)
    static let onPrimaryContainer = UIColor(light: 0x121212, dark: 0xF3EEE7)

    static let secondary = UIColor(light: 0x5E5A55, dark: 0xC9C3BA)
    static let secondaryContainer = UIColor(light: 0xECE7DF, dark: 0x3A3733)
    static let onSecondaryContainer = UIColor(light: 0x1E1C1A, dark: 0xE9E3DA)

    static let accent = UIColor(light: 0xFF4B1F, dark: 0xFF7A52)
    static let onAccent = UIColor(light: 0xFFFFFF, dark: 0x3A0F00)
    static let accentContainer = UIColor(light: 0xFFE1D6, dark: 0x7A2A10)
    static let onAccentContainer = UIColor(light: 0x3A0F00, dark: 0xFFE1D6)

    static let background = UIColor(light: 0xFAF7F2, dark: 0x0F0E0D)
    static let onSurface = UIColor(light: 0x121212, dark: 0xEDE8E1)
    static let surfaceVariant = UIColor(light: 0xECE7DF, dark: 0x3A3733)
    static let onSurfaceVariant = UIColor(light: 0x55504A, dark: 0xBEB8AF)
    static let inverseSurface = UIColor(light: 0x2B2927, dark: 0xEDE8E1)
    static let inverseOnSurface = UIColor(light: 0xF3EFE9, dark: 0x2B2927)
    /// The accent on the inverse surface, for the action of a snackbar.
    static let accentOnInverse = UIColor(light: 0xFF7A52, dark: 0xFF4B1F)

    static let error = UIColor(light: 0xB3261E, dark: 0xF2B8B5)
    static let onError = UIColor(light: 0xFFFFFF, dark: 0x601410)
    static let errorContainer = UIColor(light: 0xF9DEDC, dark: 0x8C1D18)
    static let onErrorContainer = UIColor(light: 0x410E0B, dark: 0xF9DEDC)

    static let outline = UIColor(light: 0x8A847C, dark: 0x8C867E)
    static let outlineVariant = UIColor(light: 0xD6D0C7, dark: 0x44403B)

    static let surfaceContainerLowest = UIColor(light: 0xFFFFFF, dark: 0x0A0908)
    static let surfaceContainerLow = UIColor(light: 0xF5F1EB, dark: 0x171614)
    static let surfaceContainer = UIColor(light: 0xF0EBE4, dark: 0x1C1A18)
    static let surfaceContainerHigh = UIColor(light: 0xEAE5DD, dark: 0x262422)
    static let surfaceContainerHighest = UIColor(light: 0xE4DED5, dark: 0x312F2C)
}

/// One corner family, growing with the size of the element.
nonisolated enum Radius {
    static let extraSmall: CGFloat = 6
    static let small: CGFloat = 10
    static let medium: CGFloat = 16
    static let large: CGFloat = 24
    static let extraLarge: CGFloat = 32
}

nonisolated extension Color {
    /// A color with one value for the light scheme and one for the dark scheme, as 0xRRGGBB.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// A fixed color, as 0xRRGGBB.
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }
}

nonisolated extension UIColor {
    /// A color with one value for the light appearance and one for the dark one, as 0xRRGGBB.
    convenience init(light: UInt32, dark: UInt32) {
        self.init { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        }
    }

    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
