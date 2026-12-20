import SwiftUI
import UIKit

/// How a view that blurs is recorded (specs/features/006-blur.md). Only what the toolkit says about a
/// view is read: no pixel of the screen, and none of a view.
enum Blur {
    /// What a view that blurs what is behind it adds to its wireframe.
    struct Backdrop: Equatable {
        /// The strength as the format writes it: twice the standard deviation, in points.
        var blur: CGFloat = 0
        /// The color drawn over the blurred backdrop.
        var tint: String?
        /// A color that fades out, in place of `tint`.
        var fade: Gradient?
        /// What the view holds is how UIKit draws the blur. It is not read.
        var leaf = false
        /// Where the blur covers only a part of the box: the view that blurs, and that part.
        var part: UIView?
        var partFrame = CGRect.zero
        /// The view is glass of UIKit's own, which is a capsule where the view gives no corners, and
        /// which holds glyphs drawn in the window's appearance.
        var bar = false
        /// The corners of glass that UIKit puts beside the view, where the view gives none.
        var corner: CGFloat?
    }

    // MARK: Numbers the SDK chooses (specs/platforms/ios.md#blur)

    /// The blur radius of SwiftUI's regular material, as SwiftUI's display list gives it on iOS 17.5, 18.5 and 26.5.
    /// It stands in where UIKit does not say how strong a blur is.
    static let regularRadius: CGFloat = 29.5
    /// The blur radius that stands in for glass, which is clearer than a material.
    static let glassRadius: CGFloat = 6
    /// The blur radius that stands in for the edge of a scrolling view under a bar.
    static let edgeRadius: CGFloat = 6

    /// The color that stands in for what a material of UIKit's does to the colors behind it.
    static func materialTint(dark: Bool) -> String { dark ? "#282828bf" : "#ffffffbf" }
    /// The color that stands in for what glass does to the colors behind it.
    static func glassTint(dark: Bool) -> String { dark ? "#33333399" : "#ffffff99" }
    /// The color that stands in for the lens on the chosen item of a tab bar. The SDK's own numbers,
    /// compared with the screen of iOS 26.5.
    static func lensTint(dark: Bool) -> String { dark ? "#ffffff26" : "#00000012" }

    // MARK: SwiftUI

    /// Reads a material from the item SwiftUI's display list holds for it: the radius of its blur, and
    /// the color that stands for how it changes the luminance of what is behind it.
    static func material(_ effect: Any) -> Backdrop {
        var radius: CGFloat?
        var curve: (mean: Double, amount: Double)?
        var brightness = 0.0
        if let filters = Reflect.child(effect, SwiftUINames.backdropFilters) {
            for filter in Mirror(reflecting: filters).children {
                let (name, payload) = Reflect.enumCase(filter.value)
                guard let payload else { continue }
                switch name {
                case SwiftUINames.blurFilter:
                    radius = Reflect.child(payload, SwiftUINames.blurRadius) as? CGFloat
                case SwiftUINames.luminanceCurveFilter:
                    guard case .value(let values) = Reflect.path(payload, SwiftUINames.luminanceCurveValues),
                          let amount = Reflect.child(payload, SwiftUINames.luminanceCurveAmount) as? Float else { continue }
                    let points = Mirror(reflecting: values).children.compactMap { $0.value as? Float }
                    guard !points.isEmpty else { continue }
                    curve = (Double(points.reduce(0, +)) / Double(points.count), Double(amount))
                case SwiftUINames.brightnessFilter:
                    brightness = (payload as? Double) ?? 0
                default:
                    break
                }
            }
        }
        var backdrop = Backdrop(blur: 2 * (radius.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? regularRadius))
        // The curve moves every luminance towards its own values by `amount`, and the brightness is added.
        // One color drawn over the backdrop does the same: the curve's mean, as opaque as `amount`.
        if let curve, curve.amount.isFinite, curve.mean.isFinite, brightness.isFinite, curve.amount > 0.01 {
            let alpha = min(1, curve.amount)
            let gray = CGFloat(min(1, max(0, curve.mean + brightness / alpha)))
            backdrop.tint = Colors.hex(red: gray, green: gray, blue: gray, alpha: CGFloat(alpha))
        }
        return backdrop
    }

    /// Whether the style of a shape SwiftUI draws from iOS 26 is glass.
    static func isGlass(_ style: Any?, depth: Int = 0) -> Bool {
        guard let style, depth < 4 else { return false }
        let (name, payload) = Reflect.enumCase(style)
        if name.hasPrefix(SwiftUINames.glassStylePrefix) { return true }
        guard name == SwiftUINames.shapeStyleGroup, let payload,
              let layers = Reflect.child(payload, SwiftUINames.shapeStyleGroupLayers) else { return false }
        for layer in Mirror(reflecting: layers).children.prefix(8) {
            if isGlass(Reflect.child(layer.value, SwiftUINames.shapeStyle), depth: depth + 1) { return true }
        }
        return false
    }

