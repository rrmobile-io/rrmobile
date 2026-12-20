import ObjectiveC
import UIKit

/// The privacy markers, the identifier and the image URL marker of a UIKit view
/// (specs/feature-specs/009-uikit.md, rules 5 to 11).
///
/// A marker is a word of rrweb's on the view: `rr-block`, `rr-ignore`, `rr-mask` or `rr-unmask`. The
/// methods and Interface Builder's field set the same words.
public extension UIView {
    /// rrweb's class names on this view, separated by spaces, such as `rr-mask` or `rr-block rr-ignore`.
    /// Interface Builder shows it as the field "Rr Class" in the Attributes inspector, and a storyboard
    /// can set it as the user-defined runtime attribute `rrClass`. A word that is not one of the four is
    /// no marker.
    @IBInspectable var rrClass: String? {
        get { objc_getAssociatedObject(self, UIKitMarkers.classKey) as? String }
        set { objc_setAssociatedObject(self, UIKitMarkers.classKey, newValue, .OBJC_ASSOCIATION_COPY_NONATOMIC) }
    }

    /// Blocks this view: nothing of it or of anything inside it is recorded. A placeholder of the same
    /// size takes its place. `false` takes the marker off again, however it was set.
    func rrBlock(_ on: Bool = true) { UIKitMarkers.set(.block, on, on: self) }

    /// Ignores the inputs in this view: they are recorded, but changes to their values are not.
    func rrIgnore(_ on: Bool = true) { UIKitMarkers.set(.ignore, on, on: self) }

    /// Masks every text and every input value in this view.
    func rrMask(_ on: Bool = true) { UIKitMarkers.set(.mask, on, on: self) }

    /// Records every text and every input value in this view as it is. A password input is unmasked only
    /// when the marker is on the input itself.
    func rrUnmask(_ on: Bool = true) { UIKitMarkers.set(.unmask, on, on: self) }

    /// Gives this view the identifier that selectors and keywords are matched against: its accessibility
    /// identifier, so one call serves UI tests and recordings.
    func rrIdentifier(_ identifier: String) { accessibilityIdentifier = identifier }
}

public extension UIImageView {
    /// Tells the recorder the address this view's picture was loaded from, so that the picture is
    /// recorded by its URL. It works with any image library. `nil` takes the marker off.
    func rrImageUrl(_ url: URL?) { rrImageUrl(url?.absoluteString) }

    /// Tells the recorder the address this view's picture was loaded from. `nil` takes the marker off.
    func rrImageUrl(_ url: String?) {
        objc_setAssociatedObject(self, UIKitMarkers.imageUrlKey, url, .OBJC_ASSOCIATION_COPY_NONATOMIC)
    }
}

/// Reads and writes the markers of UIKit views. Main thread only.
enum UIKitMarkers {
    /// One of the four words.
    struct Words: OptionSet {
        let rawValue: UInt8
        static let block = Words(rawValue: 1)
        static let ignore = Words(rawValue: 2)
        static let mask = Words(rawValue: 4)
        static let unmask = Words(rawValue: 8)

        /// rrweb's class name of each word.
        static let names: [(String, Words)] = [("rr-block", .block), ("rr-ignore", .ignore), ("rr-mask", .mask), ("rr-unmask", .unmask)]
    }

    nonisolated(unsafe) static let classKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
    nonisolated(unsafe) static let imageUrlKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))

    /// The markers on a view. Empty for a view with none.
    static func words(of view: UIView) -> Words {
        guard let text = view.rrClass, !text.isEmpty else { return [] }
        return words(in: text)
    }

    /// The markers a text names. Words are matched as they are written: in lowercase.
    static func words(in text: String) -> Words {
        var found: Words = []
        for word in text.split(whereSeparator: \.isWhitespace) {
            if let match = Words.names.first(where: { $0.0 == word }) { found.insert(match.1) }
        }
        return found
    }

    /// Adds a word to the view's `rrClass`, or takes it off.
    static func set(_ word: Words, _ on: Bool, on view: UIView) {
        guard let name = Words.names.first(where: { $0.1 == word })?.0 else { return }
        var words = (view.rrClass ?? "").split(whereSeparator: \.isWhitespace).map(String.init).filter { $0 != name }
        if on { words.append(name) }
        view.rrClass = words.isEmpty ? nil : words.joined(separator: " ")
    }

    /// The address an image view's picture was loaded from, as the marker gave it.
    static func imageUrl(of view: UIImageView) -> String? {
        objc_getAssociatedObject(view, imageUrlKey) as? String
    }
}
