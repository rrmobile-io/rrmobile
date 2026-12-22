import ObjectiveC
import QuartzCore
import UIKit

/// The names the SDK reads React Native's own UIKit views by, in one place. They are the names the
/// Objective-C runtime gives React Native's classes and their properties, the same in React Native
/// 0.88 and 0.89, New Architecture (feature spec 010, rules 1 and 3). The SDK does not link to React
/// Native: an app without it has none of these classes, and a release that renames one makes its
/// views fall back to the native rules.
enum ReactNativeNames {
    /// The class every view of React Native's New Architecture comes from.
    static let view = "RCTViewComponentView"
    /// The view of a `<Text>`, and its content view, which draws the text in `draw(_:)`.
    static let paragraph = "RCTParagraphComponentView"
    static let paragraphText = "RCTParagraphTextView"
    /// The view of an `<Image>`. The picture is in a `UIImageView` inside it.
    static let image = "RCTImageComponentView"
    /// The view of expo-image's `<Image>`, a Swift class of the module `ExpoImage`. The picture is in
    /// a `UIImageView` inside it, and the sources the app gave it are in its property `sources`.
    static let expoImage = "ExpoImage.ImageView"
    /// The properties of that view the SDK reads: its sources, each with the address `uri`, and the
    /// picture it shows while the source loads.
    static let expoSources = "sources"
    static let expoPlaceholder = "placeholderImage"
    static let expoAddress = "uri"

    /// A paragraph's text and its attributes, an `NSAttributedString`.
    static let attributedText = "attributedText"
    /// The view a component view keeps its content in, such as a paragraph's text view.
    static let contentView = "contentView"
    /// Where a paragraph's text view draws the text, a `CGRect` in its own box.
    static let drawingFrame = "drawingFrame"
    /// A view's `nativeID`, an `NSString`.
    static let nativeId = "nativeId"
    /// The attribute of a text React Native draws a line on itself, from 0.89: a dotted, dashed or
    /// wavy underline or line through. A dictionary with `lines`, the names of the lines as CSS has
    /// them, `style`, how they are drawn, and `color`, a `UIColor`.
    static let customDecoration = NSAttributedString.Key("RCTCustomDecoration")

    /// The `zPosition` of the layer a view draws a border in that is not the same all around: one
    /// above the layer of its background color, which is at -1024.
    static let borderLayerZ: CGFloat = -1023
    /// The `zPosition` of the layer a view draws its background color in when it cannot use its own
    /// layer's, and of the layer it draws an outline in.
    static let backgroundLayerZ: CGFloat = -1024
    static let outlineLayerZ: CGFloat = -1022
}

/// React Native's own UIKit views, found by their class names (specs/feature-specs/010-react-native-views.md).
/// Main thread only, as the rest of the screen is read (feature spec 010, rule 2).
enum ReactNative {
    private struct Kinds: OptionSet {
        let rawValue: UInt8
        static let view = Kinds(rawValue: 1)
        static let paragraph = Kinds(rawValue: 2)
        static let paragraphText = Kinds(rawValue: 4)
        static let expoImage = Kinds(rawValue: 8)
    }

    private static var kinds: [ObjectIdentifier: Kinds] = [:]

    private static func kinds(of view: UIView) -> Kinds {
        let viewClass: AnyClass = type(of: view)
        let key = ObjectIdentifier(viewClass)
        if let known = kinds[key] { return known }
        var found: Kinds = []
        var current: AnyClass? = viewClass
        while let checked = current, checked != UIView.self {
            switch NSStringFromClass(checked) {
            case ReactNativeNames.view: found.insert(.view)
            case ReactNativeNames.paragraph: found.insert(.paragraph)
            case ReactNativeNames.paragraphText: found.insert(.paragraphText)
            case ReactNativeNames.expoImage: found.insert(.expoImage)
            default: break
            }
            current = class_getSuperclass(checked)
        }
        kinds[key] = found
        return found
    }

    /// True for a view of React Native's New Architecture.
    static func isView(_ view: UIView) -> Bool { kinds(of: view).contains(.view) }

    static func isParagraph(_ view: UIView) -> Bool { kinds(of: view).contains(.paragraph) }

    static func isParagraphText(_ view: UIView) -> Bool { kinds(of: view).contains(.paragraphText) }

    // MARK: expo-image (rule 27)

    /// What was read for the picture an expo-image view showed last, kept on its image view: the
    /// sources are read again only when the view shows another picture.
    private final class ExpoPicture {
        weak var image: UIImage?
        let url: String?
        init(image: UIImage, url: String?) {
            self.image = image
            self.url = url
        }
    }

