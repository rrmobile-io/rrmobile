import Foundation
import ObjectiveC
import UIKit

/// What reading one stored property by name gave.
enum Field {
    /// No property has that name: the structure is not the one the SDK knows.
    case missing
    /// The property is there and holds nothing.
    case empty
    case value(Any)
}

/// Reads stored properties by name with Swift's reflection. Nothing here calls a private function.
enum Reflect {
    /// The value inside any number of optionals, or nil when one of them is empty.
    static func unwrap(_ value: Any) -> Any? {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .optional else { return value }
        guard let some = mirror.children.first?.value else { return nil }
        return unwrap(some)
    }

    /// A whole number an Objective-C object keeps in a stored field, read by the field's name. Nil when
    /// the object has no such field or the field is not a 64-bit whole number.
    static func integer(_ name: String, of object: AnyObject) -> Int? {
        guard let field = class_getInstanceVariable(type(of: object), name),
              let encoding = ivar_getTypeEncoding(field), ["q", "Q"].contains(String(cString: encoding)) else { return nil }
        return Unmanaged.passUnretained(object).toOpaque().load(fromByteOffset: ivar_getOffset(field), as: Int.self)
    }

    static func field(_ value: Any, _ label: String) -> Field {
        guard let value = unwrap(value) else { return .empty }
        var mirror: Mirror? = Mirror(reflecting: value)
        while let current = mirror {
            for child in current.children where child.label == label {
                if let inner = unwrap(child.value) { return .value(inner) }
                return .empty
            }
            mirror = current.superclassMirror
        }
        return .missing
    }

    static func child(_ value: Any, _ label: String) -> Any? {
        if case .value(let inner) = field(value, label) { return inner }
        return nil
    }

    static func path(_ value: Any, _ labels: [String]) -> Field {
        var current: Any = value
        for label in labels {
            switch field(current, label) {
            case .missing: return .missing
            case .empty: return .empty
            case .value(let next): current = next
            }
        }
        return .value(current)
    }

    static func value(_ value: Any, _ labels: String...) -> Any? {
        if case .value(let inner) = path(value, labels) { return inner }
        return nil
    }

    /// A set of bits, whatever width the release keeps it in.
    static func bits(_ value: Any?) -> UInt64? {
        switch value {
        case let bits as UInt8: return UInt64(bits)
        case let bits as UInt16: return UInt64(bits)
        case let bits as UInt32: return UInt64(bits)
        case let bits as UInt64: return bits
        case let bits as UInt: return UInt64(bits)
        case let bits as Int: return UInt64(bitPattern: Int64(bits))
        default: return nil
        }
    }

    /// The name of an enum value's case, and what the case holds.
    static func enumCase(_ value: Any) -> (name: String, payload: Any?) {
        let mirror = Mirror(reflecting: value)
        if let first = mirror.children.first { return (first.label ?? "", unwrap(first.value)) }
        return (String(describing: value), nil)
    }

    static func typeName(_ value: Any) -> String {
        String(reflecting: type(of: value))
    }
}

/// The names the SDK reads SwiftUI by, in one place, with the iOS releases they were tested on
/// (specs/platforms/ios.md#how-a-screen-is-read). They are names of stored properties and of enum cases.
enum SwiftUINames {
    /// A view of SwiftUI's whose class name holds this word keeps a display list.
    static let hostingView = "HostingView"

    /// Where a hosting view keeps the list of what it last drew.
    static let listPaths: [(testedOn: String, path: [String])] = [
        ("iOS 26.5", ["_base", "viewGraph", "renderer", "renderer", "lastList"]),
        ("iOS 18.5", ["_base", "renderer", "renderer", "lastList"]),
        ("iOS 17.5", ["renderer", "renderer", "lastList"]),
    ]
    static let listType = ".DisplayList"

    // A display list and its items. The same on iOS 17.5, 18.5 and 26.5.
    static let items = "items"
    static let frame = "frame"
    static let identity = ["identity", "value"]
    static let value = "value"
    static let content = "content"
    static let effect = "effect"

    // Where a text keeps its attributed string, and its line limit.
    static let textString: [[String]] = [[".0", "text", "storage"], [".0", "text", "cache", "string"]]
    static let textLineLimit = [".0", "text", "cache", "lineLimit"]
    // A text that may shrink to fit its box: the smallest scale it may take, and the measurements SwiftUI
    // keeps for each box it laid the text out in, each with the scale it used. iOS 26.5 keeps them in a
    // list, and iOS 17.5 and 18.5 in a value that holds one, two or more.
    static let textMinimumScale = [".0", "text", "cache", "minScaleFactor"]
    static let textMeasurements = [".0", "text", "cache", "entries"]
    static let textMeasuredSize = "size"
    static let textMeasuredScale = "scale"
    /// Whether the text was cut short in that box. iOS 26.5 only.
    static let textMeasuredCut = "hasTruncatedRanges"

