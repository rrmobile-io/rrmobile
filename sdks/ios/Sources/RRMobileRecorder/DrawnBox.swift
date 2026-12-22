import ObjectiveC
import UIKit

/// What a view draws itself in place of its layer's background, border and corners, for the SDK to
/// record. React Native draws a border that is not plain, rounded corners with a border, and an
/// outline as pictures in layers of its own, which the SDK cannot read; the React Native SDK reads
/// them from React Native and gives them to the view (feature spec 010, rule 20).
///
/// A system programming interface for the React Native SDK: `@_spi(ReactNative) import RRMobileRecorder`.
/// It is not a part of the iOS SDK's public API.
@_spi(ReactNative)
public struct DrawnBox: @unchecked Sendable, Equatable {
    /// The color of the background, inside the corners. Nil when there is none.
    public var backgroundColor: UIColor?
    /// The width and color of the border on each side: top, right, bottom, left. A width of 0 is no
    /// border on that side.
    public var borderWidths: [CGFloat]
    public var borderColors: [UIColor?]
    /// The radius of each corner: top left, top right, bottom right, bottom left.
    public var cornerRadii: [CGFloat]
    /// A line around the outside of the box, `outlineOffset` away from it. 0 wide when there is none.
    public var outlineWidth: CGFloat
    public var outlineColor: UIColor?
    public var outlineOffset: CGFloat
    /// The shadows of the box, the one drawn over the others first, as CSS lists a `box-shadow`.
    public var shadows: [DrawnShadow]
    /// A gradient that fills the box over its background color, as a gradient layer has it: its
    /// colors, where each one is, and where it starts and ends. Nil when there is none.
    public var backgroundGradient: CAGradientLayer?

    public init(
        backgroundColor: UIColor?,
        borderWidths: [CGFloat],
        borderColors: [UIColor?],
        cornerRadii: [CGFloat],
        outlineWidth: CGFloat,
        outlineColor: UIColor?,
        outlineOffset: CGFloat,
        shadows: [DrawnShadow] = [],
        backgroundGradient: CAGradientLayer? = nil
    ) {
        self.backgroundColor = backgroundColor
        self.borderWidths = borderWidths
        self.borderColors = borderColors
        self.cornerRadii = cornerRadii
        self.outlineWidth = outlineWidth
        self.outlineColor = outlineColor
        self.outlineOffset = outlineOffset
        self.shadows = shadows
        self.backgroundGradient = backgroundGradient
    }
}

/// One shadow of a `DrawnBox`, as CSS has a `box-shadow`: moved right and down, blurred by `blur`,
/// the blur radius of CSS, and `spread` points larger than the box all around. An `inset` one is
/// drawn inside the box.
@_spi(ReactNative)
public struct DrawnShadow: @unchecked Sendable, Equatable {
    public var color: UIColor?
    public var offsetX: CGFloat
    public var offsetY: CGFloat
    public var blur: CGFloat
    public var spread: CGFloat
    public var inset: Bool

    public init(color: UIColor?, offsetX: CGFloat, offsetY: CGFloat, blur: CGFloat, spread: CGFloat, inset: Bool) {
        self.color = color
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.blur = blur
        self.spread = spread
        self.inset = inset
    }
}

@_spi(ReactNative)
public extension UIView {
    /// Says what the view draws in place of its layer's background, border and corners. Nil takes it
    /// off. Main thread only, as the screen is read there.
    @MainActor
    func rrDrawnBox(_ box: DrawnBox?) {
        objc_setAssociatedObject(self, &DrawnBoxKey.key, box.map(DrawnBoxHolder.init), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

private enum DrawnBoxKey {
    nonisolated(unsafe) static var key: UInt8 = 0
    nonisolated(unsafe) static var paragraph: UInt8 = 0
}

private final class DrawnBoxHolder: NSObject {
    let box: DrawnBox
    init(_ box: DrawnBox) { self.box = box }
}

extension UIView {
    /// What the view said it draws itself, or nil.
    var drawnBox: DrawnBox? {
        (objc_getAssociatedObject(self, &DrawnBoxKey.key) as? DrawnBoxHolder)?.box
    }
}

/// How a view that draws a text itself lays it out, where the text's own attributes do not say: the
/// React Native SDK reads it from a `<Text>`'s props and gives it to the paragraph's view (feature
/// spec 010, rule 9).
///
/// A system programming interface for the React Native SDK, as `DrawnBox` is.
@_spi(ReactNative)
public struct DrawnParagraph: Sendable, Equatable {
    /// The most lines the text may take. 0 for as many as it has.
    public var lineLimit: Int
    /// How a text that does not fit is cut: at its end, its start or its middle with an ellipsis, or
    /// by clipping, with none.
    public var truncation: NSLineBreakMode
    /// The text is drawn smaller until it fits its box.
    public var shrinksToFit: Bool
    /// The smallest font size a text that shrinks is drawn at, or the smallest part of its largest
    /// font's size, where the app set one. With neither, React Native stops at 4 points.
    public var minimumFontSize: CGFloat?
    public var minimumFontScale: CGFloat?

    public init(lineLimit: Int, truncation: NSLineBreakMode, shrinksToFit: Bool, minimumFontSize: CGFloat?, minimumFontScale: CGFloat?) {
        self.lineLimit = lineLimit
        self.truncation = truncation
        self.shrinksToFit = shrinksToFit
        self.minimumFontSize = minimumFontSize
        self.minimumFontScale = minimumFontScale
    }
}

@_spi(ReactNative)
public extension UIView {
    /// Says how the view lays out the text it draws. Nil takes it off. Main thread only.
    @MainActor
    func rrDrawnParagraph(_ paragraph: DrawnParagraph?) {
        objc_setAssociatedObject(self, &DrawnBoxKey.paragraph, paragraph.map(DrawnParagraphHolder.init), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

private final class DrawnParagraphHolder: NSObject {
    let paragraph: DrawnParagraph
    init(_ paragraph: DrawnParagraph) { self.paragraph = paragraph }
}

extension UIView {
    /// How the view said it lays out its text, or nil.
    var drawnParagraph: DrawnParagraph? {
        (objc_getAssociatedObject(self, &DrawnBoxKey.paragraph) as? DrawnParagraphHolder)?.paragraph
    }
}