    private nonisolated(unsafe) static let expoPictureKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))

    /// The network address of the picture `imageView` shows, when it is the image view of an
    /// expo-image view: the first of the view's sources that is an http or https address (feature
    /// spec 010, rule 27). `nil` for any other image view, while the view shows its placeholder, for
    /// a picture of the app's own, and when the sources cannot be read.
    static func expoImageUrl(of imageView: UIImageView) -> String? {
        guard let image = imageView.image, let owner = imageView.superview, kinds(of: owner).contains(.expoImage) else { return nil }
        if let known = objc_getAssociatedObject(imageView, expoPictureKey) as? ExpoPicture, known.image === image { return known.url }
        let url = expoAddress(of: owner, showing: image)
        objc_setAssociatedObject(imageView, expoPictureKey, ExpoPicture(image: image, url: url), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return url
    }

    /// expo-image's view is written in Swift, so its properties are read by their names with `Mirror`,
    /// in the class that declares them or one it comes from.
    private static func expoAddress(of view: UIView, showing image: UIImage) -> String? {
        var mirror: Mirror? = Mirror(reflecting: view)
        var levels = 0
        while let level = mirror, levels < 4, level.subjectType != UIView.self {
            var sources: Any?
            var placeholder: UIImage?
            for child in level.children {
                if child.label == ReactNativeNames.expoSources {
                    sources = child.value
                } else if child.label == ReactNativeNames.expoPlaceholder {
                    placeholder = child.value as? UIImage
                }
            }
            if let sources {
                if let placeholder, placeholder === image { return nil }
                for source in Mirror(reflecting: unwrapped(sources)).children {
                    if let address = expoAddress(in: source.value) { return address }
                }
                return nil
            }
            mirror = level.superclassMirror
            levels += 1
        }
        return nil
    }

    /// The address of one source when it is an http or https address. The source keeps it in `uri`,
    /// a `URL`, inside the property wrapper Expo's records are written with.
    private static func expoAddress(in source: Any) -> String? {
        for field in Mirror(reflecting: source).children {
            guard field.label == ReactNativeNames.expoAddress || field.label == "_" + ReactNativeNames.expoAddress else { continue }
            var value = unwrapped(field.value)
            if !(value is URL), !(value is String), let wrapped = Mirror(reflecting: value).children.first(where: { $0.label == "wrappedValue" }) {
                value = unwrapped(wrapped.value)
            }
            let text = (value as? URL)?.absoluteString ?? value as? String
            return text.flatMap(TreeReader.networkAddress)
        }
        return nil
    }

    /// The value inside an optional, or the value itself.
    private static func unwrapped(_ value: Any) -> Any {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .optional else { return value }
        return mirror.children.first?.value ?? value
    }

    /// True for a React Native view with no width or no height that does not clip and holds views:
    /// React Native lays out such a view, such as a row that `flex: 1` leaves no room, and draws what
    /// it holds outside it (feature spec 010, rule 23).
    static func showsOutside(_ view: UIView) -> Bool {
        let size = view.bounds.size
        return size.width >= 0 && size.height >= 0 && !view.clipsToBounds && !view.subviews.isEmpty && isView(view)
    }

    /// The object a property of this name holds, read by key-value coding. Nil when the object has no
    /// such property: asking for one it lacks would stop the app, so it is never asked
    /// (feature spec 010, rules 1 and 2).
    private static func property(_ name: String, of object: NSObject) -> Any? {
        guard object.responds(to: NSSelectorFromString(name)) else { return nil }
        return object.value(forKey: name)
    }

    /// The `nativeID` of a React Native view, or nil when it has none (feature spec 010, rule 15).
    static func nativeId(of view: UIView) -> String? {
        guard isView(view), let id = property(ReactNativeNames.nativeId, of: view) as? String else { return nil }
        // One made only of digits is not read: Reanimated gives its animated views a number of its own
        // as their `nativeID` (feature spec 010, rule 12). An empty one is none.
        return id.allSatisfy({ ("0"..."9").contains($0) }) ? nil : id
    }

    /// The tag React Native gave a view of its own, or nil for any other view (feature spec 010, rule 21).
    static func tag(of view: UIView) -> Int? {
        isView(view) ? view.tag : nil
    }

    /// The paragraph a text view of React Native's draws the text of: the view it is the content view
    /// of, which keeps it among its subviews or in a container view of its own.
    static func paragraph(of textView: UIView) -> UIView? {
        guard isParagraphText(textView) else { return nil }
        var current = textView.superview
        for _ in 0..<2 {
            guard let around = current else { return nil }
            if isParagraph(around) {
                // A paragraph that says which view is its content view must name this one.
                if around.responds(to: NSSelectorFromString(ReactNativeNames.contentView)),
                   let content = property(ReactNativeNames.contentView, of: around) as? UIView, content !== textView { return nil }
                return around
            }
            current = around.superview
        }
        return nil
    }

    /// The text of a paragraph and its attributes, or nil when the paragraph does not have them
    /// (feature spec 010, rule 9).
    static func attributedText(of paragraph: UIView) -> NSAttributedString? {
        guard isParagraph(paragraph) else { return nil }
        return property(ReactNativeNames.attributedText, of: paragraph) as? NSAttributedString
    }

    /// Where a paragraph's text view draws the text, in its own box: inside the paragraph's padding and
    /// border, as large as React Native laid the text out. Nil when it does not say.
    static func drawingFrame(of textView: UIView) -> CGRect? {
        guard let value = property(ReactNativeNames.drawingFrame, of: textView) as? NSValue,
              String(cString: value.objCType).hasPrefix("{CGRect") else { return nil }
        let frame = value.cgRectValue
        guard frame.width > 0, frame.height > 0, [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite) else { return nil }
        return frame
    }

    /// The room a paragraph keeps among its letters for each view inside the text, such as an image: an
    /// inline box on its U+FFFC character, as large as the view, which holds nothing. The view itself is
    /// read as one of the paragraph's subviews (feature spec 010, rule 10).
    static func inlineRoom(in shown: NSAttributedString) -> [InlineBox]? {
        var boxes: [InlineBox] = []
        let characters = shown.string as NSString
        shown.enumerateAttribute(.attachment, in: NSRange(location: 0, length: shown.length)) { value, range, _ in
            guard let attachment = value as? NSTextAttachment else { return }
            let size = attachment.bounds.size
            guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite else { return }
            for offset in range.location..<NSMaxRange(range) where characters.character(at: offset) == 0xFFFC {
                boxes.append(InlineBox(offset: offset, size: size, verticalAlign: nil, children: []))
            }
        }
        return boxes.isEmpty ? nil : boxes
    }

    /// True for the layer a React Native view draws a border in that is not the same all around: a
    /// plain layer just above its background whose contents is a picture of the border. It is no image
    /// (feature spec 010, rule 20).
    /// True for a layer of a React Native view whose drawing the React Native SDK has given as a
    /// `DrawnBox`: its background, border and outline, which the box takes the place of (feature spec
    /// 010, rule 20).
    static func isDrawnByBox(_ layer: CALayer, of view: UIView) -> Bool {
        guard let box = view.drawnBox, isView(view) else { return false }
        // The layers of a background gradient the box says, whatever their class.
        if layer.zPosition == ReactNativeNames.backgroundLayerZ, box.backgroundGradient != nil { return true }
        guard type(of: layer) == CALayer.self else { return false }
        // A background picture the box does not say is read as the layers it is.
        if layer.zPosition == ReactNativeNames.backgroundLayerZ { return (layer.sublayers ?? []).isEmpty && layer.contents == nil }
        return layer.zPosition == ReactNativeNames.borderLayerZ || layer.zPosition == ReactNativeNames.outlineLayerZ
    }

    /// True for a view that shows nothing because it is turned away: its layer has one side only, as
    /// React Native's `backfaceVisibility: 'hidden'` makes it, and its own transform turns its back
    /// to the screen (feature spec 010, rule 26).
    static func isTurnedAway(_ view: UIView) -> Bool {
        let layer = view.layer
        guard !layer.isDoubleSided else { return false }
        let turn = layer.transform
        let facing = turn.m11 * turn.m22 - turn.m12 * turn.m21
        return facing.isFinite && facing < 0
    }

    /// True for a layer a React Native view draws one of its box shadows in, when the React Native SDK
    /// has given the shadows with the view's `DrawnBox`: a plain layer with a shadow in a path of its
    /// own, cut by a mask to the outside or the inside of the box (feature spec 010, rule 25).
    static func isBoxShadowLayer(_ layer: CALayer, of view: UIView) -> Bool {
        guard let box = view.drawnBox, !box.shadows.isEmpty, type(of: layer) == CALayer.self,
              layer.shadowPath != nil, layer.mask is CAShapeLayer, layer.contents == nil else { return false }
        return isView(view)
    }

    static func isBorderLayer(_ layer: CALayer, of view: UIView) -> Bool {
        guard type(of: layer) == CALayer.self, layer.zPosition == ReactNativeNames.borderLayerZ,
              let contents = layer.contents, CFGetTypeID(contents as CFTypeRef) == CGImage.typeID else { return false }
        return isView(view)
    }
}
