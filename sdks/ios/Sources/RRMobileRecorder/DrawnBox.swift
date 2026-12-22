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

    public init(
        backgroundColor: UIColor?,
        borderWidths: [CGFloat],
        borderColors: [UIColor?],
        cornerRadii: [CGFloat],
        outlineWidth: CGFloat,
        outlineColor: UIColor?,
        outlineOffset: CGFloat
    ) {
        self.backgroundColor = backgroundColor
        self.borderWidths = borderWidths
        self.borderColors = borderColors
        self.cornerRadii = cornerRadii
        self.outlineWidth = outlineWidth
        self.outlineColor = outlineColor
        self.outlineOffset = outlineOffset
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
