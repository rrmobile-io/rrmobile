import SwiftUI
import UIKit

/// The app's colors: near-black ink on warm off-white paper, with one strong accent.
/// The values are those of the Android app's light and dark color schemes. Each color
/// follows the color scheme by itself, so no view has to ask which one is on.
nonisolated enum Theme {
    // Ink: buttons and switches read as black, so the accent stays rare.
    static let primary = Color(light: 0x121212, dark: 0xF3EEE7)
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0x1A1917)
    static let primaryContainer = Color(light: 0xE7E2DA, dark: 0x34312D)
    static let onPrimaryContainer = Color(light: 0x121212, dark: 0xF3EEE7)

    static let secondary = Color(light: 0x5E5A55, dark: 0xC9C3BA)
    static let secondaryContainer = Color(light: 0xECE7DF, dark: 0x3A3733)
    static let onSecondaryContainer = Color(light: 0x1E1C1A, dark: 0xE9E3DA)

    static let accent = Color(light: 0xFF4B1F, dark: 0xFF7A52)
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x3A0F00)
    static let accentContainer = Color(light: 0xFFE1D6, dark: 0x7A2A10)
    static let onAccentContainer = Color(light: 0x3A0F00, dark: 0xFFE1D6)

    static let background = Color(light: 0xFAF7F2, dark: 0x0F0E0D)
    static let onSurface = Color(light: 0x121212, dark: 0xEDE8E1)
    static let surfaceVariant = Color(light: 0xECE7DF, dark: 0x3A3733)
    static let onSurfaceVariant = Color(light: 0x55504A, dark: 0xBEB8AF)
    static let inverseSurface = Color(light: 0x2B2927, dark: 0xEDE8E1)
    static let inverseOnSurface = Color(light: 0xF3EFE9, dark: 0x2B2927)
    /// The accent on the inverse surface, for the action of a snackbar.
    static let accentOnInverse = Color(light: 0xFF7A52, dark: 0xFF4B1F)

    static let error = Color(light: 0xB3261E, dark: 0xF2B8B5)
    static let onError = Color(light: 0xFFFFFF, dark: 0x601410)
    static let errorContainer = Color(light: 0xF9DEDC, dark: 0x8C1D18)
    static let onErrorContainer = Color(light: 0x410E0B, dark: 0xF9DEDC)

    static let outline = Color(light: 0x8A847C, dark: 0x8C867E)
    static let outlineVariant = Color(light: 0xD6D0C7, dark: 0x44403B)

    static let surfaceContainerLowest = Color(light: 0xFFFFFF, dark: 0x0A0908)
    static let surfaceContainerLow = Color(light: 0xF5F1EB, dark: 0x171614)
    static let surfaceContainer = Color(light: 0xF0EBE4, dark: 0x1C1A18)
    static let surfaceContainerHigh = Color(light: 0xEAE5DD, dark: 0x262422)
    static let surfaceContainerHighest = Color(light: 0xE4DED5, dark: 0x312F2C)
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
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
