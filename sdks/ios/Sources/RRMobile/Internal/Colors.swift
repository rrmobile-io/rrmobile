import SwiftUI
import UIKit

/// Colors as the format writes them: `#rrggbb`, or `#rrggbbaa` when partly transparent, in lower case.
enum Colors {
    static func hex(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> String {
        // A part that is not a number, such as the result of 0 / 0, counts as 0.
        func byte(_ value: CGFloat) -> Int { value.isFinite ? Int((min(max(value, 0), 1) * 255).rounded()) : (value > 0 ? 255 : 0) }
        let a = byte(alpha)
        return a == 255
            ? String(format: "#%02x%02x%02x", byte(red), byte(green), byte(blue))
            : String(format: "#%02x%02x%02x%02x", byte(red), byte(green), byte(blue), a)
    }

    /// Nil for a color that cannot be read. A color that is fully transparent is still a color.
    static func hex(_ color: UIColor, in traits: UITraitCollection? = nil) -> String? {
        let resolved = traits.map { color.resolvedColor(with: $0) } ?? color
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        if resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            return hex(red: red, green: green, blue: blue, alpha: alpha)
        }
        return hex(resolved.cgColor)
    }

    static func hex(_ color: CGColor) -> String? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.converted(to: space, intent: .defaultIntent, options: nil),
              let parts = converted.components, parts.count >= 4 else { return nil }
        return hex(red: parts[0], green: parts[1], blue: parts[2], alpha: parts[3])
    }

    static func alpha(of hex: String) -> Int {
        hex.count == 9 ? Int(hex.suffix(2), radix: 16) ?? 255 : 255
    }

    /// A color with its transparency multiplied by `opacity`.
    static func hex(_ color: CGColor, opacity: CGFloat) -> String? {
        hex(color.copy(alpha: color.alpha * opacity) ?? color)
    }

    /// A color of SwiftUI's, as its display list holds it: a resolved color, or a value that holds one
    /// in `base` (iOS 26) or in `color`.
    static func resolved(_ value: Any?, depth: Int = 0) -> Color.Resolved? {
        // A color is found two or three values deep. The limit keeps a value that holds itself from
        // being followed without end.
        guard depth < 8, let value, let inner = Reflect.unwrap(value) else { return nil }
        if let color = inner as? Color.Resolved { return color }
        if let base = Reflect.child(inner, "base") { return resolved(base, depth: depth + 1) }
        if let color = Reflect.child(inner, "color") { return resolved(color, depth: depth + 1) }
        return nil
    }

    static func hex(_ color: Color.Resolved) -> String {
        hex(red: CGFloat(color.red), green: CGFloat(color.green), blue: CGFloat(color.blue), alpha: CGFloat(color.opacity))
    }
}