    // MARK: UIKit

    private enum Kind {
        case none, scrollEdge, glass
    }

    /// What is known about each class of view met so far. Main thread only.
    private static var kinds: [ObjectIdentifier: Kind] = [:]

    private static func kind(of view: UIView) -> Kind {
        let viewClass: AnyClass = type(of: view)
        let key = ObjectIdentifier(viewClass)
        if let known = kinds[key] { return known }
        let name = UIKitNames.name(of: viewClass)
        let kind: Kind = UIKitNames.scrollEdge.contains(name) ? .scrollEdge : UIKitNames.glass.contains(name) ? .glass : .none
        kinds[key] = kind
        return kind
    }

    /// What a UIKit view that blurs what is behind it adds to its wireframe, and nil for any other view.
    static func backdrop(of view: UIView) -> Backdrop? {
        let dark = view.traitCollection.userInterfaceStyle == .dark
        if let effectView = view as? UIVisualEffectView {
            guard blurs(effectView) else { return nil }
            if #available(iOS 26.0, *), effectView.effect is UIGlassEffect {
                return Backdrop(blur: 2 * glassRadius, tint: glassTint(dark: dark))
            }
            return Backdrop(blur: 2 * regularRadius, tint: materialTint(dark: dark))
        }
        if let glass = glassBeside(view) {
            return Backdrop(blur: 2 * glassRadius, tint: glassTint(dark: dark), corner: corner(of: glass, beside: view))
        }
        switch kind(of: view) {
        case .none: return nil
        case .glass:
            // UIKit gives the views of a bar a dark appearance over dark content and a light one over
            // light, for the title. It draws the glass, and the glyphs on it, as the window is.
            let window = view.window?.traitCollection.userInterfaceStyle == .dark
            return Backdrop(blur: 2 * glassRadius, tint: glassTint(dark: window), bar: true)
        case .scrollEdge: return scrollEdge(view)
        }
    }

    /// From iOS 26 UIKit puts glass behind some of its views, such as a search field and the cancel button
    /// of a search bar: a view that is not among their subviews, whose layer lies beside the view's own in a
    /// layer that holds both (specs/platforms/ios.md#blur, rule 10). The same glass lies beside a view that
    /// only holds glass, such as the buttons of a navigation bar: there it is the glass of those, which are
    /// read as glass themselves. The glass, or nil.
    static func glassBeside(_ view: UIView) -> UIView? {
        guard let glass = glassGroup(beside: view), !holdsGlass(view) else { return nil }
        return glass
    }

    private static func glassGroup(beside view: UIView) -> UIView? {
        guard let holder = view.layer.superlayer, holder.delegate === view, let layers = holder.sublayers else { return nil }
        for layer in layers where layer !== view.layer {
            guard let glass = layer.delegate as? UIView, !glass.isHidden, glass.alpha > 0.01 else { continue }
            let key = ObjectIdentifier(type(of: glass))
            let known = glassGroups[key] ?? (UIKitNames.name(of: type(of: glass)) == UIKitNames.glassGroup)
            glassGroups[key] = known
            if known { return glass }
        }
        return nil
    }

    /// Whether a view holds glass that is read as glass: a view of rule 10, an effect view with a glass
    /// effect, or a view with glass beside it.
    private static func holdsGlass(_ view: UIView, depth: Int = 0) -> Bool {
        // The glass of a navigation bar's button lies seven views inside the view that holds it on iOS 26.5.
        guard depth < 12 else { return false }
        for sub in view.subviews where !sub.isHidden && sub.alpha > 0.01 {
            if kind(of: sub) == .glass || glassGroup(beside: sub) != nil { return true }
            if #available(iOS 26.0, *), let effect = sub as? UIVisualEffectView, effect.effect is UIGlassEffect { return true }
            if holdsGlass(sub, depth: depth + 1) { return true }
        }
        return false
    }

    /// Which classes of view are UIKit's glass beside a view. Main thread only.
    private static var glassGroups: [ObjectIdentifier: Bool] = [:]

    /// The corners of glass beside a view: those UIKit says the view has, by its public
    /// `effectiveRadius(corner:)`, or else the glass has; where neither gives any, the glass's layer's
    /// `cornerRadius`; and where that is none, a capsule.
    static func corner(of glass: UIView, beside view: UIView) -> CGFloat {
        let size = view.bounds.size
        let capsule = min(size.width, size.height) / 2
        var corner: CGFloat = 0
        if #available(iOS 26.0, *) {
            corner = view.effectiveRadius(corner: .topLeft)
            if !(corner.isFinite && corner > 0) { corner = glass.effectiveRadius(corner: .topLeft) }
        }
        if !(corner.isFinite && corner > 0) { corner = glass.layer.cornerRadius > 0 ? glass.layer.cornerRadius : capsule }
        return min(corner, capsule)
    }

    /// UIKit does not say how strong the blur of an effect view is. It says whether there is one: by the
    /// effect, and for a bar, which sets no effect, by the layer the view draws its backdrop in.
    private static func blurs(_ view: UIVisualEffectView) -> Bool {
        if let effect = view.effect {
            if effect is UIBlurEffect { return true }
            if #available(iOS 26.0, *), effect is UIGlassEffect { return true }
            return false
        }
        return view.subviews.contains { sub in
            !sub.isHidden && sub.alpha > 0.01 && (sub.layer.filters?.isEmpty == false)
                && NSStringFromClass(type(of: sub.layer)).hasSuffix(UIKitNames.backdropLayerSuffix)
        }
    }

    /// The edge of a scrolling view under a bar, from iOS 26: a blur, and a color that fades out towards the content.
    private static func scrollEdge(_ view: UIView) -> Backdrop {
        var backdrop = Backdrop(leaf: true)
        var color: UIColor?
        var alpha: CGFloat = 0
        // The edge is at the top of what it lies over, or at the bottom.
        let top = view.superview.map { view.center.y < $0.bounds.midY } ?? true
        func look(_ parent: UIView, depth: Int) {
            for sub in parent.subviews where !sub.isHidden {
                let name = NSStringFromClass(type(of: sub))
                if name.hasSuffix(UIKitNames.scrollEdgeBlur) {
                    if sub.alpha > 0.01 {
                        // UIKit lets the blur fade out towards the content. The format has one strength for a
                        // box, so the part nearest the content is left sharp.
                        let size = view.bounds.size
                        backdrop.blur = 2 * edgeRadius
                        backdrop.part = sub
                        backdrop.partFrame = CGRect(x: 0, y: top ? 0 : size.height * (1 - edgeBlurred), width: size.width, height: size.height * edgeBlurred)
                    }
                } else if name.hasSuffix(UIKitNames.scrollEdgeLuminance) {
                    for part in sub.subviews where !part.isHidden && part.alpha > 0.01 && part.alpha > alpha {
                        if NSStringFromClass(type(of: part)).hasSuffix(UIKitNames.scrollEdgeLighten) {
                            // UIKit draws the page's own background here. The SDK cannot know its color.
                            color = view.traitCollection.userInterfaceStyle == .dark ? .black : .white
                            alpha = part.alpha
                        } else if let own = part.backgroundColor, !(part is UIImageView) {
                            color = own
                            alpha = part.alpha
                        }
                    }
                } else if depth < 3 {
                    look(sub, depth: depth + 1)
                }
            }
        }
        look(view, depth: 0)
        if let color, let solid = Colors.hex(color.withAlphaComponent(min(1, alpha)), in: view.traitCollection),
           let clear = Colors.hex(color.withAlphaComponent(0), in: view.traitCollection) {
            backdrop.fade = Gradient(
                linear: true,
                stops: [
                    GradientStop(offset: 0, color: solid), GradientStop(offset: edgeSolid, color: solid),
                    GradientStop(offset: edgeClear, color: clear), GradientStop(offset: 1, color: clear),
                ],
                from: CGPoint(x: 0.5, y: top ? 0 : 1), to: CGPoint(x: 0.5, y: top ? 1 : 0)
            )
        }
        return backdrop
    }

    /// The edges UIKit put on a scrolling view of SwiftUI's, shown or not. They lie over what scrolls, and
    /// do not scroll with it.
    static func scrollEdges(in scroll: UIScrollView) -> [UIView] {
        var found: [UIView] = []
        for sub in scroll.subviews {
            if kind(of: sub) == .scrollEdge {
                found.append(sub)
            } else {
                for inner in sub.subviews where kind(of: inner) == .scrollEdge { found.append(inner) }
            }
        }
        return found
    }

    /// How far into the edge its color stays as it is, before it fades out.
    static let edgeSolid: CGFloat = 0.55
    /// How far into the edge its color is gone.
    static let edgeClear: CGFloat = 0.8
    /// How far into the edge its blur goes.
    static let edgeBlurred: CGFloat = 0.68
}