    /// The bit of an item's properties that `privacySensitive()` sets.
    static let privacySensitiveBit: UInt64 = 4

    /// The bit of an item's properties that marks an item kept to be used again, which is not drawn.
    static let hiddenForReuseBit: UInt64 = 256

    // A text in a style that takes its color from what is behind it, such as a text over a material, is
    // an item of the kind `drawing`. It holds an object of the renderer's, whose class has this in its
    // name, and the effects around it change its color. The same on iOS 17.5, 18.5 and 26.5, but for the
    // matrix, which iOS 17.5 and 18.5 keep one value higher.
    static let drawingContents = "DisplayListContents"
    static let colorMultiplyFilter = "colorMultiply"
    static let vibrantFilter = "vibrantColorMatrix"
    static let vibrantMatrix = "matrix"

    // A material: an item of its own kind, with the filters it draws what is behind it through.
    // The same on iOS 17.5, 18.5 and 26.5.
    static let backdrop = "backdrop"
    static let backdropFilters = "filters"
    static let blurFilter = "blur"
    static let blurRadius = "radius"
    static let luminanceCurveFilter = "luminanceCurve"
    static let luminanceCurveValues = ["curve", "values"]
    static let luminanceCurveAmount = "amount"
    static let brightnessFilter = "brightness"

    // Glass: an effect that draws a shape in a style. iOS 26.5 only.
    static let glassShape = "sdfShape"
    static let glassShapePath = ["path", "elements"]
    static let glassShapeElementPath = "path"
    static let shapeStyle = "style"
    static let shapeStyleGroup = "group"
    static let shapeStyleGroupLayers = "elements"
    static let glassStylePrefix = "glass"
}

/// The names the SDK knows views of UIKit's own by, which UIKit blurs with and does not describe
/// (specs/platforms/ios.md#blur). They are the names the Objective-C runtime gives the classes.
enum UIKitNames {
    /// The name of a class without its module: `UIKit.ScrollEdgeEffectView` is `ScrollEdgeEffectView`.
    static func name(of viewClass: AnyClass) -> String {
        let name = NSStringFromClass(viewClass)
        guard let dot = name.lastIndex(of: ".") else { return name }
        return String(name[name.index(after: dot)...])
    }

    /// Whether a view's class, or one above it, has this name.
    static func inherits(_ view: UIView, from name: String) -> Bool {
        var current: AnyClass? = type(of: view)
        while let known = current, known != UIView.self {
            if NSStringFromClass(known) == name { return true }
            current = known.superclass()
        }
        return false
    }

    /// The layer an effect view draws its backdrop in. iOS 17.5 and 18.5: `UICABackdropLayer`.
    static let backdropLayerSuffix = "BackdropLayer"

    // iOS 26.5.
    /// The edge of a scrolling view under a bar.
    static let scrollEdge: Set<String> = ["ScrollEdgeEffectView"]
    /// Inside it: the view that blurs, the view that holds what lightens or darkens, and the one that lightens.
    /// Each is a class inside the edge's class, so its name ends with these.
    static let scrollEdgeBlur = "PocketBlur"
    static let scrollEdgeLuminance = "LuminanceAdjustment"
    static let scrollEdgeLighten = "BackdropView"
    /// One segment of a segmented control: the view that holds its title or its picture. iOS 17.5, 18.5 and 26.5.
    static let segment = "UISegment"
    /// The bar that shows how far a scrolling view has scrolled.
    static let scrollBar = "_UIScrollViewScrollIndicator"
    /// The picture behind a search bar, which UIKit makes itself. iOS 26.5.
    static let searchBarBackground = "UISearchBarBackground"
    /// One token of a search field: its background, its picture and its label. iOS 26.5.
    static let searchToken = "_UISearchAtomView"
    /// The glass UIKit puts beside some of its views, outside their subviews. iOS 26.5.
    static let glassGroup = "_GlassGroupView"
    /// The Sign in with Apple button, and the field it keeps its style in: 0 white, 1 white with an
    /// outline, 2 black, the numbers of `ASAuthorizationAppleIDButton.Style`. iOS 17.5, 18.5 and 26.5.
    static let appleButton = "ASAuthorizationAppleIDButton"
    static let appleButtonStyle = "_style"
    /// The glass behind the buttons of a navigation bar, and behind a tab bar.
    static let glass: Set<String> = ["_UINavigationBarPlatterGlassView", tabBarGlass]
    /// The glass of a tab bar, and inside it: the lens that lies on the chosen item, the view that holds
    /// the items as they look when chosen, and the view that holds them as they look otherwise. The last
    /// two are classes inside another class, so their names end with these.
    static let tabBarGlass = "_UITabBarPlatterView"
    static let tabBarLens = "_UILiquidLensView"
    static let tabBarChosenItems = "SelectedContentView"
    static let tabBarItems = "ContentView"
}
