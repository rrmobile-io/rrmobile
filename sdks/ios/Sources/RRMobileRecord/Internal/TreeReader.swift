import SwiftUI
import UIKit
import WebKit

struct ReadFailure: Error {
    /// True when the UI is kept in a form the SDK does not know, which reading again cannot change.
    let unreadable: Bool
    let text: String
}

/// Reads the app's windows into wireframes: the tree of UIKit views, and inside each SwiftUI hosting
/// view the list of what SwiftUI last drew (specs/platforms/ios.md#how-a-screen-is-read).
/// Used on the main thread only. It reads no pixels but those of a small one-color picture.
final class TreeReader {
    struct Context {
        /// What the nearest marker, selector or sensitivity mark around the view says.
        var mask: Bool?
        /// Inside a text input, where no text is read: the input's value must not come out as a text.
        var insideInput = false
        /// Inside a search field that holds tokens: the kind of its input. The texts of its tokens are
        /// masked as its value is (specs/platforms/ios.md#inputs, rule 7). Nil everywhere else.
        var tokens: InputKind?
        /// Inside an ignore marker, or a view that `ignoreSelector` matches.
        var ignore = false
        /// True while the one view an unmask marker is on is read: the marker decides before a selector
        /// or SwiftUI's own mark on that view does. Not true for the views inside it.
        var unmaskedItself = false
        /// Inside glass of a bar: the appearance its glyphs are drawn in, which is the window's and not the view's.
        var appearance: UITraitCollection?
        /// Inside a control of UIKit's own that draws parts of itself with pictures: those are left out,
        /// and the control's reader records what they show.
        var leavesPicturesOut = false
        /// Inside a wheel: its rows are read where they are on the screen, and fade as the wheel fades them.
        var wheel: UIPickerView?
        /// Inside one of UIKit's controls, pickers or bars, and not in a view of the app's inside it: a
        /// plain view there is UIKit's, and so are its layers (specs/feature-specs/009-uikit.md, rule 12).
        var insideUIKitPart = false
        /// Inside effects of SwiftUI's that change the color of what is drawn in them, from the outside in.
        var filters: [DrawnText.Filter] = []
    }

    let options: RecordOptions
    let ids: IDStore
    let pictures: Pictures
    private let texts = TextReader.Cache()
    /// The text of each drawing that was read, kept while SwiftUI keeps the drawing.
    private let drawings = NSMapTable<AnyObject, DrawnRead>.weakToStrongObjects()
    /// The drawings that are too long to be a text, by the ID of their wireframe.
    private var longDrawings: Set<Int> = []
    private var listPath: [String]?
    private var rightToLeft = false
    private var screenScale: CGFloat = 3
    /// Where the key window is on the screen, in this reading.
    private var keyOrigin = CGPoint.zero
    /// Whether the hosting view that is being read is in the dark appearance.
    private var dark = false
    /// The hosting views of the app's SwiftUI that the last reading met: the meta event's toolkit
    /// (specs/feature-specs/009-uikit.md, rule 22). Held weakly, so a screen that has gone is not kept.
    private let swiftUIHosts = NSHashTable<UIView>.weakObjects()

    /// Whether the last reading met a hosting view of the app's SwiftUI.
    var sawSwiftUI: Bool { swiftUIHosts.anyObject != nil }

    /// Whether the last reading met a hosting view of the app's SwiftUI inside a view, or anywhere
    /// when there is no view.
    func sawSwiftUI(inside view: UIView?) -> Bool {
        guard let view else { return sawSwiftUI }
        return swiftUIHosts.allObjects.contains { $0.isDescendant(of: view) }
    }

    /// The texts laid out so far, for the readers in other files.
    var textCache: TextReader.Cache { texts }
    /// Whether the window that is read is laid out from right to left.
    var rightToLeftReading: Bool { rightToLeft }

    init(options: RecordOptions, ids: IDStore, pictures: Pictures) {
        self.options = options
        self.ids = ids
        self.pictures = pictures
    }

    // MARK: Windows

    /// The app's own windows in the scene in front, from back to front, and the key one among them.
    static func windows() -> (key: UIWindow, all: [UIWindow])? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first(where: { $0.activationState == .foregroundInactive })
            ?? scenes.first else { return nil }
        let own = scene.windows.filter {
            !$0.isHidden && $0.alpha > 0.01 && $0.bounds.width > 0 && $0.bounds.height > 0 && !isSystemWindow($0)
        }
        guard let key = own.first(where: \.isKeyWindow) ?? own.first else { return nil }
        let ordered = own.enumerated().sorted {
            ($0.element.windowLevel.rawValue, $0.offset) < ($1.element.windowLevel.rawValue, $1.offset)
        }.map(\.element)
        return (key, ordered)
    }

    /// Windows that iOS puts up itself, such as the keyboard's, are not recorded.
    static func isSystemWindow(_ window: UIWindow) -> Bool {
        let name = String(describing: type(of: window))
        return name.hasPrefix("UITextEffects") || name.hasPrefix("UIRemoteKeyboard") || name.hasPrefix("UIInputWindow")
    }

    func read(key: UIWindow, windows: [UIWindow]) throws -> Node {
        rightToLeft = key.effectiveUserInterfaceLayoutDirection == .rightToLeft
        screenScale = key.screen.scale
        keyOrigin = key.frame.origin
        let root = Node(id: IDStore.root, type: .root, frame: CGRect(origin: .zero, size: key.bounds.size))
        reading += 1
        swiftUIHosts.removeAllObjects()
        webViews.removeAll(keepingCapacity: true)
        defer {
            ids.endReading()
            // What was not read this time is gone from its scrolling view.
            kept = kept.filter { $0.value.reading == reading }
        }
        for window in windows {
            let origin = CGPoint(x: window.frame.minX - key.frame.minX, y: window.frame.minY - key.frame.minY)
            if let node = try view(window, at: origin, context: Context(), collapse: false) {
                root.children.append(node)
            }
        }
        return root
    }

    // MARK: UIKit views

    func view(_ view: UIView, at origin: CGPoint, context: Context, collapse: Bool = true) throws -> Node? {
        guard !view.isHidden, view.alpha > 0.01 else { return nil }
        // A view that is blended into what is under it in a way of its own, such as one that cuts a hole,
        // shows nothing of its own.
        guard view.layer.compositingFilter == nil else { return nil }
        // A view with one side that is turned away shows nothing.
        guard !ReactNative.isTurnedAway(view) else { return nil }
        let size = view.bounds.size
        guard (size.width > 0 && size.height > 0) || ReactNative.showsOutside(view), size.width.isFinite, size.height.isFinite,
              origin.x.isFinite, origin.y.isFinite else { return nil }
        let hosting = TreeReader.isHostingView(view)
        if context.insideInput, hosting || view is UITextView || view is UITextField { return nil }
        // The text of a search token is the one text read inside an input.
        if context.insideInput, view is UILabel, context.tokens == nil || !TreeReader.isTokenLabel(view) { return nil }

        var context = context
        var unmaskedItself = context.unmaskedItself
        context.unmaskedItself = false
        // A React Native view that was handed out again for another element is a new view (feature spec 010, rule 22).
        let id = ReactNative.tag(of: view).map { ids.id(for: view, tag: $0) } ?? ids.id(for: view)
        let node = Node(id: id, type: .view, frame: CGRect(origin: origin, size: size))

        if !Layers.isApples(type(of: view)) {
            context.insideUIKitPart = false
        } else if Layers.isUIKitPart(view) {
            context.insideUIKitPart = true
        }

        // The markers of a UIKit view are words on the view itself (specs/feature-specs/009-uikit.md, rules 5 to 8).
        let words = UIKitMarkers.words(of: view)
        if words.contains(.block) {
            node.type = .placeholder
            node.label = "blocked"
            blockWebViews(in: view)
            return node
        }
        if words.contains(.ignore) { context.ignore = true }
        if words.contains(.mask) {
            // A view that carries both is masked: the safer of the two.
            context.mask = true
            unmaskedItself = false
        } else if words.contains(.unmask) {
            context.mask = false
            unmaskedItself = true
        }

        let (identifier, otherIdentifier) = TreeReader.identifiers(of: view)
        if let identifier {
            // A selector matches a React Native view when it matches either of its identifiers (feature spec 010, rule 12).
            let both = [identifier] + (otherIdentifier.map { [$0] } ?? [])
            func matched(_ selector: [IdentifierMatcher]) -> Bool { selector.contains { matcher in both.contains { matcher.matches($0) } } }
            if matched(options.blockSelector) {
                node.type = .placeholder
                node.label = "blocked"
                blockWebViews(in: view)
                return node
            }
            if !unmaskedItself, matched(options.maskTextSelector) { context.mask = true }
            if matched(options.ignoreSelector) { context.ignore = true }
            node.identifier = identifier
            node.otherIdentifier = otherIdentifier
        }

        // A view that a guest's toolkit draws in, such as Flutter's. Nothing inside it says what the
        // toolkit drew: its guest hands that over, and with no guest it is a placeholder (feature spec
        // 012, rules 10 and 20).
        let guest = Guests.shared.guest(of: view)
        if let toolkit = guest?.traits.label ?? Guests.shared.toolkit(of: view) {
            // A mask or an ignore of this SDK's does not reach what the guest reads. Until it does, a
            // guest's view under one shows nothing of the guest (rule 20).
            let hidden = context.mask == true || context.ignore
            if let guest {
                // The places of the guest's touches are measured in its view (rule 23).
                let inWindow = view.convert(CGPoint.zero, to: nil)
                let window = view.window?.frame.origin ?? keyOrigin
                Guests.shared.place(guest, origin: CGPoint(x: inWindow.x + window.x - keyOrigin.x, y: inWindow.y + window.y - keyOrigin.y), hidden: hidden)
                // The pages of the web views inside it are not recorded while it is hidden.
                Guests.shared.readWebs(guest, hidden: hidden, into: &webViews)
            }
            if let guest, !hidden {
                node.guestKey = guest
                node.natives = try natives(of: guest)
            } else {
                node.type = .placeholder
                node.label = toolkit
                if hidden { Guests.shared.warnHidden(toolkit) } else { Guests.shared.warnNoGuest(toolkit) }
            }
            return node
        }

        if let webView = view as? WKWebView, WebViewRegistry.shared.isRecorded(webView) {
            // Its pages are recorded (feature 004). The page is drawn where the web view is.
            let key = ObjectIdentifier(webView)
            if webViews[key] == nil { webViews[key] = false }
            node.type = .web
            node.webKey = key
            return node
        }
        if let label = TreeReader.placeholderLabel(for: view) {
            node.type = .placeholder
            node.label = label
            return node
        }

        layerStyle(of: view, into: node)
        if let wheel = context.wheel, view is UITableViewCell {
            let middle = view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: wheel)
            let shown = Double(TreeReader.wheelFade(of: wheel, at: middle.y))
            if shown < 0.999 {
                let opacity = (node.style.opacity ?? 1) * shown
                guard opacity > 0.01 else { return nil }
                node.style.opacity = opacity
            }
        }
        if let control = view as? UIControl, !control.isEnabled { node.disabled = true }
        if let backdrop = Blur.backdrop(of: view) {
            if let part = backdrop.part {
                let blurred = Node(id: ids.id(for: part), type: .view, frame: backdrop.partFrame)
                blurred.style.backdropBlur = backdrop.blur
                node.children = [blurred]
            } else if backdrop.blur > 0 {
                node.style.backdropBlur = backdrop.blur
            }
            if let fade = backdrop.fade {
                node.style.backgroundGradient = fade
            } else if node.style.backgroundColor == nil {
                node.style.backgroundColor = backdrop.tint
            }
            if let corner = backdrop.corner, node.style.borderRadius == nil { node.style.borderRadius = [corner] }
            if backdrop.leaf { return collapse ? TreeReader.passing(node) : node }
            if backdrop.bar {
                if node.style.borderRadius == nil { node.style.borderRadius = [min(size.width, size.height) / 2] }
                context.appearance = view.window?.traitCollection
            }
        }

        if hosting {
            if TreeReader.isAppsHostingView(view) { swiftUIHosts.add(view) }
            if let list = try displayList(of: view) {
                dark = view.traitCollection.userInterfaceStyle == .dark
                node.children = try items(of: list, host: id, parent: id, context: context).filter { $0.edge == nil }
            }
        } else if let label = view as? UILabel {
            var string = label.attributedText ?? NSAttributedString(string: label.text ?? "")
            if string.length > 0 {
                node.type = .text
                node.maskDecision = context.mask
                // The text of a search token: the input's kind says how it is masked.
                if context.insideInput { node.inputKind = context.tokens }
                // Some labels of UIKit's own keep beside the string what it is drawn with: a segment's
                // title its color, and from iOS 26 a tab's title and a badge their font as well.
                // A color that stands for the tint, as a chosen tab's title has, is the label's own tint:
                // inside a bar the colors are read in the window's appearance, which has another tint.
                let color = label.textColor.map { $0.isEqual(UIColor.tintColor) ? label.tintColor ?? $0 : $0 }
                let beside: [(NSAttributedString.Key, Any?)] = [(.foregroundColor, color), (.font, label.font)]
                for (key, value) in beside {
                    guard let value else { continue }
                    var bare: [NSRange] = []
                    string.enumerateAttribute(key, in: NSRange(location: 0, length: string.length)) { found, range, _ in
                        if found == nil { bare.append(range) }
                    }
                    if !bare.isEmpty {
                        let whole = NSMutableAttributedString(attributedString: string)
                        for range in bare { whole.addAttribute(key, value: value, range: range) }
                        string = whole
                    }
                }
                var fit = TextReader.Fit(truncation: label.lineBreakMode)
                // A label that shrinks its one line to fit draws it as wide as itself. A text that fits by
                // shrinking is shown whole; one that stops at its smallest scale may still be cut.
                if label.adjustsFontSizeToFitWidth, label.numberOfLines == 1,
                   let scale = TextReader.fittingScale(string, width: size.width, least: label.minimumScaleFactor) {
                    string = TextReader.scaled(string, by: scale)
                    if scale > label.minimumScaleFactor + 0.001 { fit.cut = false }
                }
                // A color with a light and a dark value is read as it is in the label's own appearance.
                let traits = context.appearance ?? view.traitCollection
                traits.performAsCurrent {
                    let shown = TextReader.fill(
                        node, from: string, lineLimit: label.numberOfLines == 0 ? nil : label.numberOfLines,
                        rightToLeft: rightToLeft, alignment: label.textAlignment == .natural ? nil : label.textAlignment,
                        fit: fit, cache: texts, middle: true
                    )
                    if let shown { node.inline = inlineBoxes(in: shown, context: context, traits: traits) }
                }
                return node
            }
        } else if let field = view as? UITextField {
            try input(field, node: node, context: context)
            // An unmask marker on the field itself unmasks it, a password field too.
            if words.contains(.unmask), !words.contains(.mask) { (node.ownInput ?? node).unmaskedItself = true }
            return node
        } else if let textView = view as? UITextView {
            if textView.isEditable {
                node.type = .input
                node.value = textView.text ?? ""
                node.focused = textView.isFirstResponder
                node.isPassword = TreeReader.isPassword(secure: textView.isSecureTextEntry, content: textView.textContentType)
                node.inputKind = TreeReader.inputKind(keyboard: textView.keyboardType, returnKey: textView.returnKeyType, search: false, multiline: true)
                node.maskDecision = context.mask
                node.ignored = context.ignore
                if let font = textView.font { TextReader.apply(font, to: &node.style) }
                if let color = textView.textColor { node.style.color = Colors.hex(color, in: view.traitCollection) }
                return node
            }
            if let string = textView.attributedText, string.length > 0 {
                return try shownText(of: textView, string: TreeReader.withLinkLook(string, of: textView), node: node, context: context)
            }
        } else if let toggle = view as? UISwitch {
            node.type = .switchControl
            node.checked = toggle.isOn
            node.ignored = context.ignore
            node.style = Style()
            node.children = try switchParts(of: toggle, node: node, context: context)
            return node
        } else if let slider = view as? UISlider {
            node.type = .slider
            node.number = Double(slider.value)
            node.minimum = Double(slider.minimumValue)
            node.maximum = Double(slider.maximumValue)
            node.ignored = context.ignore
            node.style = Style()
            node.children = try sliderParts(of: slider, node: node, context: context)
            return node
        } else if let progress = view as? UIProgressView {
            node.type = .progress
            node.shape = "linear"
            node.number = Double(progress.progress)
            node.children = try progressParts(of: progress, node: node, context: context)
            // A bar that holds nothing is drawn by the replay, which has no use for the bar's own style.
            if node.children.isEmpty { node.style = Style() }
            return node
        } else if let spinner = view as? UIActivityIndicatorView {
            guard spinner.isAnimating || !spinner.hidesWhenStopped else { return nil }
            node.children = spinnerParts(of: spinner, node: node, context: context)
            // A replay turns a round progress that shows no amount. A spinner that stands still is
            // recorded as the picture it shows.
            if spinner.isAnimating || node.children.isEmpty {
                node.type = .progress
                node.shape = "circular"
            }
            if node.children.isEmpty { node.style = Style() }
            return node
        } else if let segmented = view as? UISegmentedControl, let parts = try segments(of: segmented, node: node, context: context) {
            node.children = parts
            return node
        } else if view is UIControl, UIKitNames.inherits(view, from: UIKitNames.appleButton) {
            appleButton(view, node: node, context: context)
            return node
        } else if let paste = view as? UIPasteControl {
            pasteControl(paste, node: node, context: context)
            return node
        } else if let stepper = view as? UIStepper {
            node.children = try stepperParts(of: stepper, context: context)
            return node
        } else if let well = view as? UIColorWell {
            // The ring around the chosen color is a picture. A ring in the same colors stands for it.
            var inner = context
            inner.leavesPicturesOut = true
            node.children = try children(of: well, context: inner)
            if !TreeReader.ownPictures(in: well).isEmpty {
                node.style.backgroundGradient = TreeReader.colorWellRing
                node.style.borderRadius = [min(size.width, size.height) / 2]
            }
            return node
        } else if UIKitNames.inherits(view, from: UIKitNames.searchBarBackground), let bar = TreeReader.searchBar(around: view), bar.backgroundImage == nil {
            // The background of a search bar is a picture UIKit makes itself. It is the bar's tint, when
            // the app gave it one, and is left out otherwise (specs/platforms/ios.md#controls, rule 17).
            guard (view as? UIImageView)?.image != nil, bar.searchBarStyle != .minimal,
                  let tint = bar.barTintColor, let hex = Colors.hex(tint, in: context.appearance ?? view.traitCollection),
                  Colors.alpha(of: hex) > 0 else { return nil }
            node.style.backgroundColor = hex
            return node
        } else if let wheel = view as? UIPickerView {
            var inner = context
            inner.wheel = wheel
            node.children = try children(of: wheel, context: inner)
        } else if let imageView = view as? UIImageView, let image = imageView.image {
            node.type = .image
            switch imageView.contentMode {
            case .scaleToFill, .redraw: node.fit = "fill"
            case .scaleAspectFill: node.fit = "cover"
            default: break
            }
            let template = image.renderingMode == .alwaysTemplate || (image.renderingMode == .automatic && image.isSymbolImage)
            if context.leavesPicturesOut, !template { return nil }
            node.isOneColor = template
            node.maskDecision = context.mask
            let traits = context.appearance ?? view.traitCollection
            let color = TreeReader.vibrantColor(of: imageView) ?? imageView.tintColor ?? .label
            if template, context.mask != true, let mask = image.cgImage, let tint = Colors.hex(color, in: traits) {
                node.src = picture(mask: mask, tint: color.resolvedColor(with: traits).cgColor, tintHex: tint, box: size)
            }
            // The image URL marker of a UIKit image view goes to any picture but a small one in one color,
            // which has its pixels: a tinted picture larger than an icon has its URL (specs/feature-specs/009-uikit.md, rule 11).
            // A picture of expo-image's has the address of its source (feature spec 010, rule 27).
            if node.src == nil, !(template && fitsIcon(size)),
               let address = UIKitMarkers.imageUrl(of: imageView).flatMap(TreeReader.networkAddress) ?? ReactNative.expoImageUrl(of: imageView) {
                node.src = address
                node.hasNetworkSrc = true
            }
            return node
        } else if let scroll = view as? UIScrollView, context.wheel == nil {
            let inset = scroll.adjustedContentInset
            let position = CGPoint(x: max(0, scroll.contentOffset.x + inset.left), y: max(0, scroll.contentOffset.y + inset.top))
            node.scroll = position
            node.contentSize = TreeReader.contentSize(of: scroll)
            // The bars that show how far the view has scrolled lie over its content.
            var bars: [Node] = []
            node.children = try children(of: view, context: context, content: CGPoint(x: inset.left, y: inset.top), bars: &bars)
            for bar in bars {
                bar.frame.origin.x -= position.x
                bar.frame.origin.y -= position.y
            }
            let over = staying(in: node) + bars
            if !over.isEmpty { return TreeReader.held(node, with: over) }
        } else if let paragraph = ReactNative.paragraph(of: view), let string = ReactNative.attributedText(of: paragraph) {
            // The text of a React Native <Text>, which this content view draws in code: a text, and no
            // drawing (feature spec 010, rules 9 to 11). An empty one shows nothing.
            guard string.length > 0 else { return nil }
            return paragraphText(string, of: paragraph, in: view, node: node, context: context)
        } else if let items = try tabBarItems(of: view, node: node, context: context) {
            node.children = items
        } else {
            // A view of its own: what its layer draws, its drawing in code, and the layers the app added
            // among its subviews (specs/feature-specs/009-uikit.md, rules 12 to 21).
            try ownLayer(of: view, node: node, context: context)
            if node.children.isEmpty, let mask = view.layer.mask, TreeReader.holdsNothing(view.layer),
               let letters = letters(of: mask, filling: node, box: view.bounds, context: context, traits: context.appearance ?? view.traitCollection) {
                // A view cut to the letters of a text (specs/feature-specs/009-uikit.md, rule 15).
                node.children = [letters]
            } else {
                node.children += try children(of: view, context: context, layers: Layers.isApps(view) && !context.insideUIKitPart)
            }
            // A React Native <Text> cuts what it draws at its box, where a text that fits shows nothing
            // of it: only a text that was cut short, or one whose letters are taller than its lines, is
            // recorded as cut (feature spec 010, rule 9). The replay lays the text out again, and a
            // line of it may come out a little wider.
            if node.style.clip, ReactNative.isParagraph(view), node.style.borderRadius == nil,
               !node.children.contains(where: { $0.type != .text || $0.wholeText != nil || $0.style.clip || TreeReader.lettersLeaveLines($0) }) {
                node.style.clip = false
            }
            // The identifiers of a React Native <Text> are its text's, on which a keyword masks it
            // (specs/platforms/ios.md#identifiers, rule 7).
            if node.identifier != nil, ReactNative.isParagraph(view),
               node.children.contains(where: { $0.type == .text && $0.identifier == node.identifier }) {
                node.identifier = nil
                node.otherIdentifier = nil
            }
        }
        return collapse ? TreeReader.passing(node) : node
    }

    /// The identifier of a view that selectors and keywords are matched against, and for a React Native
    /// view its second one: its `accessibilityIdentifier`, which is its `testID` and what the SDK's own
    /// identifier marker sets, then its `nativeID` (specs/platforms/ios.md#identifiers, feature spec 010,
    /// rules 15 and 16). The second is nil when the view has one identifier, or two that are equal.
    static func identifiers(of view: UIView) -> (String?, String?) {
        var identifier = view.accessibilityIdentifier.flatMap { $0.isEmpty ? nil : $0 }
        // UIKit gives the view of a symbol the symbol's name. That is not an identifier of the developer's.
        if let image = (view as? UIImageView)?.image, image.accessibilityIdentifier == identifier { identifier = nil }
        // SwiftUI gives some of its UIKit views the name of a class of its own.
        if identifier?.hasPrefix("_Tt") == true { identifier = nil }
        guard let nativeId = ReactNative.nativeId(of: view), nativeId != identifier else { return (identifier, nil) }
        guard let identifier else { return (nativeId, nil) }
        return (identifier, nativeId)
    }

    /// The text of a React Native paragraph, read from its `attributedText` and laid out again in the
    /// box its content view draws it in: inside the paragraph's padding, as large as React Native laid
    /// it out (feature spec 010, rule 9). React Native keeps the number of lines and how a text is cut
    /// short where they cannot be read: the box holds only the lines React Native showed, and a text
    /// that does not fit is cut at its end with an ellipsis, as React Native cuts it unless told otherwise.
    /// A view inside the text keeps its room among the letters, and is read as one of the paragraph's
    /// subviews (rule 10).
    /// True for a text whose lines are lower than its letters, such as a large text on a small line
    /// height: its letters reach above its first line and below its last.
    static func lettersLeaveLines(_ text: Node) -> Bool {
        guard let lineHeight = text.style.lineHeight, lineHeight > 0, let size = text.style.fontSize else { return false }
        return lineHeight < size
    }

    private func paragraphText(_ string: NSAttributedString, of paragraph: UIView, in textView: UIView, node: Node, context: Context) -> Node {
        let box = ReactNative.drawingFrame(of: textView) ?? CGRect(origin: .zero, size: textView.bounds.size)
        node.type = .text
        node.frame = CGRect(x: node.frame.minX + box.minX, y: node.frame.minY + box.minY, width: box.width, height: box.height)
        node.maskDecision = context.mask
        // A keyword masks the text when it is a word of one of the paragraph's identifiers (rules 11 and 12).
        let (identifier, otherIdentifier) = TreeReader.identifiers(of: paragraph)
        if node.identifier == nil, let identifier {
            node.identifier = identifier
            node.otherIdentifier = otherIdentifier
        }
        let traits = context.appearance ?? textView.traitCollection
        // What the React Native SDK read of the paragraph, where an app has it: the lines the text may
        // take, where it is cut short, and whether it shrinks to fit.
        let told = paragraph.drawnParagraph
        let lineLimit = told.flatMap { $0.lineLimit > 0 ? $0.lineLimit : nil }
        traits.performAsCurrent {
            var string = string
            var fit = TextReader.Fit(truncation: told?.truncation ?? .byTruncatingTail)
            if let told, told.shrinksToFit {
                var largest: CGFloat = 0
                string.enumerateAttribute(.font, in: NSRange(location: 0, length: string.length)) { value, _, _ in
                    if let font = value as? UIFont { largest = max(largest, font.pointSize) }
                }
                // React Native's smallest size: the one the app set, or its scale of the largest font, and never under 4 points.
                let leastSize = told.minimumFontSize ?? max((told.minimumFontScale ?? 0) * largest, 4)
                if let scale = texts.fittingScale(string, size: box.size, lineLimit: lineLimit, leastSize: leastSize) {
                    string = TextReader.scaled(string, by: scale, fontsOnly: true, leastSize: leastSize)
                    // A text that fits by shrinking is shown whole.
                    if scale * largest > leastSize + 0.01 { fit.cut = false }
                }
            }
            let shown = TextReader.fill(node, from: string, lineLimit: lineLimit, rightToLeft: rightToLeft, fit: fit, cache: texts)
            if let shown { node.inline = ReactNative.inlineRoom(in: shown) }
        }
        return node
    }

    /// A text view that shows text is a view that scrolls. Its text lies inside the insets of its text
    /// container, and the views the app put in the text view lie over the text
    /// (specs/feature-specs/009-uikit.md, rules 26 to 29).
    private func shownText(of textView: UITextView, string full: NSAttributedString, node: Node, context: Context) throws -> Node {
        let inset = textView.adjustedContentInset
        let content = CGPoint(x: inset.left, y: inset.top)
        let position = CGPoint(x: max(0, textView.contentOffset.x + inset.left), y: max(0, textView.contentOffset.y + inset.top))
        node.scroll = position
        node.contentSize = TreeReader.contentSize(of: textView)
        let container = textView.textContainer
        let margins = textView.textContainerInset
        let padding = container.lineFragmentPadding
        var string = full
        // A text container that is one of several shows its own part of the text (rule 28). Only a text
        // view on TextKit 1 can have several. Asking one on TextKit 2 for its layout manager would move
        // it to TextKit 1.
        if textView.textLayoutManager == nil {
            let layout = textView.layoutManager
            if layout.textContainers.count > 1 {
                let characters = layout.characterRange(forGlyphRange: layout.glyphRange(for: container), actualGlyphRange: nil)
                guard characters.location != NSNotFound, NSMaxRange(characters) <= full.length else { return node }
                string = full.attributedSubstring(from: characters)
            }
        }
        let given = container.size.width
        let width = given > 0 && given.isFinite ? given : textView.bounds.width - margins.left - margins.right
        var height = max(textView.contentSize.height, textView.bounds.height) - margins.top - margins.bottom
        if container.size.height > 0, container.size.height.isFinite { height = min(height, container.size.height) }
        let origin = CGPoint(x: content.x + margins.left, y: content.y + margins.top)
        let traits = context.appearance ?? textView.traitCollection
        let limit = container.maximumNumberOfLines
        if string.length > 0, width > 2 * padding {
            if container.exclusionPaths.isEmpty {
                // Rule 26: the box the lines are laid out in, inside the inset and the padding of each line.
                let text = part("text", of: node, frame: CGRect(x: origin.x + padding, y: origin.y, width: width - 2 * padding, height: max(0, height)))
                text.type = .text
                text.maskDecision = context.mask
                // A text view scrolls what does not fit its height. It cuts the text only at a number of lines.
                let fit = TextReader.Fit(truncation: container.lineBreakMode, cutsAtHeight: false)
                traits.performAsCurrent {
                    let shown = TextReader.fill(text, from: string, lineLimit: limit == 0 ? nil : limit, rightToLeft: rightToLeft, fit: fit, cache: texts)
                    if let shown { text.inline = inlineBoxes(in: shown, context: context, traits: traits) }
                    TextReader.addLeading(to: text, of: string)
                }
                node.children.append(text)
            } else {
                // Rule 27: text that flows around the container's exclusion paths is a text for each run of
                // lines that begin and end in the same places.
                for (index, block) in TextReader.blocks(of: string, width: width, like: container).enumerated() {
                    let text = part("text", index, of: node, frame: block.frame.offsetBy(dx: origin.x, dy: origin.y))
                    text.type = .text
                    text.maskDecision = context.mask
                    let paragraph = string.attribute(.paragraphStyle, at: block.range.location, effectiveRange: nil) as? NSParagraphStyle
                    let side = paragraph.map { TextReader.side($0.alignment, rightToLeft: rightToLeft) }
                    traits.performAsCurrent {
                        let shown = string.attributedSubstring(from: block.range)
                        TextReader.fill(text, shown: shown, lineBreaks: block.lineBreaks, side: side, rightToLeft: rightToLeft)
                        text.inline = inlineBoxes(in: shown, context: context, traits: traits)
                        TextReader.addLeading(to: text, of: shown)
                    }
                    node.children.append(text)
                }
            }
        }
        // The views the app put in the text view lie over its text. UIKit's own views inside it, which
        // draw the text and the selection, are left out.
        var bars: [Node] = []
        node.children += try children(of: textView, context: context, content: content, bars: &bars, except: TreeReader.isTextViewsOwn)
        for bar in bars {
            bar.frame.origin.x -= position.x
            bar.frame.origin.y -= position.y
        }
        return bars.isEmpty ? node : TreeReader.held(node, with: bars)
    }

    /// The pictures a text holds among its letters as text attachments, each in an inline box on its
    /// U+FFFC character (specs/platforms/ios.md#text, rule 19). A picture in one color, such as a
    /// symbol, is drawn in the color of the text around it; any other picture is an empty image box.
    func inlineBoxes(in shown: NSAttributedString, context: Context, traits: UITraitCollection) -> [InlineBox]? {
        var boxes: [InlineBox] = []
        let characters = shown.string as NSString
        shown.enumerateAttribute(.attachment, in: NSRange(location: 0, length: shown.length)) { value, range, _ in
            guard let attachment = value as? NSTextAttachment else { return }
            for offset in range.location..<NSMaxRange(range) where characters.character(at: offset) == 0xFFFC {
                var size = attachment.bounds.size
                var oneColor = false
                var mask: CGImage?
                var tint: (color: CGColor, hex: String)?
                if let image = attachment.image {
                    if size.width <= 0 || size.height <= 0 { size = image.size }
                    oneColor = image.renderingMode == .alwaysTemplate || (image.renderingMode == .automatic && image.isSymbolImage)
                    mask = image.cgImage
                    // A symbol is drawn in the color of the letters around it.
                    let color = (shown.attribute(.foregroundColor, at: offset, effectiveRange: nil) as? UIColor) ?? .label
                    if let hex = Colors.hex(color, in: traits) { tint = (color.resolvedColor(with: traits).cgColor, hex) }
                } else if let graphics = Reflect.child(attachment, "graphicsImage") {
                    // SwiftUI's own attachment holds the picture as SwiftUI's image items do.
                    let scale = Reflect.child(graphics, "scale") as? CGFloat ?? 0
                    if size.width <= 0 || size.height <= 0, scale > 0, let pixels = Reflect.child(graphics, "unrotatedPixelSize") as? CGSize {
                        size = CGSize(width: pixels.width / scale, height: pixels.height / scale)
                    }
                    if let resolved = Colors.resolved(Reflect.child(graphics, "maskColor")) {
                        oneColor = true
                        let tone = DrawnText.tinted(
                            DrawnText.Tone(red: CGFloat(resolved.red), green: CGFloat(resolved.green), blue: CGFloat(resolved.blue), alpha: CGFloat(resolved.opacity)),
                            by: context.filters, dark: dark
                        )
                        tint = (CGColor(srgbRed: tone.red, green: tone.green, blue: tone.blue, alpha: tone.alpha), tone.hex)
                        mask = Reflect.child(graphics, "contents").flatMap { TreeReader.cgImage(Reflect.enumCase($0).payload) }
                    }
                }
                guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite else { continue }
                let picture = Node(id: ids.id(for: attachment), type: .image, frame: CGRect(origin: .zero, size: size))
                picture.fit = "fill"
                picture.maskDecision = context.mask
                picture.isOneColor = oneColor
                if oneColor, context.mask != true, let mask, let tint {
                    picture.src = self.picture(mask: mask, tint: tint.color, tintHex: tint.hex, box: size)
                }
                // A picture that hangs below the baseline as far as the letters do sits on their bottom.
                let font = shown.attribute(.font, at: offset, effectiveRange: nil) as? UIFont
                let low = font.map { attachment.bounds.minY < 0 && abs(attachment.bounds.minY - $0.descender) < 1 } ?? false
                boxes.append(InlineBox(offset: offset, size: size, verticalAlign: low ? "textBottom" : nil, children: [picture]))
            }
        }
        return boxes.isEmpty ? nil : boxes
    }

    /// How far a scrolling view's content reaches from where its scroll position is counted: the
    /// content, and the room the insets keep at both ends (specs/format/wireframes.md#scrolling, rule 5).
    static func contentSize(of scroll: UIScrollView) -> CGSize? {
        let inset = scroll.adjustedContentInset
        let size = CGSize(
            width: max(scroll.contentSize.width, 0) + inset.left + inset.right,
            height: max(scroll.contentSize.height, 0) + inset.top + inset.bottom
        )
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return nil }
        return size
    }

    /// A text view draws its links in its own link attributes, and in its tint color where those name
    /// none, whatever the string says (specs/platforms/ios.md#text, rule 18).
    static func withLinkLook(_ string: NSAttributedString, of textView: UITextView) -> NSAttributedString {
        var links: [NSRange] = []
        string.enumerateAttribute(.link, in: NSRange(location: 0, length: string.length)) { value, range, _ in
            if value != nil { links.append(range) }
        }
        guard !links.isEmpty else { return string }
        var look = textView.linkTextAttributes ?? [:]
        if look[.foregroundColor] == nil, let tint = textView.tintColor { look[.foregroundColor] = tint }
        guard !look.isEmpty else { return string }
        let out = NSMutableAttributedString(attributedString: string)
        for range in links { out.addAttributes(look, range: range) }
        return out
    }

    /// True for a view UIKit puts inside a text view to draw its text, its selection and the like. A
    /// scroll bar is not one of them.
    static func isTextViewsOwn(_ view: UIView) -> Bool {
        let viewClass: AnyClass = type(of: view)
        guard viewClass != UIView.self, Layers.isApples(viewClass), !UIKitNames.inherits(view, from: UIKitNames.scrollBar) else { return false }
        let name = NSStringFromClass(viewClass)
        return name.hasPrefix("_") || name.hasPrefix("UIText")
    }

    /// What a view's own layer draws, when its class is one the app chose (`layerClass`), and a
    /// placeholder for what the view draws in code. They lie behind the view's subviews
    /// (specs/feature-specs/009-uikit.md, rules 14, 18 and 19).
    private func ownLayer(of view: UIView, node: Node, context: Context) throws {
        let layer = view.layer
        let traits = context.appearance ?? view.traitCollection
        let apps = Layers.isApps(view) && !context.insideUIKitPart
        var draws = apps && Layers.drawsItself(view)
        switch Layers.kind(of: layer, contents: apps && !draws) {
        case .drawing:
            draws = true
        case .gradient:
            gradient(of: layer as! CAGradientLayer, into: node, traits: traits)
        case .shape:
            if let shape = shape(of: layer as! CAShapeLayer, id: node.id, traits: traits) { node.children.append(shape) }
        case .text:
            if let text = text(of: layer as! CATextLayer, id: node.id, context: context, traits: traits) { node.children.append(text) }
        case .picture:
            if let picture = picture(of: layer, id: node.id, context: context) { node.children.append(picture) }
        case .video, .camera:
            let player = part("player", of: node, frame: CGRect(origin: .zero, size: view.bounds.size))
            player.type = .placeholder
            player.label = Layers.kind(of: layer) == .video ? "video" : "camera"
            node.children.append(player)
        default:
            break
        }
        if draws {
            let drawing = part("drawing", of: node, frame: CGRect(origin: .zero, size: view.bounds.size))
            drawing.type = .placeholder
            drawing.label = "drawing"
            node.children.append(drawing)
        }
    }

    private func children(of view: UIView, context: Context, content: CGPoint? = nil, layers: Bool = false) throws -> [Node] {
        if layers, let sublayers = view.layer.sublayers, sublayers.count != view.subviews.count || sublayers.contains(where: { $0.zPosition != 0 }) {
            return try childrenAndLayers(of: view, sublayers: sublayers, context: context)
        }
        var bars: [Node] = []
        let nodes = try children(of: view, context: context, content: content, bars: &bars)
        return nodes + bars
    }

    /// The subviews of a view and the layers the app added among them, in the order Core Animation
    /// draws them (specs/feature-specs/009-uikit.md, rules 3 and 12).
    private func childrenAndLayers(of view: UIView, sublayers: [CALayer], context: Context) throws -> [Node] {
        var nodes: [Node] = []
        let bounds = view.bounds.origin
        let traits = context.appearance ?? view.traitCollection
        // React Native adds a layer for each box shadow, the last of the list first.
        var shadowLayers = 0
        for sublayer in TreeReader.drawOrder(sublayers) {
            let origin = TreeReader.origin(of: sublayer, in: bounds)
            if let sub = sublayer.delegate as? UIView, sub.layer === sublayer {
                guard sub.superview === view, let node = try self.view(sub, at: origin, context: context) else { continue }
                TreeReader.append(node, to: &nodes)
            } else if ReactNative.isBoxShadowLayer(sublayer, of: view), let box = view.drawnBox {
                // The box the React Native SDK gave says what shadow this layer draws (feature spec 010, rule 25).
                let index = box.shadows.count - 1 - shadowLayers
                shadowLayers += 1
                if index >= 0, let shadow = shadow(box.shadows[index], of: box, layer: sublayer, view: view, traits: traits) {
                    nodes.append(shadow)
                }
                continue
            } else if ReactNative.isDrawnByBox(sublayer, of: view) {
                // The box the React Native SDK gave says what these layers draw (feature spec 010, rule 20).
                if sublayer.zPosition == ReactNativeNames.outlineLayerZ, let box = view.drawnBox,
                   let outline = outline(of: box, layer: sublayer, view: view, traits: traits) {
                    nodes.append(outline)
                } else if sublayer.zPosition == ReactNativeNames.borderLayerZ, let box = view.drawnBox,
                          let sides = sides(of: box, layer: sublayer, view: view, traits: traits) {
                    nodes.append(sides)
                }
                continue
            } else if ReactNative.isBorderLayer(sublayer, of: view) {
                // React Native's picture of a border that is not the same all around is no image (feature spec 010, rule 20).
                continue
            } else if let node = layer(sublayer, at: origin, context: context, traits: traits) {
                nodes.append(node)
            }
        }
        return nodes
    }

    /// The same, with the scroll bars of a scrolling view apart.
    private func children(
        of view: UIView, context: Context, content: CGPoint?, bars: inout [Node], except: (UIView) -> Bool = { _ in false }
    ) throws -> [Node] {
        var nodes: [Node] = []
        let bounds = view.bounds.origin
        for sub in view.subviews where !except(sub) {
            let anchor = sub.layer.anchorPoint
            var origin = CGPoint(x: sub.center.x - sub.bounds.width * anchor.x, y: sub.center.y - sub.bounds.height * anchor.y)
            if let content {
                // In a scrolling view the subviews are placed in its content.
                origin.x += content.x
                origin.y += content.y
            } else {
                origin.x -= bounds.x
                origin.y -= bounds.y
            }
            guard let node = try self.view(sub, at: origin, context: context) else { continue }
            if content != nil, UIKitNames.inherits(sub, from: UIKitNames.scrollBar) {
                TreeReader.append(node, to: &bars)
            } else {
                TreeReader.append(node, to: &nodes)
            }
        }
        return nodes
    }

    // MARK: What does not scroll with a scrolling view

    /// Where a child of a scrolling view was when it was last read, how far the view had scrolled then,
    /// and whether the child stays in place on the screen.
    private struct Kept {
        var place: CGPoint
        var scroll: CGPoint
        var stays: Bool
        var reading: Int
    }

    private var kept: [Int: Kept] = [:]

    /// The view that hosts a UIKit view in SwiftUI, while it is read from SwiftUI's display list, which
    /// says how it is turned, scaled and moved.
    private var placedByDisplayList: ObjectIdentifier?
    private var reading = 0
    /// The recorded web views the last reading found, and whether each one is in a blocked view. A web
    /// view's `id` is the one its `web` wireframe has, and its page's events carry.
    private(set) var webViews: [ObjectIdentifier: Bool] = [:]

    /// How far a place may be off, in points, and still count as the same place. A scrolling view moves
    /// by a pixel at least, which is a third of a point on most iPhones.
    static let samePlace: CGFloat = 0.1

    /// Takes out of a scrolling view's children those that kept their place on the screen while the view
    /// scrolled, such as a pinned section header (specs/platforms/ios.md#scrolling, rule 3), and gives
    /// them back at their places in the view's box. A child is known by two readings: between them the
    /// view scrolled, and the child moved in the content by as much. A child that kept its place in the
    /// content scrolls with it. One that did neither stays what it was.
    private func staying(in node: Node) -> [Node] {
        guard let scroll = node.scroll else { return [] }
        let near = TreeReader.samePlace
        var content: [Node] = []
        var over: [Node] = []
        for child in node.children {
            let place = child.frame.origin
            var stays = false
            if let was = kept[child.id] {
                let scrolled = CGPoint(x: scroll.x - was.scroll.x, y: scroll.y - was.scroll.y)
                let moved = CGPoint(x: place.x - was.place.x, y: place.y - was.place.y)
                if abs(scrolled.x) < 2 * near, abs(scrolled.y) < 2 * near {
                    stays = was.stays
                } else if abs(moved.x - scrolled.x) < near, abs(moved.y - scrolled.y) < near {
                    stays = true
                } else if abs(moved.x) < near, abs(moved.y) < near {
                    stays = false
                } else {
                    stays = was.stays
                }
            }
            kept[child.id] = Kept(place: place, scroll: scroll, stays: stays, reading: reading)
            if stays {
                child.frame.origin.x -= scroll.x
                child.frame.origin.y -= scroll.y
                over.append(child)
            } else {
                content.append(child)
            }
        }
        node.children = content
        return over
    }

    /// A scrolling view and what lies over it. The view that holds them is no wireframe: the scrolling
    /// view keeps its parent whether or not something lies over it.
    static func held(_ scrolling: Node, with over: [Node]) -> Node {
        let holder = Node(id: scrolling.id, type: .view, frame: scrolling.frame)
        scrolling.frame.origin = .zero
        over.forEach { $0.floats = true }
        holder.children = [scrolling] + over
        holder.passes = true
        return holder
    }

    /// A segmented control as it says it looks (specs/platforms/ios.md#controls, rule 5). UIKit draws
    /// its track, its lines and its selected segment with stretched pictures, which are left out. Nil
    /// when the app gave the control a background picture of its own, or when its segments are not
    /// where the SDK knows them: the control is then read as any other view.
    private func segments(of control: UISegmentedControl, node: Node, context: Context) throws -> [Node]? {
        guard control.backgroundImage(for: .normal, barMetrics: .default) == nil else { return nil }
        var found: [(view: UIView, frame: CGRect)] = []
        func find(in view: UIView, depth: Int) {
            for sub in view.subviews {
                if UIKitNames.name(of: type(of: sub)) == UIKitNames.segment {
                    found.append((sub, sub.convert(sub.bounds, to: control)))
                } else if depth < 3 {
                    find(in: sub, depth: depth + 1)
                }
            }
        }
        find(in: control, depth: 0)
        guard !found.isEmpty, found.count == control.numberOfSegments else { return nil }
        // From left to right. `selectedSegmentIndex` counts from the side the reading starts on.
        found.sort { $0.frame.minX < $1.frame.minX }
        var selected: Int?
        if found.indices.contains(control.selectedSegmentIndex) {
            let fromRight = control.effectiveUserInterfaceLayoutDirection == .rightToLeft
            selected = fromRight ? found.count - 1 - control.selectedSegmentIndex : control.selectedSegmentIndex
        }

        let traits = context.appearance ?? control.traitCollection
        if node.style.backgroundColor == nil { node.style.backgroundColor = Colors.hex(.tertiarySystemFill, in: traits) }
        var nodes: [Node] = []
        if TreeReader.keepsLines(control) {
            let height = control.bounds.height * TreeReader.segmentLineHeight
            for place in found.indices.dropFirst() where place != selected && place - 1 != selected {
                let middle = (found[place - 1].frame.maxX + found[place].frame.minX) / 2
                let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: place, kind: "line")
                let line = Node(
                    id: ids.id(for: key), type: .view,
                    frame: CGRect(x: middle - 0.5, y: (control.bounds.height - height) / 2, width: 1, height: height)
                )
                line.style.backgroundColor = Colors.hex(.systemFill, in: traits)
                nodes.append(line)
            }
        }
        if let selected {
            let inset = TreeReader.segmentSelectionInset
            let frame = found[selected].frame.insetBy(dx: inset, dy: inset)
            if frame.width > 0, frame.height > 0 {
                let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "selection")
                let selection = Node(id: ids.id(for: key), type: .view, frame: frame)
                let standard: UIColor = traits.userInterfaceStyle == .dark ? .systemGray2 : .white
                if control.selectedSegmentTintColor == nil, node.style.backdropBlur != nil {
                    // On glass, as a search bar's scope bar is from iOS 26, UIKit shows the selection through a lens.
                    selection.style.backgroundColor = Blur.lensTint(dark: traits.userInterfaceStyle == .dark)
                } else {
                    selection.style.backgroundColor = Colors.hex(control.selectedSegmentTintColor ?? standard, in: traits)
                }
                let radius = min((node.style.borderRadius?.max() ?? 0) - inset, min(frame.width, frame.height) / 2)
                if radius > 0 { selection.style.borderRadius = [radius] }
                nodes.append(selection)
            }
        }
        for segment in found {
            if let inside = try view(segment.view, at: segment.frame.origin, context: context) { TreeReader.append(inside, to: &nodes) }
        }
        return nodes
    }

    // MARK: Controls that hold what they show

    /// UIKit's own pictures in a control: the visible image views whose picture is no symbol and has no
    /// one color, with their boxes in the control.
    static func ownPictures(in control: UIView) -> [CGRect] {
        var found: [CGRect] = []
        func look(_ view: UIView) {
            for sub in view.subviews where !sub.isHidden && sub.alpha > 0.01 {
                if let picture = sub as? UIImageView, let image = picture.image, sub.bounds.width > 0, sub.bounds.height > 0,
                   !(image.renderingMode == .alwaysTemplate || (image.renderingMode == .automatic && image.isSymbolImage)) {
                    found.append(sub.convert(sub.bounds, to: control))
                }
                look(sub)
            }
        }
        look(control)
        return found
    }

    /// The parts of a control that the SDK adds for a picture of UIKit's.
    private func part(_ kind: String, _ index: Int = 0, of node: Node, frame: CGRect) -> Node {
        Node(id: ids.id(for: ItemKey(host: node.id, identity: 0, parent: node.id, index: index, kind: kind)), type: .view, frame: frame)
    }

    /// What a switch shows (specs/platforms/ios.md#controls, rule 7): its track is views with colors,
    /// which are read as they are. Its thumb is a view from iOS 26 and a picture before, which a white
    /// circle stands for.
    private func switchParts(of toggle: UISwitch, node: Node, context: Context) throws -> [Node] {
        var inner = context
        inner.leavesPicturesOut = true
        var nodes = try children(of: toggle, context: inner)
        // The picture of the thumb is larger than the switch: it holds the thumb's shadow.
        let height = toggle.bounds.height
        guard let picture = TreeReader.ownPictures(in: toggle).filter({ $0.height >= height }).max(by: { $0.width < $1.width }) else { return nodes }
        let side = height - 2 * TreeReader.thumbInset
        guard side > 0 else { return nodes }
        let thumb = part("thumb", of: node, frame: CGRect(x: picture.midX - side / 2, y: TreeReader.thumbInset, width: side, height: side))
        thumb.style.backgroundColor = Colors.hex(toggle.thumbTintColor ?? .white, in: context.appearance ?? toggle.traitCollection)
        thumb.style.borderRadius = [side / 2]
        thumb.style.shadow = TreeReader.thumbShadow
        if let element = toggle.subviews.first, element.alpha < 1 { thumb.style.opacity = Double(element.alpha) }
        nodes.append(thumb)
        return nodes
    }

    /// What a slider shows (specs/platforms/ios.md#controls, rule 8). From iOS 26 it is views with
    /// colors, which are read as they are. Before, its track and its thumb are pictures, and the SDK
    /// records what the slider says of them: where its track and its thumb are, and its colors.
    private func sliderParts(of slider: UISlider, node: Node, context: Context) throws -> [Node] {
        guard !TreeReader.ownPictures(in: slider).isEmpty else { return try children(of: slider, context: context) }
        let traits = context.appearance ?? slider.traitCollection
        let bounds = slider.bounds
        let trackBox = slider.trackRect(forBounds: bounds)
        let thumbBox = slider.thumbRect(forBounds: bounds, trackRect: trackBox, value: slider.value)
        guard trackBox.width > 0, trackBox.height > 0, thumbBox.width > 0, thumbBox.height > 0 else { return [] }
        // UIKit dims a slider that is not enabled.
        let opacity: Double? = slider.subviews.first.flatMap { $0.alpha < 1 ? Double($0.alpha) : nil }

        let track = part("track", of: node, frame: trackBox)
        track.style.backgroundColor = Colors.hex(slider.maximumTrackTintColor ?? .systemFill, in: traits)
        track.style.borderRadius = [trackBox.height / 2]
        let fromRight = slider.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let filledBox = fromRight
            ? CGRect(x: thumbBox.midX, y: trackBox.minY, width: max(0, trackBox.maxX - thumbBox.midX), height: trackBox.height)
            : CGRect(x: trackBox.minX, y: trackBox.minY, width: max(0, thumbBox.midX - trackBox.minX), height: trackBox.height)
        let filled = part("filled", of: node, frame: filledBox)
        filled.style.backgroundColor = Colors.hex(slider.minimumTrackTintColor ?? slider.tintColor, in: traits)
        filled.style.borderRadius = [trackBox.height / 2]
        let side = min(thumbBox.width, thumbBox.height) - 2 * TreeReader.sliderThumbInset
        let thumb = part("thumb", of: node, frame: CGRect(x: thumbBox.midX - side / 2, y: thumbBox.midY - side / 2, width: side, height: side))
        thumb.style.backgroundColor = Colors.hex(slider.thumbTintColor ?? .white, in: traits)
        thumb.style.borderRadius = [side / 2]
        thumb.style.shadow = TreeReader.thumbShadow
        var nodes = [track]
        if filledBox.width > 0 { nodes.append(filled) }
        if side > 0 { nodes.append(thumb) }
        if let opacity { nodes.forEach { $0.style.opacity = opacity } }
        return nodes
    }

    /// What a stepper shows (specs/platforms/ios.md#controls, rule 9). From iOS 26 UIKit draws it with
    /// SwiftUI, which is read as any display list. Before, its background and the line between its two
    /// buttons are stretched pictures, and the SDK records them as it does for a segmented control.
    private func stepperParts(of stepper: UIStepper, context: Context) throws -> [Node] {
        let pictures = TreeReader.ownPictures(in: stepper)
        var inner = context
        inner.leavesPicturesOut = true
        let nodes = try children(of: stepper, context: inner)
        guard !pictures.isEmpty, let element = stepper.subviews.first,
              let box = nodes.first(where: { $0.id == ids.id(for: element) }) else { return nodes }
        let traits = context.appearance ?? stepper.traitCollection
        box.style.backgroundColor = Colors.hex(.tertiarySystemFill, in: traits)
        // The line is the one picture that is one point wide.
        if let between = pictures.first(where: { $0.width <= 1.5 && $0.minX > 0 && $0.maxX < stepper.bounds.width }) {
            let height = element.bounds.height * TreeReader.segmentLineHeight
            let line = part("line", of: box, frame: CGRect(x: between.midX - 0.5, y: (element.bounds.height - height) / 2, width: 1, height: height))
            line.style.backgroundColor = Colors.hex(.systemFill, in: traits)
            box.children.insert(line, at: 0)
        }
        return nodes
    }

    /// The color of a one-color picture that UIKit draws through a vibrancy effect, as the tab bar of
    /// iOS 17 and 18 draws the picture of an item that is not chosen (specs/platforms/ios.md#controls,
    /// rule 15). Its tint is white, and the effect turns it into a color UIKit does not say. The SDK
    /// records it in the color of the title beside it, and in a gray of its own where there is none.
    /// Nil for any other picture.
    static func vibrantColor(of imageView: UIImageView) -> UIColor? {
        guard imageView.layer.filters?.isEmpty == false, let holder = imageView.superview,
              let effectView = holder.superview as? UIVisualEffectView, effectView.contentView === holder,
              effectView.effect is UIVibrancyEffect else { return nil }
        for case let title as UILabel in holder.subviews {
            if let color = title.textColor { return color }
        }
        return vibrantGray
    }

    /// The SDK's own number, compared with the screen of iOS 17.5 and 18.5 in the light and the dark appearance.
    static let vibrantGray = UIColor(white: 146.0 / 255, alpha: 1)

    /// What the tab bar of iOS 26 shows (specs/platforms/ios.md#controls, rule 14). UIKit keeps every item
    /// twice, as it looks and as it looks when it is chosen, and shows the second copy only through the
    /// lens that lies on the chosen item. The SDK records the lens as a capsule, and every item once:
    /// the chosen copy of an item whose middle is in the lens, and the other copy of every other item.
    /// Nil for any other view, and for a tab bar that is not built this way, which is read as it is.
    private func tabBarItems(of view: UIView, node: Node, context: Context) throws -> [Node]? {
        guard UIKitNames.name(of: type(of: view)) == UIKitNames.tabBarGlass else { return nil }
        var lens: UIView?, chosen: UIView?, plain: UIView?
        for sub in view.subviews {
            let name = NSStringFromClass(type(of: sub))
            if name == UIKitNames.tabBarLens {
                lens = sub
            } else if name.hasSuffix(UIKitNames.tabBarChosenItems) {
                chosen = sub
            } else if name.hasSuffix(UIKitNames.tabBarItems) {
                plain = sub
            }
        }
        guard let lens, let chosen, let plain else { return nil }
        let shown = { (part: UIView) in !part.isHidden && part.alpha > 0.01 }
        let hole = shown(lens) && shown(chosen) ? lens.frame : .null
        var nodes: [Node] = []
        if !hole.isNull, hole.width > 0, hole.height > 0 {
            let pill = part("lens", of: node, frame: hole)
            pill.style.backgroundColor = Blur.lensTint(dark: view.window?.traitCollection.userInterfaceStyle == .dark)
            pill.style.borderRadius = [min(hole.width, hole.height) / 2]
            nodes.append(pill)
        }
        for sub in view.subviews where sub !== lens {
            guard sub === chosen || sub === plain else {
                if let other = try self.view(sub, at: sub.frame.origin, context: context) { TreeReader.append(other, to: &nodes) }
                continue
            }
            guard shown(sub) else { continue }
            for item in sub.subviews where hole.contains(sub.convert(item.center, to: view)) == (sub === chosen) {
                let origin = sub.convert(item.frame.origin, to: view)
                if let read = try self.view(item, at: origin, context: context) { TreeReader.append(read, to: &nodes) }
            }
        }
        return nodes
    }

    /// What a progress bar shows (specs/platforms/ios.md#controls, rule 12). Its track and the part of it
    /// that is filled are stretched pictures. The SDK leaves them out, and records a view where each one
    /// is, in the colors the bar says. Empty for a bar with a picture of the app's own: the replay draws it.
    private func progressParts(of progress: UIProgressView, node: Node, context: Context) throws -> [Node] {
        guard progress.trackImage == nil, progress.progressImage == nil else { return [] }
        // The track comes first. The filled part is not shown while there is no progress.
        let pictures = TreeReader.ownPictures(in: progress)
        guard let trackBox = pictures.first, trackBox.width > 0, trackBox.height > 0 else {
            var inner = context
            inner.leavesPicturesOut = true
            return try children(of: progress, context: inner)
        }
        let traits = context.appearance ?? progress.traitCollection
        // The bar style has square ends.
        let round = progress.progressViewStyle != .bar
        let track = part("track", of: node, frame: trackBox)
        track.style.backgroundColor = Colors.hex(progress.trackTintColor ?? .systemFill, in: traits)
        if round { track.style.borderRadius = [trackBox.height / 2] }
        var nodes = [track]
        if pictures.count > 1, pictures[1].width > 0, pictures[1].height > 0 {
            let filled = part("filled", of: node, frame: pictures[1])
            filled.style.backgroundColor = Colors.hex(progress.progressTintColor ?? progress.tintColor, in: traits)
            if round { filled.style.borderRadius = [min(pictures[1].width, pictures[1].height) / 2] }
            nodes.append(filled)
        }
        return nodes
    }

    /// What a spinner shows (specs/platforms/ios.md#controls, rule 13). It is sixteen pictures that UIKit
    /// shows one after the other. The SDK reads none of them, and records one drawing in their place:
    /// eight spokes in the spinner's color, the first one strong and the ones behind it fading. Empty
    /// when the spinner keeps no picture: the replay then draws a spinner of its own.
    private func spinnerParts(of spinner: UIActivityIndicatorView, node: Node, context: Context) -> [Node] {
        guard let box = TreeReader.ownPictures(in: spinner).first, box.width > 0, box.height > 0,
              let color = spinner.color else { return [] }
        let traits = context.appearance ?? spinner.traitCollection
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return [] }
        let shape = TreeReader.spokes(side: min(box.width, box.height))
        let middle = CGPoint(x: box.width / 2, y: box.height / 2)
        func number(_ value: CGFloat) -> String {
            let rounded = r2(value)
            return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
        }
        var paths: [JSONValue] = []
        for (index, strength) in TreeReader.spokeStrengths.enumerated() {
            // From the top, clockwise. A spoke is a line with round ends.
            let angle = CGFloat(index) * 2 * .pi / CGFloat(TreeReader.spokeStrengths.count)
            let from = shape.from + shape.width / 2, to = shape.to - shape.width / 2
            let data = "M" + number(middle.x + from * sin(angle)) + " " + number(middle.y - from * cos(angle))
                + "L" + number(middle.x + to * sin(angle)) + " " + number(middle.y - to * cos(angle))
            paths.append([
                "type": "path", "d": .string(data),
                "stroke": .string(Colors.hex(red: red, green: green, blue: blue, alpha: alpha * strength)),
                "strokeWidth": .number(r2(shape.width)), "lineCap": "round",
            ])
        }
        let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "spokes")
        let picture = Node(id: ids.id(for: key), type: .image, frame: box)
        picture.fit = "fill"
        picture.vector = ["width": .number(r2(box.width)), "height": .number(r2(box.height)), "children": .array(paths)]
        return [picture]
    }

    /// How strong each of a spinner's eight spokes is, from the top and clockwise: the one at the top is
    /// the strongest, and the three behind it fade. As UIKit's own pictures have them.
    static let spokeStrengths: [CGFloat] = [0.85, 0.27, 0.27, 0.27, 0.27, 0.42, 0.56, 0.71]

    /// Where a spinner's spokes begin and end, counted from its middle, and how wide they are. UIKit
    /// has three sizes of spinner, 14, 20 and 37 points, and each has numbers of its own. The SDK's own
    /// numbers, compared with the screen.
    static func spokes(side: CGFloat) -> (from: CGFloat, to: CGFloat, width: CGFloat) {
        let known: (side: CGFloat, from: CGFloat, to: CGFloat, width: CGFloat)
        switch side {
        case ..<17: known = (14, 2.9, 7, 2)
        case ..<28.5: known = (20, 3.3, 9.95, 2.65)
        default: known = (37, 5.5, 17.1, 4.1)
        }
        let scale = side / known.side
        return (known.from * scale, known.to * scale, known.width * scale)
    }

    /// How far inside a switch its thumb is, and how far inside the box a slider gives its thumb.
    /// The shadow under a thumb. The SDK's own numbers, compared with the screen.
    static let thumbInset: CGFloat = 2
    static let sliderThumbInset: CGFloat = 1.5
    static let thumbShadow = Shadow(color: "#00000026", offsetX: 0, offsetY: 3, blur: 8)

    /// The ring of a color well. The well's own ring goes around through all colors, and the format has
    /// no gradient that goes around: this one runs from the left to the right through the colors of
    /// the ring's upper half, as the screen showed them.
    static let colorWellRing = Gradient(
        linear: true,
        stops: [
            GradientStop(offset: 0, color: "#4de889"), GradientStop(offset: 0.25, color: "#aae449"),
            GradientStop(offset: 0.5, color: "#e3e349"), GradientStop(offset: 0.75, color: "#e8bd4a"),
            GradientStop(offset: 1, color: "#e84f49"),
        ],
        from: CGPoint(x: 0, y: 0.5), to: CGPoint(x: 1, y: 0.5)
    )

    /// How much of a row a wheel shows at a height: the wheel lays a layer over its rows that keeps
    /// of them only as much as the layer is opaque, less towards the top and the bottom.
    static func wheelFade(of wheel: UIPickerView, at y: CGFloat) -> CGFloat {
        guard let fade = fadeLayer(in: wheel.layer, depth: 0), let colors = fade.colors, colors.count >= 2 else { return 1 }
        let box = fade.convert(fade.bounds, to: wheel.layer)
        guard box.height > 0 else { return 1 }
        let alphas = colors.map { color -> CGFloat in
            // A layer's colors are typed as anything. The cast is checked by the line before it.
            guard CFGetTypeID(color as CFTypeRef) == CGColor.typeID else { return 1 }
            return (color as! CGColor).alpha
        }
        let places = fade.locations?.map { CGFloat(truncating: $0) } ?? alphas.indices.map { CGFloat($0) / CGFloat(alphas.count - 1) }
        guard places.count == alphas.count else { return 1 }
        let at = min(max((y - box.minY) / box.height, 0), 1)
        guard let next = places.firstIndex(where: { $0 >= at }) else { return alphas[alphas.count - 1] }
        guard next > 0, places[next] > places[next - 1] else { return alphas[next] }
        let part = (at - places[next - 1]) / (places[next] - places[next - 1])
        return alphas[next - 1] + (alphas[next] - alphas[next - 1]) * part
    }

    /// The layer a wheel fades its rows with: a gradient that is laid over them with a filter.
    private static func fadeLayer(in layer: CALayer, depth: Int) -> CAGradientLayer? {
        for sub in layer.sublayers ?? [] {
            if let gradient = sub as? CAGradientLayer, gradient.compositingFilter != nil { return gradient }
            if depth < 2, let found = fadeLayer(in: sub, depth: depth + 1) { return found }
        }
        return nil
    }

    /// How far inside its segment the selected segment is drawn, and how much of the control's height
    /// a line between two segments covers. The SDK's own numbers, compared with the screen.
    static let segmentSelectionInset: CGFloat = 2
    static let segmentLineHeight: CGFloat = 0.54

    /// Whether UIKit keeps pictures for the lines between the segments, which it does before iOS 26:
    /// each picture of the track then holds a picture one point wide.
    static func keepsLines(_ control: UISegmentedControl) -> Bool {
        control.subviews.contains { track in
            track is UIImageView && UIKitNames.name(of: type(of: track)) != UIKitNames.segment
                && track.subviews.contains { $0 is UIImageView && $0.bounds.width > 0 }
        }
    }

    /// The Sign in with Apple button as it says it looks (specs/platforms/ios.md#controls, rule 6). It is
    /// one picture, which is not read: its color comes from its style, its title from its accessibility label.
    private func appleButton(_ button: UIView, node: Node, context: Context) {
        let traits = context.appearance ?? button.traitCollection
        let style = Reflect.integer(UIKitNames.appleButtonStyle, of: button)
        let black: Bool
        switch style {
        case 2: black = true
        case 0, 1: black = false
        default: black = traits.userInterfaceStyle != .dark
        }
        let size = node.frame.size
        node.style.backgroundColor = black ? "#000000" : "#ffffff"
        if style == 1 {
            node.style.borderWidth = 1
            node.style.borderColor = "#000000"
        }
        let radius = min(TreeReader.appleButtonRadius(button), min(size.width, size.height) / 2)
        if radius > 0 { node.style.borderRadius = [radius] }

        guard let title = button.accessibilityLabel, !title.isEmpty else { return }
        let font = UIFont.systemFont(ofSize: (size.height * TreeReader.appleButtonTitleSize * 2).rounded() / 2, weight: .semibold)
        let string = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: black ? UIColor.white : UIColor.black])
        let measured = string.size()
        let width = min(measured.width.rounded(.up), size.width), height = min(measured.height.rounded(.up), size.height)
        let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "title")
        let text = Node(
            id: ids.id(for: key), type: .text,
            frame: CGRect(x: ((size.width - width) / 2).rounded(), y: ((size.height - height) / 2).rounded(), width: width, height: height)
        )
        text.maskDecision = context.mask
        TextReader.fill(
            text, from: string, lineLimit: 1, rightToLeft: rightToLeft, alignment: .center,
            fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts
        )
        node.children = [text]
    }

    /// A paste control as its configuration says it looks (specs/platforms/ios.md#controls, rule 16). The
    /// system draws it in another process, and nothing inside it can be read: its colors and corners come
    /// from its configuration, its title is UIKit's word for Paste, and its picture the symbol it shows.
    private func pasteControl(_ control: UIPasteControl, node: Node, context: Context) {
        let traits = context.appearance ?? control.traitCollection
        let configuration = control.configuration
        let size = node.frame.size
        let ink = configuration.baseForegroundColor ?? .white
        if let fill = Colors.hex(configuration.baseBackgroundColor ?? control.tintColor ?? .systemBlue, in: traits), Colors.alpha(of: fill) > 0 {
            node.style.backgroundColor = fill
        }
        // The corners of a button with the same style, as parts of its height.
        let radius: CGFloat = switch configuration.cornerStyle {
        case .capsule: size.height / 2
        case .large: size.height * 0.25
        case .small: size.height * 0.125
        case .fixed: configuration.cornerRadius
        default: size.height * 0.175
        }
        let corner = min(radius, min(size.width, size.height) / 2)
        if corner > 0 { node.style.borderRadius = [corner] }
        // UIKit dims the view that shows the control while there is nothing it can paste.
        if let slot = control.subviews.first, slot.alpha < 0.999 {
            node.style.opacity = (node.style.opacity ?? 1) * Double(slot.alpha)
        }
        node.children = []

        let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits)
        let icon = configuration.displayMode == .labelOnly ? nil
            : UIImage(systemName: TreeReader.pasteSymbol, withConfiguration: UIImage.SymbolConfiguration(font: font, scale: .small))
        let title = configuration.displayMode == .iconOnly ? nil
            : NSAttributedString(string: TreeReader.pasteTitle, attributes: [.font: font, .foregroundColor: ink])
        let measured = title?.size() ?? .zero
        let titleSize = CGSize(width: min(measured.width.rounded(.up), size.width), height: min(measured.height.rounded(.up), size.height))
        let gap: CGFloat = icon != nil && title != nil ? TreeReader.pasteGap : 0
        let start = ((size.width - (icon?.size.width ?? 0) - gap - titleSize.width) / 2).rounded()
        // The picture stands before the title: on its right from right to left.
        let mirrored = control.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let iconX = mirrored ? start + titleSize.width + gap : start
        let titleX = mirrored ? start : start + (icon?.size.width ?? 0) + gap
        if let icon {
            let picture = part("icon", of: node, frame: CGRect(
                x: iconX, y: ((size.height - icon.size.height) / 2).rounded(), width: icon.size.width, height: icon.size.height
            ))
            picture.type = .image
            picture.fit = "fill"
            picture.isOneColor = true
            picture.maskDecision = context.mask
            if context.mask != true, let mask = icon.cgImage, let tint = Colors.hex(ink, in: traits) {
                picture.src = self.picture(mask: mask, tint: ink.resolvedColor(with: traits).cgColor, tintHex: tint, box: icon.size)
            }
            node.children.append(picture)
        }
        if let title {
            let text = part("title", of: node, frame: CGRect(x: titleX, y: ((size.height - titleSize.height) / 2).rounded(), width: titleSize.width, height: titleSize.height))
            text.type = .text
            text.maskDecision = context.mask
            traits.performAsCurrent {
                TextReader.fill(text, from: title, lineLimit: 1, rightToLeft: rightToLeft, fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts)
            }
            node.children.append(text)
        }
    }

    /// The symbol a paste control shows, and the space between it and the title. The SDK's own choice,
    /// compared with the screen on iOS 26.5.
    static let pasteSymbol = "doc.on.clipboard"
    static let pasteGap: CGFloat = 6

    /// UIKit's word for Paste, in the language the app runs in.
    static var pasteTitle: String {
        Bundle(for: UIView.self).localizedString(forKey: "Paste", value: "Paste", table: nil)
    }

    /// The search bar a view of UIKit's own lies in.
    static func searchBar(around view: UIView) -> UISearchBar? {
        var current = view.superview
        while let known = current {
            if let bar = known as? UISearchBar { return bar }
            current = known.superview
        }
        return nil
    }

    /// True for the label that shows the text of a search token.
    static func isTokenLabel(_ view: UIView) -> Bool {
        guard let holder = view.superview else { return false }
        return UIKitNames.inherits(holder, from: UIKitNames.searchToken)
    }

    /// The size of the button's title, as a part of the button's height. The SDK's own number, compared with the screen.
    static let appleButtonTitleSize: CGFloat = 0.36

    /// The button's `cornerRadius`, which is public. The SDK does not link AuthenticationServices, so it asks by name.
    static func appleButtonRadius(_ button: UIView) -> CGFloat {
        guard button.responds(to: NSSelectorFromString("cornerRadius")),
              let radius = button.value(forKey: "cornerRadius") as? NSNumber else { return 0 }
        let value = CGFloat(radius.doubleValue)
        return value.isFinite && value > 0 ? value : 0
    }

    /// Reads a text field into `node`. A field that draws a border or a background, or that holds
    /// pictures beside its text, becomes a box that holds those and the input, so that the input's own
    /// box is where the text is.
    private func input(_ field: UITextField, node: Node, context: Context) throws {
        // What the field shows besides its value. No text is read inside it, but for the texts of a search
        // field's tokens, which are masked as its value is (specs/platforms/ios.md#inputs, rule 7).
        var inner = context
        inner.insideInput = true
        let kind = TreeReader.inputKind(keyboard: field.keyboardType, returnKey: field.returnKeyType, search: field is UISearchTextField, multiline: false)
        let tokens = (field as? UISearchTextField)?.tokens.count ?? 0
        if tokens > 0 { inner.tokens = kind }
        let decorations = try children(of: field, context: inner)
        let bounds = field.bounds
        let textBox = field.textRect(forBounds: bounds)
        let fills = abs(textBox.minX - bounds.minX) < 0.5 && abs(textBox.minY - bounds.minY) < 0.5
            && abs(textBox.width - bounds.width) < 0.5 && abs(textBox.height - bounds.height) < 0.5

        let input: Node
        if decorations.isEmpty, node.style.isEmpty, fills || textBox.width <= 0 || textBox.height <= 0 {
            input = node
        } else {
            let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "input")
            input = Node(id: ids.id(for: key), type: .input, frame: textBox.width > 0 && textBox.height > 0 ? textBox : bounds)
            input.identifier = node.identifier
            input.disabled = node.disabled
            node.identifier = nil
            node.disabled = false
            node.children = decorations + [input]
            node.ownInput = input
        }

        let value = field.text ?? ""
        input.type = .input
        input.value = value
        input.focused = field.isFirstResponder
        input.isPassword = TreeReader.isPassword(secure: field.isSecureTextEntry, content: field.textContentType)
        input.inputKind = kind
        input.maskDecision = context.mask
        input.ignored = context.ignore
        if let font = field.font { TextReader.apply(font, to: &input.style) }
        if let color = field.textColor { input.style.color = Colors.hex(color, in: field.traitCollection) }
        input.style.textAlign = TextReader.side(field.textAlignment, rightToLeft: rightToLeft)

        // A search field that holds tokens shows no placeholder.
        guard value.isEmpty, tokens == 0 else { return }
        var placeholder = field.attributedPlaceholder ?? NSAttributedString(string: field.placeholder ?? "")
        guard placeholder.length > 0 else { return }
        // UIKit draws a placeholder with no color of its own in placeholderText, also when it has a
        // font of its own, as React Native's is when the app sets no placeholderTextColor.
        let noFont = placeholder.attribute(.font, at: 0, effectiveRange: nil) == nil
        let noColor = placeholder.attribute(.foregroundColor, at: 0, effectiveRange: nil) == nil
        if noFont || noColor {
            let styled = NSMutableAttributedString(attributedString: placeholder)
            let all = NSRange(location: 0, length: styled.length)
            if noFont, let font = field.font { styled.addAttribute(.font, value: font, range: all) }
            if noColor {
                styled.addAttribute(.foregroundColor, value: UIColor.placeholderText.resolvedColor(with: field.traitCollection), range: all)
            }
            placeholder = styled
        }
        var box = field.placeholderRect(forBounds: bounds)
        guard box.width > 0, box.height > 0 else { return }
        if input !== node { box = box.offsetBy(dx: -input.frame.minX, dy: -input.frame.minY) }
        let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "placeholder")
        let text = Node(id: ids.id(for: key), type: .text, frame: box)
        text.maskDecision = context.mask
        TextReader.fill(
            text, from: placeholder, lineLimit: 1, rightToLeft: rightToLeft, alignment: field.textAlignment == .natural ? nil : field.textAlignment,
            fit: TextReader.Fit(truncation: .byTruncatingTail), cache: texts
        )
        input.children.append(text)
    }

    static func isPassword(secure: Bool, content: UITextContentType?) -> Bool {
        secure || content == .password || content == .newPassword
    }

    /// The first row that fits, from the top (specs/platforms/ios.md#inputs).
    static func inputKind(keyboard: UIKeyboardType, returnKey: UIReturnKeyType, search: Bool, multiline: Bool) -> InputKind {
        switch keyboard {
        case .emailAddress: return .email
        case .numberPad, .decimalPad, .numbersAndPunctuation: return .number
        case .phonePad, .namePhonePad: return .tel
        case .URL, .webSearch: return .url
        default: break
        }
        if search || returnKey == .search { return .search }
        return multiline ? .textarea : .text
    }

    /// A view that shows content with no structure is a placeholder, labelled by its class.
    static func placeholderLabel(for view: UIView) -> String? {
        var current: AnyClass? = type(of: view)
        while let known = current, known != UIView.self {
            switch NSStringFromClass(known) {
            case "WKWebView": return "web"
            case "MKMapView", "GMSMapView": return "map"
            case "PKCanvasView": return "drawing"
            default: current = known.superclass()
            }
        }
        for layer in [view.layer] + (view.layer.sublayers ?? []) {
            switch NSStringFromClass(type(of: layer)) {
            case "AVPlayerLayer": return "video"
            case "AVCaptureVideoPreviewLayer": return "camera"
            default: break
            }
        }
        return nil
    }

    /// The background, corners and border a view draws itself, as the React Native SDK gave them
    /// (feature spec 010, rule 20). They take the place of what its layer says.
    private func drawn(_ box: DrawnBox, view: UIView, largest: CGFloat, into node: Node) {
        let traits = view.traitCollection
        if let color = box.backgroundColor, let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0 {
            node.style.backgroundColor = hex
        }
        // A gradient over the color, read as any gradient layer is.
        if let gradient = box.backgroundGradient { self.gradient(of: gradient, into: node, traits: traits) }
        if box.cornerRadii.count == 4 {
            let radii = box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0, largest) : 0 }
            if radii.contains(where: { $0 > 0 }) { node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii }
        }
        // A border that is the same on every side is the box's; any other is a drawing (`sides`).
        if let (width, hex) = TreeReader.evenBorder(of: box, traits: traits) {
            node.style.borderWidth = width
            node.style.borderColor = hex
        }
    }

    /// The width and color of a border that is the same on every side and can be seen. Nil when there
    /// is none, or when its sides differ.
    static func evenBorder(of box: DrawnBox, traits: UITraitCollection) -> (CGFloat, String)? {
        guard box.borderWidths.count == 4, box.borderColors.count == 4 else { return nil }
        let width = box.borderWidths[0]
        guard width > 0, width.isFinite, box.borderWidths.allSatisfy({ $0 == width }) else { return nil }
        let colors = box.borderColors.map { $0.flatMap { Colors.hex($0, in: traits) } }
        guard let hex = colors[0], colors.allSatisfy({ $0 == hex }), Colors.alpha(of: hex) > 0 else { return nil }
        return (width, hex)
    }

    /// A border whose sides differ, as React Native draws it: each side from the outer edge to the
    /// inner one, in its own color, cut to the ring between the two edges (feature spec 010, rule 20).
    /// Nil when the border is the same all around, or none of it can be seen.
    private func sides(of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection) -> Node? {
        guard box.borderWidths.count == 4, box.borderColors.count == 4, TreeReader.evenBorder(of: box, traits: traits) == nil
        else { return nil }
        let size = view.bounds.size
        guard size.width > 0, size.height > 0 else { return nil }
        let w = box.borderWidths.map { $0.isFinite ? max($0, 0) : 0 }
        let (top, right, bottom, left) = (w[0], w[1], w[2], w[3])
        let width = size.width, height = size.height
        // Where the inner edge's corners are.
        let inner = CGRect(x: left, y: top, width: max(width - left - right, 0), height: max(height - top - bottom, 0))
        let corners: [[CGPoint]] = [
            [CGPoint(x: 0, y: 0), CGPoint(x: width, y: 0), CGPoint(x: inner.maxX, y: inner.minY), CGPoint(x: inner.minX, y: inner.minY)],
            [CGPoint(x: width, y: 0), CGPoint(x: width, y: height), CGPoint(x: inner.maxX, y: inner.maxY), CGPoint(x: inner.maxX, y: inner.minY)],
            [CGPoint(x: width, y: height), CGPoint(x: 0, y: height), CGPoint(x: inner.minX, y: inner.maxY), CGPoint(x: inner.maxX, y: inner.maxY)],
            [CGPoint(x: 0, y: height), CGPoint(x: 0, y: 0), CGPoint(x: inner.minX, y: inner.minY), CGPoint(x: inner.minX, y: inner.maxY)],
        ]
        var paths: [JSONValue] = []
        for side in 0..<4 where w[side] > 0 {
            guard let color = box.borderColors[side], let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0 else { continue }
            let path = CGMutablePath()
            path.addLines(between: corners[side])
            path.closeSubpath()
            guard let data = Pictures.pathData(path) else { continue }
            paths.append(["type": "path", "d": .string(data), "fill": .string(hex)])
        }
        guard !paths.isEmpty else { return nil }
        let largest = min(width, height) / 2
        let radii = box.cornerRadii.count == 4 ? box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0, largest) : 0 } : [0, 0, 0, 0]
        var children: [JSONValue] = paths
        if radii.contains(where: { $0 > 0 }) {
            // Round corners: the sides are cut to the ring, whose inner corners are rounder by less.
            let ring = TreeReader.roundedRect(CGRect(origin: .zero, size: size), radii: radii)
            let innerRadii = [
                max(radii[0] - max(left, top), 0), max(radii[1] - max(right, top), 0),
                max(radii[2] - max(right, bottom), 0), max(radii[3] - max(left, bottom), 0),
            ]
            if inner.width > 0, inner.height > 0 { ring.addPath(TreeReader.roundedRect(inner, radii: innerRadii)) }
            if let clip = Pictures.pathData(ring) {
                children = [["type": "group", "clip": .string(clip), "clipRule": "evenodd", "children": .array(paths)]]
            }
        }
        let node = Node(id: ids.id(for: layer), type: .image, frame: CGRect(origin: .zero, size: size))
        node.fit = "fill"
        node.vector = ["width": .number(r2(width)), "height": .number(r2(height)), "children": .array(children)]
        return node
    }

    /// A rectangle with a radius for each corner: top left, top right, bottom right, bottom left.
    static func roundedRect(_ rect: CGRect, radii: [CGFloat]) -> CGMutablePath {
        let most = min(rect.width, rect.height) / 2
        let r = radii.map { min(max($0, 0), most) }
        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX + r[0], y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r[1], y: rect.minY))
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY + r[1]), radius: r[1])
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r[2]))
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.maxX - r[2], y: rect.maxY), radius: r[2])
        path.addLine(to: CGPoint(x: rect.minX + r[3], y: rect.maxY))
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY - r[3]), radius: r[3])
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r[0]))
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.minX + r[0], y: rect.minY), radius: r[0])
        path.closeSubpath()
        return path
    }

    /// A view's outline, as a box around it that holds only a border (feature spec 010, rule 20).
    /// One box shadow of a React Native view (feature spec 010, rule 25): a box as large as the view
    /// with the shadow, and nothing else. A shadow that is larger than the box all around is a box
    /// that much larger with a border as wide in the shadow's color, and any blur outside it. A shadow
    /// drawn inside the box is not recorded: the format has none.
    private func shadow(_ shadow: DrawnShadow, of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection) -> Node? {
        guard !shadow.inset, let color = shadow.color, let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0,
              [shadow.offsetX, shadow.offsetY, shadow.blur, shadow.spread].allSatisfy(\.isFinite) else { return nil }
        let spread = max(0, shadow.spread)
        let blur = max(0, shadow.blur)
        var frame = CGRect(origin: .zero, size: view.bounds.size)
        guard frame.width > 0, frame.height > 0 else { return nil }
        let node = Node(id: ids.id(for: layer), type: .view, frame: frame)
        if spread > 0 {
            frame = frame.insetBy(dx: -spread, dy: -spread).offsetBy(dx: shadow.offsetX, dy: shadow.offsetY)
            node.frame = frame
            node.style.borderWidth = spread
            node.style.borderColor = hex
            if blur > 0 { node.style.shadow = Shadow(color: hex, offsetX: 0, offsetY: 0, blur: blur) }
        } else {
            guard blur > 0 || shadow.offsetX != 0 || shadow.offsetY != 0 else { return nil }
            node.style.shadow = Shadow(color: hex, offsetX: shadow.offsetX, offsetY: shadow.offsetY, blur: blur)
        }
        if box.cornerRadii.count == 4 {
            let radii = box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0 + spread, min(frame.width, frame.height) / 2) : 0 }
            if radii.contains(where: { $0 > 0 }) { node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii }
        }
        return node
    }

    private func outline(of box: DrawnBox, layer: CALayer, view: UIView, traits: UITraitCollection) -> Node? {
        guard box.outlineWidth > 0, box.outlineWidth.isFinite, box.outlineOffset.isFinite, let color = box.outlineColor,
              let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0 else { return nil }
        let out = box.outlineOffset + box.outlineWidth
        let frame = view.bounds.insetBy(dx: -out, dy: -out).offsetBy(dx: -view.bounds.minX, dy: -view.bounds.minY)
        guard frame.width > 0, frame.height > 0 else { return nil }
        let node = Node(id: ids.id(for: layer), type: .view, frame: frame)
        node.style.borderWidth = box.outlineWidth
        node.style.borderColor = hex
        if box.cornerRadii.count == 4 {
            // React Native rounds an outline's corner only where the box's corner is round.
            let radii = box.cornerRadii.map { $0.isFinite && $0 > 0 ? min($0 + out, min(frame.width, frame.height) / 2) : 0 }
            if radii.contains(where: { $0 > 0 }) { node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii }
        }
        return node
    }

    private func layerStyle(of view: UIView, into node: Node) {
        let layer = view.layer
        let traits = view.traitCollection
        if let color = view.backgroundColor ?? layer.backgroundColor.map({ UIColor(cgColor: $0) }),
           let hex = Colors.hex(color, in: traits), Colors.alpha(of: hex) > 0 {
            node.style.backgroundColor = hex
        }
        let largest = min(view.bounds.width, view.bounds.height) / 2
        if layer.cornerRadius > 0 {
            let radius = min(layer.cornerRadius, largest)
            let corners = layer.maskedCorners
            if corners == [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner] {
                node.style.borderRadius = [radius]
            } else {
                node.style.borderRadius = [
                    corners.contains(.layerMinXMinYCorner) ? radius : 0, corners.contains(.layerMaxXMinYCorner) ? radius : 0,
                    corners.contains(.layerMaxXMaxYCorner) ? radius : 0, corners.contains(.layerMinXMaxYCorner) ? radius : 0,
                ]
            }
        } else if #available(iOS 26.0, *) {
            // From iOS 26 a view's corners can be set without the layer's radius.
            let radii = [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft].map { corner -> CGFloat in
                let radius = view.effectiveRadius(corner: corner)
                return radius.isFinite && radius > 0 ? min(radius, largest) : 0
            }
            if radii.contains(where: { $0 > 0 }) {
                node.style.borderRadius = Set(radii).count == 1 ? [radii[0]] : radii
            } else if layer.cornerRadius.isNaN, largest > 0 {
                // UIKit gives a view of its own that is rounded as far as it goes, such as the thumb of a
                // switch, a radius that is no number.
                node.style.borderRadius = [largest]
            }
        }
        if layer.borderWidth > 0, let border = layer.borderColor, let hex = Colors.hex(border), Colors.alpha(of: hex) > 0 {
            node.style.borderWidth = layer.borderWidth
            node.style.borderColor = hex
        }
        if let box = view.drawnBox { drawn(box, view: view, largest: largest, into: node) }
        if view.alpha < 1 { node.style.opacity = Double(view.alpha) }
        if view.clipsToBounds { node.style.clip = true }
        // A view cut by a mask (specs/feature-specs/009-uikit.md, rule 15).
        clip(by: layer.mask, size: view.bounds.size, into: node)
        if layer.shadowOpacity > 0, let color = layer.shadowColor, let hex = Colors.hex(color, opacity: CGFloat(layer.shadowOpacity)),
           Colors.alpha(of: hex) > 0 {
            node.style.shadow = Shadow(color: hex, offsetX: layer.shadowOffset.width, offsetY: layer.shadowOffset.height, blur: layer.shadowRadius * 2)
        }
        // Rounded corners show only on something that is drawn or cut off.
        if node.style.borderRadius != nil, node.style.backgroundColor == nil, node.style.backgroundGradient == nil, node.style.borderWidth == nil, !node.style.clip {
            node.style.borderRadius = nil
        }
        // A view that is turned in three dimensions, such as a row of a wheel, is recorded flat: with what
        // its transform does in the plane of the screen.
        let transform = placedByDisplayList == ObjectIdentifier(view) ? .identity : TreeReader.flat(layer) ?? view.transform
        if !transform.isIdentity, [transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty].allSatisfy(\.isFinite) {
            // UIKit turns and scales a view around its anchor point, and its move is a move of the box.
            node.frame.origin.x += transform.tx
            node.frame.origin.y += transform.ty
            var turned = Geometry.transform(of: CGAffineTransform(a: transform.a, b: transform.b, c: transform.c, d: transform.d, tx: 0, ty: 0))
            turned.originX = Double(layer.anchorPoint.x)
            turned.originY = Double(layer.anchorPoint.y)
            if !turned.isIdentity { node.style.transform = turned }
        }
    }

    /// What a layer's transform does in the plane of the screen, when the layer is turned in three
    /// dimensions or the layer around it moves its sublayers, as each column of a wheel does. Nil for a
    /// layer with neither: its view's own transform says it all.
    ///
    /// The layer is taken where its anchor point lands, as large as it is drawn there: a layer that
    /// stands further back is drawn smaller, and nearer the point the layer around it looks from.
    static func flat(_ layer: CALayer) -> CGAffineTransform? {
        let own = layer.transform
        guard let around = layer.superlayer, !CATransform3DIsIdentity(around.sublayerTransform) else {
            if CATransform3DIsAffine(own) { return nil }
            return CGAffineTransform(a: own.m11, b: own.m12, c: own.m21, d: own.m22, tx: own.m41, ty: own.m42)
        }
        let sub = around.sublayerTransform
        // The layer around it moves its sublayers about its own anchor point.
        let anchor = CGPoint(
            x: around.bounds.minX + around.bounds.width * around.anchorPoint.x,
            y: around.bounds.minY + around.bounds.height * around.anchorPoint.y
        )
        let x = layer.position.x - anchor.x + own.m41
        let y = layer.position.y - anchor.y + own.m42
        let z = own.m43
        let depth = x * sub.m14 + y * sub.m24 + z * sub.m34 + sub.m44
        guard depth.isFinite, depth > 0.01 else { return nil }
        let both = CATransform3DConcat(own, sub)
        let landsX = (x * sub.m11 + y * sub.m21 + z * sub.m31 + sub.m41) / depth
        let landsY = (x * sub.m12 + y * sub.m22 + z * sub.m32 + sub.m42) / depth
        return CGAffineTransform(
            a: both.m11 / depth, b: both.m12 / depth, c: both.m21 / depth, d: both.m22 / depth,
            tx: anchor.x + landsX - layer.position.x, ty: anchor.y + landsY - layer.position.y
        )
    }

    /// A UIKit view that draws nothing itself is no wireframe, whatever it holds: what it holds is
    /// recorded in the view around it. UIKit moves a screen between such views while it comes and goes,
    /// and holds one or two screens in one. A screen whose wireframe changed its parent each time would
    /// be removed and added again.
    static func passing(_ node: Node) -> Node? {
        guard node.type == .view, node.scroll == nil, node.identifier == nil, !node.disabled, node.style.isEmpty else { return node }
        if node.children.isEmpty { return nil }
        node.passes = true
        return node
    }

    /// Adds a wireframe to the children of the one around it, or what it holds when it is none itself.
    static func append(_ node: Node, to nodes: inout [Node]) {
        guard node.passes else { return nodes.append(node) }
        for child in node.children {
            child.frame.origin.x += node.frame.minX
            child.frame.origin.y += node.frame.minY
            nodes.append(child)
        }
    }

    /// An effect of SwiftUI's that changes nothing is left out when it holds nothing, and gives its place
    /// to its child when it holds one (specs/format/wireframes.md#what-is-recorded).
    static func simplify(_ node: Node) -> Node? {
        guard node.type == .view, node.scroll == nil, node.identifier == nil, !node.disabled, node.style.isEmpty else { return node }
        if node.children.isEmpty { return nil }
        if node.children.count > 1, node.children.filter({ !$0.floats }).count == 1 {
            // A scrolling view and what lies over it. They are handed to the view around this one, so that
            // the scrolling view has the same parent with and without them.
            node.passes = true
            return node
        }
        guard node.children.count == 1 else { return node }
        let child = node.children[0]
        child.frame.origin.x += node.frame.minX
        child.frame.origin.y += node.frame.minY
        return child
    }

    /// The largest `inlineIconSize` that is used, in points.
    static let largestIcon = 1024

    private func picture(mask: CGImage, tint: CGColor, tintHex: String, box: CGSize) -> String? {
        guard fitsIcon(box) else { return nil }
        let limit = CGFloat(min(options.inlineIconSize, TreeReader.largestIcon))
        return pictures.dataURL(mask: mask, tint: tint, tintHex: tintHex, maxPixels: Int((limit * screenScale).rounded(.up)))
    }

    /// Whether a one-color picture drawn in this box is small enough to be recorded with its pixels
    /// (specs/feature-specs/005-small-one-color-pictures.md). A picture larger than the limit is longer
    /// than the format allows whatever the option says.
    private func fitsIcon(_ box: CGSize) -> Bool {
        let limit = CGFloat(min(options.inlineIconSize, TreeReader.largestIcon))
        return limit > 0 && box.width <= limit + 0.01 && box.height <= limit + 0.01
    }

    // MARK: SwiftUI

    /// What is known about each class of view met so far. Main thread only.
    private static var hostingClasses: [ObjectIdentifier: Bool] = [:]

    /// True for a view that keeps a display list: its class, or one it comes from, is a hosting view of SwiftUI's.
    static func isHostingView(_ view: UIView) -> Bool {
        let viewClass: AnyClass = type(of: view)
        let key = ObjectIdentifier(viewClass)
        if let known = hostingClasses[key] { return known }
        var current: AnyClass? = viewClass
        var found = false
        while let checked = current, checked != UIView.self, !found {
            found = isHostingViewName(String(reflecting: checked))
            current = checked.superclass()
        }
        hostingClasses[key] = found
        return found
    }

    /// True for a hosting view of the app's SwiftUI, and not one that UIKit draws a control of its own in.
    static func isAppsHostingView(_ view: UIView) -> Bool {
        isHostingView(view) && !String(reflecting: type(of: view)).hasPrefix("UIKit.")
    }

    /// True for the name of a class of SwiftUI's whose own name, without what it is generic over and
    /// without what it is nested in, holds the word.
    static func isHostingViewName(_ name: String) -> Bool {
        // UIKit draws some controls of its own with SwiftUI, in a hosting view of UIKit's.
        guard name.hasPrefix("SwiftUI.") || name.hasPrefix("UIKit.") else { return false }
        var own = ""
        var depth = 0
        for character in name {
            switch character {
            case "<", "(": depth += 1
            case ">", ")": depth -= 1
            case "." where depth == 0: own = ""
            default: if depth == 0 { own.append(character) }
            }
        }
        return own.contains(SwiftUINames.hostingView)
    }

    /// The list of what a hosting view last drew. Nil when it has not drawn yet.
    private func displayList(of host: UIView) throws -> Any? {
        var paths = SwiftUINames.listPaths.map(\.path)
        if let listPath { paths.insert(listPath, at: 0) }
        var notDrawnYet = false
        for path in paths {
            switch Reflect.path(host, path) {
            case .value(let list):
                guard Reflect.typeName(list).hasSuffix(SwiftUINames.listType) else { continue }
                listPath = path
                return list
            case .empty: notDrawnYet = true
            case .missing: continue
            }
        }
        if notDrawnYet { return nil }
        // A hosting view of UIKit's own is part of one control. Where its list is not found, the control
        // is missing from the recording and the screen is still read.
        if String(reflecting: type(of: host)).hasPrefix("UIKit.") { return nil }
        throw ReadFailure(unreadable: true, text: "no list of what was drawn in \(String(describing: type(of: host)).prefix(60))")
    }

    private func items(of list: Any, host: Int, parent: Int, context: Context) throws -> [Node] {
        guard let items = Reflect.child(list, SwiftUINames.items) else { return [] }
        let all = Mirror(reflecting: items).children.map(\.value)
        var unnamed = 0
        if all.count == 1 {
            // One item marks nothing. A marker's view that is alone in a list, as in an effect SwiftUI
            // put around it, is handed to the list around that.
            guard let node = try item(all[0], host: host, parent: parent, unnamed: &unnamed, context: context) else { return [] }
            if node.edge != nil { return [node] }
            var nodes: [Node] = []
            TreeReader.append(node, to: &nodes)
            return nodes
        }
        var at = 0
        return try read(Run(all), &at, to: all.count, host: host, parent: parent, unnamed: &unnamed, context: context)
    }

    // MARK: Markers

    /// One of the two views of a marker, as an item of a display list.
    private struct Edge {
        let view: MarkerView
        /// The box of the marked view, in the list that holds the item.
        let frame: CGRect
    }

    /// The items of one display list, and what is known of each: not looked at yet, no view of a
    /// marker, or one. A marker's view is found when its item is read, so a list without markers
    /// costs nothing more. Only what a marker marks is looked at ahead, to find the marker's end.
    private final class Run {
        let items: [Any]
        var edges: [Edge??]

        init(_ items: [Any]) {
            self.items = items
            edges = Array(repeating: nil, count: items.count)
        }
    }

    private func edge(_ run: Run, _ index: Int) -> Edge? {
        if let known = run.edges[index] { return known }
        let found = edge(in: run.items[index])
        run.edges[index] = .some(found)
        return found
    }

    /// Where the marker that starts before `at` ends, when its second view is in the list before `limit`.
    private func end(of pair: MarkerPair?, in run: Run, from at: Int, before limit: Int) -> Int? {
        guard let pair, at < limit else { return nil }
        // A marker around all of a stack ends with the list. Looking there first saves a look at every item.
        if let last = edge(run, limit - 1), !last.view.isStart, last.view.pair === pair { return limit - 1 }
        return (at..<limit).first { index in
            guard let edge = edge(run, index) else { return false }
            return !edge.view.isStart && edge.view.pair === pair
        }
    }

    /// True when what lies from `at` to `end` is one view: one item, or all that one marker marks.
    /// A marker around it is then on that view itself, not around it.
    private func isOneView(_ run: Run, from at: Int, to end: Int) -> Bool {
        guard at < end else { return false }
        guard let edge = edge(run, at) else { return at + 1 == end }
        guard edge.view.isStart, let inner = self.end(of: edge.view.pair, in: run, from: at + 1, before: end) else { return false }
        return inner + 1 == end
    }

    /// The marker view an item is, or holds as its only item, found without reading the item.
    private func edge(in item: Any, depth: Int = 0) -> Edge? {
        guard let frame = Reflect.child(item, SwiftUINames.frame) as? CGRect, let value = Reflect.child(item, SwiftUINames.value) else { return nil }
        let (caseName, payload) = Reflect.enumCase(value)
        guard let payload else { return nil }
        switch caseName {
        case SwiftUINames.content:
            guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { return nil }
            let (kind, inner) = Reflect.enumCase(contentValue)
            guard kind == "platformView", let inner, let view = Reflect.child(inner, "platformView") as? UIView else { return nil }
            guard let marker = (view as? MarkerView) ?? view.subviews.lazy.compactMap({ $0 as? MarkerView }).first else { return nil }
            return Edge(view: marker, frame: frame)
        case SwiftUINames.effect:
            // SwiftUI can put the view into an effect of its own, such as the one that takes no touches.
            guard depth < 4, let list = Reflect.child(payload, ".1"), let items = Reflect.child(list, SwiftUINames.items) else { return nil }
            let children = Mirror(reflecting: items).children
            guard children.count == 1, let only = children.first, let inner = edge(in: only.value, depth: depth + 1) else { return nil }
            return Edge(view: inner.view, frame: inner.frame.offsetBy(dx: frame.minX, dy: frame.minY))
        default:
            return nil
        }
    }

    /// Reads the items of a list from `at` on: to the end of the list, or to the end of the marker that
    /// was opened last. What lies between the two views of a marker is the marked view
    /// (specs/platforms/ios.md#markers).
    private func read(
        _ run: Run, _ at: inout Int, to end: Int, host: Int, parent: Int, unnamed: inout Int, context: Context
    ) throws -> [Node] {
        var nodes: [Node] = []
        while at < end {
            let index = at
            at += 1
            var edge: Edge?
            if let known = run.edges[index], let found = known {
                // Seen while looking ahead for the end of a marker.
                edge = found
            } else if let node = try self.item(run.items[index], host: host, parent: parent, unnamed: &unnamed, context: context) {
                if let view = node.edge {
                    edge = Edge(view: view, frame: node.frame)
                    run.edges[index] = .some(edge)
                } else {
                    TreeReader.append(node, to: &nodes)
                }
            }
            guard let edge else { continue }
            if edge.view.isStart {
                try marked(by: edge, run, &at, to: end, host: host, parent: parent, unnamed: &unnamed, context: context, into: &nodes)
            } else {
                // The second view of a marker whose first view is not in this list.
                nodes = closed(nodes, by: edge)
            }
        }
        return nodes
    }

    /// Reads what a marker marks, from the item after its first view on, and adds it to `nodes`.
    private func marked(
        by edge: Edge, _ run: Run, _ at: inout Int, to limit: Int, host: Int, parent: Int, unnamed: inout Int,
        context: Context, into nodes: inout [Node]
    ) throws {
        // A marker whose second view is not in this list, or lies after the end of a marker around it,
        // reaches to that end when it hides something, and marks nothing when it does not.
        let found = self.end(of: edge.view.pair, in: run, from: at, before: limit)
        let end = found ?? limit
        let oneView = found != nil && isOneView(run, from: at, to: end)

        var inner = context
        // A marker is not a view: a marker around this one is on the same view when this one holds one.
        inner.unmaskedItself = context.unmaskedItself && oneView
        var blocks = false
        var identifier: String?
        switch edge.view.kind {
        case .block:
            blocks = true
        case .ignore:
            inner.ignore = true
        case .mask:
            inner.mask = true
            inner.unmaskedItself = false
        case .unmask:
            guard found != nil else { return }
            inner.mask = false
            inner.unmaskedItself = oneView
        case .imageUrl:
            guard found != nil else { return }
        case .identifier(let given):
            guard !given.isEmpty else { break }
            if found != nil { identifier = given }
            if options.blockSelector.contains(where: { $0.matches(given) }) { blocks = true }
            // An unmask marker on the same view decides before a selector does.
            if !context.unmaskedItself, options.maskTextSelector.contains(where: { $0.matches(given) }) { inner.mask = true }
            if options.ignoreSelector.contains(where: { $0.matches(given) }) { inner.ignore = true }
        }

        if blocks {
            // Nothing of a blocked view is read. The pages of recorded web views in it are not recorded either.
            let skipped = found.map { $0 + 1 } ?? limit
            if at < skipped { blockWebViews(in: run.items[at..<skipped]) }
            at = skipped
            guard edge.frame.width > 0, edge.frame.height > 0 else { return }
            let node = Node(id: ids.id(for: edge.view), type: .placeholder, frame: edge.frame)
            node.label = "blocked"
            nodes.append(node)
            return
        }

        let inside = try read(run, &at, to: end, host: host, parent: parent, unnamed: &unnamed, context: inner)
        if found != nil { at = end + 1 }
        if case .imageUrl(let url) = edge.view.kind, let address = TreeReader.networkAddress(url), let picture = TreeReader.picture(in: inside) {
            picture.src = address
            picture.hasNetworkSrc = true
        }
        // What lies over a scrolling view comes with it and does not count.
        let own = inside.filter { !$0.floats }
        if edge.view.kind == .unmask, own.count == 1 {
            // The marker is on an input itself when the input is all it marks.
            let input = own[0].type == .input ? own[0] : own[0].ownInput
            input?.unmaskedItself = true
        }
        guard let identifier else {
            nodes.append(contentsOf: inside)
            return
        }
        // One wireframe takes the identifier itself. More than one are put into a view that has it.
        if own.count == 1 {
            let target = own[0].ownInput ?? own[0]
            if target.identifier == nil { target.identifier = identifier }
            if target.identifier == identifier {
                nodes.append(contentsOf: inside)
                return
            }
        }
        guard !inside.isEmpty else { return }
        let node = Node(id: ids.id(for: edge.view), type: .view, frame: edge.frame)
        node.identifier = identifier
        for child in inside {
            child.frame.origin.x -= edge.frame.minX
            child.frame.origin.y -= edge.frame.minY
        }
        node.children = inside
        nodes.append(node)
    }

    /// The address of a network picture as it is recorded, or nil for anything that is none: only an
    /// `http` or `https` URL with a host. A `data:` URL would put pixels into the recording.
    static func networkAddress(_ text: String) -> String? {
        guard let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = parts.host, !host.isEmpty else { return nil }
        return text
    }

    /// The picture an image URL marker is on: the one picture in full color among what it marks. A
    /// shape and a picture drawn in one color, as an icon is, are none: an app shows them in place of a
    /// network picture while it loads or when it failed. Nil when there is no such picture, or more than one.
    static func picture(in nodes: [Node]) -> Node? {
        var found: [Node] = []
        func collect(_ node: Node) {
            if node.type == .image, !node.isOneColor, node.vector == nil, node.src == nil { found.append(node) }
            for child in node.children { collect(child) }
        }
        nodes.forEach(collect)
        return found.count == 1 ? found[0] : nil
    }

    /// What was read before the second view of a marker whose first view is not in the list. A marker
    /// that hides something is taken to reach back to the start of what was read, so that nothing gets
    /// out that it was meant to hide.
    private func closed(_ nodes: [Node], by edge: Edge) -> [Node] {
        func each(_ node: Node, _ change: (Node) -> Void) {
            change(node)
            for child in node.children { each(child, change) }
        }
        var blocks = false
        var masks = false
        var ignores = false
        switch edge.view.kind {
        case .block: blocks = true
        case .mask: masks = true
        case .ignore: ignores = true
        case .unmask, .imageUrl: break
        case .identifier(let given):
            blocks = options.blockSelector.contains { $0.matches(given) }
            masks = options.maskTextSelector.contains { $0.matches(given) }
            ignores = options.ignoreSelector.contains { $0.matches(given) }
        }
        if blocks {
            for node in nodes { each(node) { if let key = $0.webKey { webViews[key] = true } } }
            guard edge.frame.width > 0, edge.frame.height > 0 else { return [] }
            let node = Node(id: ids.id(for: edge.view), type: .placeholder, frame: edge.frame)
            node.label = "blocked"
            return [node]
        }
        for node in nodes {
            each(node) {
                if masks {
                    $0.maskDecision = true
                    $0.unmaskedItself = false
                    if $0.type == .image { $0.src = nil }
                }
                if ignores { $0.ignored = true }
            }
        }
        return nodes
    }

    // MARK: Native views inside what a guest shows

    /// Reads the native views inside what `guest` shows, each by the rules of any view, from the mask and
    /// the ignore the guest's own markers gave it (feature spec 012, rules 33 and 35). A web view to
    /// record is left out: its wireframe is the guest's, and has nothing inside it.
    private func natives(of guest: Guest) throws -> [NativeNode]? {
        var list: [NativeNode] = []
        for native in guest.natives where native.web == nil {
            let view = native.view
            guard view.window != nil else { continue }
            var context = Context()
            context.mask = native.mask
            context.ignore = native.ignore
            // At the start of the guest's wireframe, which has the native view's box.
            guard let read = try self.view(view, at: .zero, context: context, collapse: false) else { continue }
            if read.passes {
                // A scrolling view and what lies over it: the view that holds them is one wireframe here,
                // since a native view is one wireframe under the guest's.
                read.id = ids.id(for: view.layer)
                read.passes = false
            }
            list.append(NativeNode(anchor: native.id, node: read))
        }
        return list.isEmpty ? nil : list
    }

    // MARK: Web views

    /// Notes every recorded web view in a blocked view as blocked: its pages are not recorded (feature 004).
    private func blockWebViews(in view: UIView) {
        for webView in WebViewRegistry.shared.recorded where webView.isDescendant(of: view) {
            webViews[ObjectIdentifier(webView)] = true
        }
    }

    /// The same for the items of a display list that a block marker hides, which are not read.
    private func blockWebViews(in items: ArraySlice<Any>, depth: Int = 0) {
        guard depth < 32, !WebViewRegistry.shared.recorded.isEmpty else { return }
        for item in items {
            guard let value = Reflect.child(item, SwiftUINames.value) else { continue }
            let (caseName, payload) = Reflect.enumCase(value)
            guard let payload else { continue }
            switch caseName {
            case SwiftUINames.content:
                guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { continue }
                let (kind, inner) = Reflect.enumCase(contentValue)
                if kind == "platformView", let inner, let view = Reflect.child(inner, "platformView") as? UIView { blockWebViews(in: view) }
            case SwiftUINames.effect:
                guard let list = Reflect.child(payload, ".1"), let inner = Reflect.child(list, SwiftUINames.items) else { continue }
                blockWebViews(in: Mirror(reflecting: inner).children.map(\.value)[...], depth: depth + 1)
            default:
                continue
            }
        }
    }

    // MARK: Items

    private func item(_ item: Any, host: Int, parent: Int, unnamed: inout Int, context: Context) throws -> Node? {
        guard let frame = Reflect.child(item, SwiftUINames.frame) as? CGRect,
              frame.minX.isFinite, frame.minY.isFinite, frame.width.isFinite, frame.height.isFinite,
              let value = Reflect.child(item, SwiftUINames.value) else { return nil }
        let identity = Reflect.bits(Reflect.value(item, SwiftUINames.identity[0], SwiftUINames.identity[1])).map { UInt32(truncatingIfNeeded: $0) } ?? 0
        let (caseName, payload) = Reflect.enumCase(value)
        guard let payload else { return nil }

        func id(_ kind: String) -> Int {
            if identity != 0 { return ids.id(for: ItemKey(host: host, identity: identity, parent: 0, index: 0, kind: kind)) }
            unnamed += 1
            return ids.id(for: ItemKey(host: host, identity: 0, parent: parent, index: unnamed, kind: kind))
        }

        switch caseName {
        case SwiftUINames.content:
            guard let contentValue = Reflect.child(payload, SwiftUINames.value) else { return nil }
            let (kind, inner) = Reflect.enumCase(contentValue)
            guard let inner else { return nil }
            return try content(kind, inner, frame: frame, id: { id(kind) }, context: context)
        case SwiftUINames.effect:
            guard let effect = Reflect.child(payload, ".0") else { return nil }
            let (name, inner) = Reflect.enumCase(effect)
            return try self.effect(name, inner, list: Reflect.child(payload, ".1"), frame: frame, id: id("effect"), host: host, context: context)
        default:
            return nil
        }
    }

    private func content(_ kind: String, _ inner: Any, frame: CGRect, id: () -> Int, context: Context) throws -> Node? {
        switch kind {
        case "color":
            guard frame.width > 0, frame.height > 0, let color = Colors.resolved(inner), color.opacity > 0 else { return nil }
            let node = Node(id: id(), type: .view, frame: frame)
            node.style.backgroundColor = Colors.hex(color)
            return node
        case "shape":
            return shape(inner, frame: frame, id: id)
        case "text":
            guard frame.width > 0, frame.height > 0 else { return nil }
            var string: NSAttributedString?
            for path in SwiftUINames.textString where string == nil {
                if case .value(let found) = Reflect.path(inner, path) { string = found as? NSAttributedString }
            }
            guard var string, string.length > 0 else { return nil }
            var lineLimit: Int?
            if case .value(let limit) = Reflect.path(inner, SwiftUINames.textLineLimit) { lineLimit = limit as? Int }
            // A text that shrinks to fit its box keeps its font as the app set it. SwiftUI draws it smaller.
            var whole: Bool?
            if let shrink = TreeReader.textShrink(inner, size: frame.size) {
                string = TextReader.scaled(string, by: shrink.scale)
                // A text that fits by shrinking is shown whole. One that stops at its smallest scale may still be cut.
                if shrink.scale > shrink.least + 0.001 { whole = true }
            }
            let node = Node(id: id(), type: .text, frame: frame)
            node.maskDecision = context.mask
            // SwiftUI gives a text the box it drew it in, and from iOS 26 says whether it cut the text short.
            var fit = TextReader.Fit(measured: true, cut: TreeReader.textMeasure(inner, size: frame.size)?.cut)
            if fit.cut == nil, whole == true { fit.cut = false }
            fit.tightens = (string.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.allowsDefaultTighteningForTruncation ?? false
            if let shown = TextReader.fill(node, from: string, lineLimit: lineLimit, rightToLeft: rightToLeft, fit: fit, cache: texts) {
                node.inline = inlineBoxes(in: shown, context: context, traits: UITraitCollection.current)
            }
            return node
        case "image":
            guard frame.width > 0, frame.height > 0 else { return nil }
            let node = Node(id: id(), type: .image, frame: frame)
            node.fit = "fill"
            // The color it is drawn in, as the effects around it change it.
            let tint = Colors.resolved(Reflect.child(inner, "maskColor")).map {
                DrawnText.tinted(
                    DrawnText.Tone(red: CGFloat($0.red), green: CGFloat($0.green), blue: CGFloat($0.blue), alpha: CGFloat($0.opacity)),
                    by: context.filters, dark: dark
                )
            }
            node.isOneColor = tint != nil
            node.maskDecision = context.mask
            if context.mask != true, let tint,
               let contents = Reflect.child(inner, "contents"), let mask = TreeReader.cgImage(Reflect.enumCase(contents).payload) {
                let color = CGColor(srgbRed: tint.red, green: tint.green, blue: tint.blue, alpha: tint.alpha)
                node.src = picture(mask: mask, tint: color, tintHex: tint.hex, box: frame.size)
            }
            return node
        case "platformView":
            guard let view = Reflect.child(inner, "platformView") as? UIView else { return nil }
            if let marker = (view as? MarkerView) ?? view.subviews.lazy.compactMap({ $0 as? MarkerView }).first {
                // One of a marker's two views. It is no wireframe: the list that holds it reads it as the
                // start or the end of what the marker marks.
                let node = Node(id: 0, type: .view, frame: frame)
                node.edge = marker
                return node
            }
            // SwiftUI turns, scales and moves the view that hosts a UIKit view by that view's own
            // transform, and its display list says the same in the effects around this item, which
            // are read already. The host's transform is not read again (specs/platforms/ios.md#one-tree, rule 1).
            let before = placedByDisplayList
            placedByDisplayList = ObjectIdentifier(view)
            defer { placedByDisplayList = before }
            return try self.view(view, at: frame.origin, context: context)
        case "drawing":
            guard frame.width > 0, frame.height > 0 else { return nil }
            let id = id()
            // A text in a style that takes its color from what is behind it, and a picture in one color
            // such as a symbol in a glass button, are handed over as drawings.
            if let text = drawnText(inner, frame: frame, id: id, context: context) { return text }
            let node = Node(id: id, type: .placeholder, frame: frame)
            node.label = "drawing"
            return node
        case SwiftUINames.backdrop:
            // A material. The effect around it gives it its shape.
            guard frame.width > 0, frame.height > 0 else { return nil }
            let material = Blur.material(inner)
            let node = Node(id: id(), type: .view, frame: frame)
            node.style.backdropBlur = material.blur
            node.style.backgroundColor = material.tint
            return node
        default:
            // A kind the SDK does not know is left out.
            return nil
        }
    }

    /// What was read from a drawing, and what it was read with.
    final class DrawnRead {
        let filters: [DrawnText.Filter]
        let dark: Bool
        let read: DrawnText.Read?
        /// The drawing as paths, for one that is not a text.
        let picture: DrawnPaths.Picture?

        init(filters: [DrawnText.Filter], dark: Bool, read: DrawnText.Read?, picture: DrawnPaths.Picture?) {
            self.filters = filters
            self.dark = dark
            self.read = read
            self.picture = picture
        }
    }

    /// The text a drawing draws, when it draws a text and nothing else that the SDK does not know
    /// (specs/platforms/ios.md#text, rules 10 to 15). The drawing is asked for its description once.
    private func drawnText(_ inner: Any, frame: CGRect, id: Int, context: Context) -> Node? {
        guard !longDrawings.contains(id), let object = Reflect.child(inner, ".0") as? NSObject,
              NSStringFromClass(type(of: object)).contains(SwiftUINames.drawingContents) else { return nil }
        // The drawing's box is the part of the text's box that has ink in it. The glyphs are placed in the
        // text's box, which begins this much before.
        let moved = Reflect.child(inner, ".1") as? CGPoint ?? .zero
        guard abs(moved.x) < 4096, abs(moved.y) < 4096 else { return nil }
        let box = CGRect(x: frame.minX - moved.x, y: frame.minY - moved.y, width: frame.width + moved.x, height: frame.height + moved.y)
        guard box.width > 0, box.height > 0 else { return nil }
        var kept = drawings.object(forKey: object)
        if kept == nil || kept?.filters != context.filters || kept?.dark != dark {
            let description = object.debugDescription
            if description.utf8.count > DrawnText.longest {
                // Something large, such as a canvas. It is not asked again: its description costs time.
                if longDrawings.count > 4096 { longDrawings.removeAll() }
                longDrawings.insert(id)
                return nil
            }
            let filters = context.filters
            let dark = dark
            let read = DrawnText.read(description) { DrawnText.tinted($0, by: filters, dark: dark) }
            // A drawing that is no text may be a picture in one color, drawn as paths.
            let picture = read != nil ? nil
                : DrawnPaths.picture(description, size: box.size) { DrawnText.tinted($0, by: filters, dark: dark) }
            let fresh = DrawnRead(filters: filters, dark: dark, read: read, picture: picture)
            drawings.setObject(fresh, forKey: object)
            kept = fresh
        }
        if let picture = kept?.picture {
            let node = Node(id: id, type: .image, frame: box)
            node.fit = "fill"
            node.isOneColor = true
            node.maskDecision = context.mask
            // In a masked view a picture is an empty image box, as an icon is there.
            if context.mask != true { node.vector = picture.vector }
            return node
        }
        guard let read = kept?.read else { return nil }
        let node = Node(id: id, type: .text, frame: box)
        node.maskDecision = context.mask
        TextReader.fill(node, shown: read.string, lineBreaks: read.lineBreaks, side: read.side, rightToLeft: rightToLeft)
        return node
    }

    /// The texts of a mask filled with what the mask cuts, when that is one fill of a color or a
    /// gradient and the mask holds texts and nothing else that draws. Nil otherwise.
    static func filledLetters(content: [Node], mask: [Node]) -> [Node]? {
        guard content.count == 1, let fill = content.first, fill.type == .view, fill.children.isEmpty,
              fill.style.transform == nil, fill.frame.width > 0, fill.frame.height > 0 else { return nil }
        let gradient = fill.style.backgroundGradient
        guard let color = fill.style.backgroundColor ?? gradient?.stops.first?.color else { return nil }
        var texts: [Node] = []
        func collect(_ node: Node, at origin: CGPoint) -> Bool {
            let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y)
            switch node.type {
            case .text:
                node.frame = frame
                texts.append(node)
                return true
            case .view:
                // A view around the texts that draws nothing itself.
                var drawn = node.style
                drawn.clip = false
                drawn.opacity = nil
                guard drawn.isEmpty else { return false }
                return node.children.allSatisfy { collect($0, at: frame.origin) }
            default:
                return false
            }
        }
        guard mask.allSatisfy({ collect($0, at: .zero) }), !texts.isEmpty else { return nil }
        for text in texts {
            text.style.color = color
            text.style.colorGradient = gradient.map { TreeReader.gradient($0, from: fill.frame, to: text.frame) }
            // The colors of the letters of a mask only say where it cuts.
            text.spans = text.spans?.compactMap { span in
                var span = span
                span.style.color = nil
                return span.style.isEmpty && !span.link ? nil : span
            }
            if text.spans?.isEmpty == true { text.spans = nil }
        }
        return texts
    }

    /// A gradient placed in one box, as fractions of another (specs/format/wireframes.md#gradients, rule 1).
    static func gradient(_ gradient: Gradient, from box: CGRect, to other: CGRect) -> Gradient {
        guard other.width > 0, other.height > 0 else { return gradient }
        func place(_ point: CGPoint) -> CGPoint {
            CGPoint(x: (box.minX + point.x * box.width - other.minX) / other.width, y: (box.minY + point.y * box.height - other.minY) / other.height)
        }
        var out = gradient
        if out.linear {
            out.from = place(out.from)
            out.to = place(out.to)
        } else {
            out.center = place(out.center)
        }
        return out
    }

    /// The twenty numbers of a color matrix of SwiftUI's, row by row.
    static func colorMatrix(_ value: Any) -> [CGFloat]? {
        let matrix = Reflect.child(value, SwiftUINames.vibrantMatrix) ?? value
        var out: [CGFloat] = []
        for row in 1...4 {
            for column in 1...5 {
                guard let number = Reflect.child(matrix, "m\(row)\(column)") as? Float else { return nil }
                out.append(CGFloat(number))
            }
        }
        return out
    }

    /// What SwiftUI keeps about a text it laid out in a box: the scale it drew the text at, and from
    /// iOS 26 whether it cut the text short. Nil when SwiftUI keeps nothing for a box of this size.
    static func textMeasure(_ text: Any, size: CGSize) -> (scale: CGFloat, cut: Bool?)? {
        guard case .value(let kept) = Reflect.path(text, SwiftUINames.textMeasurements) else { return nil }
        var found: [(size: CGSize, scale: CGFloat, cut: Bool?)] = []
        func look(_ value: Any, depth: Int) {
            guard depth < 5, found.count < 8, let value = Reflect.unwrap(value) else { return }
            if let size = Reflect.child(value, SwiftUINames.textMeasuredSize) as? CGSize,
               let scale = Reflect.child(value, SwiftUINames.textMeasuredScale) as? CGFloat {
                found.append((size, scale, Reflect.child(value, SwiftUINames.textMeasuredCut) as? Bool))
                return
            }
            for child in Mirror(reflecting: value).children.prefix(8) { look(child.value, depth: depth + 1) }
        }
        look(kept, depth: 0)
        // The measurement of the box the text was drawn in, or what every measurement agrees on.
        if let drawn = found.first(where: { abs($0.size.width - size.width) < 0.5 && abs($0.size.height - size.height) < 0.5 }) {
            return (drawn.scale, drawn.cut)
        }
        guard let first = found.first, found.allSatisfy({ $0.scale == first.scale }) else { return nil }
        return (first.scale, found.allSatisfy { $0.cut == first.cut } ? first.cut : nil)
    }

    /// The scale SwiftUI drew a text at that may shrink to fit its box, and nil for a text drawn as its font says.
    static func textScale(_ text: Any, size: CGSize) -> CGFloat? {
        textShrink(text, size: size)?.scale
    }

    /// The scale SwiftUI drew a text at that may shrink to fit its box, with the smallest scale it may take.
    static func textShrink(_ text: Any, size: CGSize) -> (scale: CGFloat, least: CGFloat)? {
        guard case .value(let least) = Reflect.path(text, SwiftUINames.textMinimumScale), let least = least as? CGFloat, least < 1,
              let scale = textMeasure(text, size: size)?.scale, scale.isFinite, scale > 0.01, scale < 0.999 else { return nil }
        return (max(scale, least), least)
    }

    /// The corner radius of a path that is a rounded rectangle or an ellipse, and nil for any other path.
    private static func cornerRadius(of path: Any, in size: CGSize) -> CGFloat? {
        guard let storage = Reflect.child(path, "storage") else { return nil }
        let (kind, payload) = Reflect.enumCase(storage)
        let largest = min(size.width, size.height) / 2
        if kind == "roundedRect", let payload, let corner = Reflect.child(payload, "cornerSize") as? CGSize {
            return min(min(corner.width, corner.height), largest)
        }
        return kind == "ellipse" ? largest : nil
    }

    private static func cgImage(_ value: Any?) -> CGImage? {
        guard let value, let inner = Reflect.unwrap(value) else { return nil }
        let object = inner as AnyObject
        guard CFGetTypeID(object) == CGImage.typeID else { return nil }
        return (object as! CGImage)
    }

    private func shape(_ inner: Any, frame: CGRect, id: () -> Int) -> Node? {
        guard let path = Reflect.child(inner, ".0") as? Path, !path.isEmpty,
              let paint = Reflect.child(inner, ".1").flatMap({ Reflect.child($0, "paint") }),
              let fill = Paint(paint) else { return nil }
        let storage = Reflect.child(path, "storage").map { Reflect.enumCase($0) }

        func box(_ rect: CGRect, radius: CGFloat) -> Node? {
            guard rect.width > 0, rect.height > 0 else { return nil }
            let node = Node(id: id(), type: .view, frame: rect.offsetBy(dx: frame.minX, dy: frame.minY))
            fill.apply(to: &node.style)
            if radius > 0 { node.style.borderRadius = [min(radius, min(rect.width, rect.height) / 2)] }
            return node
        }

        switch storage?.name {
        case "rect":
            if let rect = storage?.payload as? CGRect { return box(rect, radius: 0) }
        case "roundedRect":
            if let rounded = storage?.payload, let rect = Reflect.child(rounded, "rect") as? CGRect,
               let corner = Reflect.child(rounded, "cornerSize") as? CGSize {
                return box(rect, radius: min(corner.width, corner.height))
            }
        case "ellipse":
            if let rect = storage?.payload as? CGRect, abs(rect.width - rect.height) < 0.5 { return box(rect, radius: rect.width / 2) }
        default:
            break
        }

        // Any other shape is recorded by its path.
        let bounds = path.boundingRect
        guard bounds.width > 0 || bounds.height > 0, bounds.width.isFinite, bounds.height.isFinite else { return nil }
        let space = CGRect(origin: .zero, size: frame.size).union(bounds)
        let node = Node(id: id(), type: .image, frame: space.offsetBy(dx: frame.minX, dy: frame.minY))
        node.fit = "fill"
        guard let data = Pictures.pathData(path.cgPath) else { return node }
        var drawn: [String: JSONValue] = ["type": "path", "d": .string(data), "fill": .string(fill.firstColor)]
        if (Reflect.value(inner, ".2", "isEOFilled") as? Bool) == true { drawn["fillRule"] = "evenodd" }
        var children: [JSONValue] = [.object(drawn)]
        if space.minX != 0 || space.minY != 0 {
            children = [["type": "group", "transform": [1, 0, 0, 1, .number(r2(-space.minX)), .number(r2(-space.minY))], "children": .array(children)]]
        }
        node.vector = ["width": .number(r2(space.width)), "height": .number(r2(space.height)), "children": .array(children)]
        return node
    }

    private func effect(_ name: String, _ inner: Any?, list: Any?, frame: CGRect, id: Int, host: Int, context: Context) throws -> Node? {
        let node = Node(id: id, type: .view, frame: frame)
        var context = context
        let unmaskedItself = context.unmaskedItself
        context.unmaskedItself = false
        var shadow: Shadow?
        var shift = CGPoint.zero
        // What lies over a scrolling view and does not scroll with it, and whether the view has any such thing.
        var over: [Node] = []
        var held = false

        switch name {
        case "opacity":
            if let opacity = inner as? Float {
                if opacity <= 0.001 { return nil }
                if opacity < 1 { node.style.opacity = Double(opacity) }
            }
        case "clip":
            node.style.clip = true
            if let inner, let path = Reflect.child(inner, ".0"), let radius = TreeReader.cornerRadius(of: path, in: frame.size) {
                node.style.borderRadius = [radius]
            }
        case "transform":
            if let inner {
                let (kind, data) = Reflect.enumCase(inner)
                if kind == "rotation", let data, let radians = Reflect.value(data, "angle", "radians") as? Double,
                   let anchor = Reflect.child(data, "anchor") as? CGPoint, frame.width > 0, frame.height > 0 {
                    node.style.transform = Transform(
                        rotation: radians * 180 / .pi, originX: Double(anchor.x / frame.width), originY: Double(anchor.y / frame.height)
                    )
                } else if kind == "affine", let affine = data as? CGAffineTransform {
                    let (transform, move) = Geometry.split(affine, size: frame.size)
                    node.frame.origin.x += move.x
                    node.frame.origin.y += move.y
                    if !transform.isIdentity { node.style.transform = transform }
                }
            }
        case "filter":
            if let inner {
                let (kind, data) = Reflect.enumCase(inner)
                if kind == "shadow", let data, let color = Colors.resolved(Reflect.child(data, "color")), color.opacity > 0,
                   let radius = Reflect.child(data, "radius") as? CGFloat {
                    let offset = Reflect.child(data, "offset") as? CGSize ?? .zero
                    shadow = Shadow(color: Colors.hex(color), offsetX: offset.width, offsetY: offset.height, blur: radius * 2)
                } else if kind == SwiftUINames.blurFilter, let data, let radius = Reflect.child(data, SwiftUINames.blurRadius) as? CGFloat,
                          radius.isFinite, radius > 0 {
                    node.style.blur = radius * 2
                } else if kind == SwiftUINames.colorMultiplyFilter, let color = Colors.resolved(data) {
                    // The color of a text or a symbol in the style of its place, such as on a material.
                    context.filters.append(.multiply(DrawnText.Tone(
                        red: CGFloat(color.red), green: CGFloat(color.green), blue: CGFloat(color.blue), alpha: CGFloat(color.opacity)
                    )))
                } else if kind == SwiftUINames.vibrantFilter, let data, let matrix = TreeReader.colorMatrix(data) {
                    context.filters.append(.vibrant(matrix))
                }
            }
        case SwiftUINames.glassShape:
            // From iOS 26: a shape drawn in a style, which glass is one of.
            if let inner, Blur.isGlass(Reflect.child(inner, SwiftUINames.shapeStyle)) {
                node.style.backdropBlur = 2 * Blur.glassRadius
                node.style.backgroundColor = Blur.glassTint(dark: dark)
                if case .value(let elements) = Reflect.path(inner, SwiftUINames.glassShapePath),
                   let first = Mirror(reflecting: elements).children.first?.value,
                   let path = Reflect.child(first, SwiftUINames.glassShapeElementPath),
                   let radius = TreeReader.cornerRadius(of: path, in: frame.size) {
                    node.style.borderRadius = [radius]
                }
            }
        case "properties":
            // The bits are kept in 8 bits on iOS 17 and 18, and in 32 on iOS 26.
            if let inner, let raw = Reflect.bits(Reflect.child(inner, "rawValue")) {
                // A lazy stack or grid keeps an item that scrolled away to use it again. It stays in the
                // list, at a place where it is not, and is not drawn.
                if raw & SwiftUINames.hiddenForReuseBit != 0 { return nil }
                // `rrUnmask()` on the same view wins.
                if raw & SwiftUINames.privacySensitiveBit != 0, !unmaskedItself { context.mask = true }
            }
        case "platformGroup":
            // The view SwiftUI draws a group of items in. A scrolling view's items are placed in its content.
            if let container = inner as? UIView,
               let scroll = (container as? UIScrollView) ?? container.subviews.lazy.compactMap({ $0 as? UIScrollView }).first {
                let inset = scroll.adjustedContentInset
                node.id = ids.id(for: scroll)
                node.scroll = CGPoint(x: max(0, scroll.contentOffset.x + inset.left), y: max(0, scroll.contentOffset.y + inset.top))
                node.contentSize = TreeReader.contentSize(of: scroll)
                shift = CGPoint(x: inset.left, y: inset.top)
                for edge in Blur.scrollEdges(in: scroll) {
                    // An edge that is not shown now is shown once the view scrolls. The view is held from
                    // the start, so that it does not move in the tree then.
                    held = true
                    let place = edge.convert(edge.bounds.origin, to: scroll)
                    let origin = CGPoint(x: place.x - scroll.bounds.minX, y: place.y - scroll.bounds.minY)
                    if let read = try view(edge, at: origin, context: context) { over.append(read) }
                }
            }
        default:
            // An effect that changes nothing the format records, or one the SDK does not know, is a plain view.
            break
        }

        if let list { node.children = try items(of: list, host: host, parent: id, context: context) }
        // A fill cut to the letters of a text, as `foregroundStyle` with a gradient draws a text
        // (specs/platforms/ios.md#text, rule 21).
        if name == "mask", let mask = inner.flatMap({ Reflect.child($0, ".0") }),
           let letters = TreeReader.filledLetters(content: node.children, mask: try items(of: mask, host: host, parent: id, context: context)) {
            node.children = letters
        }
        if name == "clip", node.children.count == 1, let material = node.children.first, material.type == .view,
           material.children.isEmpty, let strength = material.style.backdropBlur, material.frame.origin == .zero, material.frame.size == frame.size {
            // A material that fills the shape it is cut to is one wireframe: the shape, which blurs what is behind it.
            node.style.backdropBlur = strength
            node.style.backgroundColor = material.style.backgroundColor
            node.children = []
        }
        if node.children.count == 1, node.children[0].edge != nil {
            // An effect SwiftUI put around a marker's view. The view belongs to the list this effect is in.
            let only = node.children[0]
            only.frame.origin.x += node.frame.minX + shift.x
            only.frame.origin.y += node.frame.minY + shift.y
            return only
        }
        for child in node.children {
            if shift != .zero {
                child.frame.origin.x += shift.x
                child.frame.origin.y += shift.y
            }
            guard let shadow else { continue }
            if child.type == .text {
                child.style.textShadow = shadow
            } else if child.style.backgroundColor != nil || child.style.backgroundGradient != nil || child.type == .image {
                child.style.shadow = shadow
            }
        }
        // A pinned header and whatever else kept its place while the view scrolled lies over it too.
        let pinned = staying(in: node)
        guard held else {
            return pinned.isEmpty ? TreeReader.simplify(node) : TreeReader.held(node, with: pinned)
        }
        // The scrolling view and what lies over it are held by one view, so that only the first scrolls.
        let holder = Node(id: ids.id(for: ItemKey(host: host, identity: 0, parent: id, index: 0, kind: "over")), type: .view, frame: node.frame)
        node.frame.origin = .zero
        holder.children = [node] + pinned + over
        return holder
    }
}

/// What a shape is filled with.
struct Paint {
    var color: String?
    var gradient: Gradient?

    init?(_ paint: Any) {
        let name = Reflect.typeName(paint)
        if let stops = Reflect.value(paint, "gradient", "stops") {
            let read: [GradientStop] = Mirror(reflecting: stops).children.compactMap { stop in
                guard let color = Colors.resolved(Reflect.child(stop.value, "color")),
                      let location = Reflect.child(stop.value, "location") as? CGFloat else { return nil }
                return GradientStop(offset: location, color: Colors.hex(color))
            }
            guard let first = read.first else { return nil }
            if read.count >= 2, name.contains("LinearGradient"),
               let from = Reflect.child(paint, "startPoint") as? UnitPoint, let to = Reflect.child(paint, "endPoint") as? UnitPoint {
                gradient = Gradient(linear: true, stops: read, from: CGPoint(x: from.x, y: from.y), to: CGPoint(x: to.x, y: to.y))
            } else if read.count >= 2, name.contains("RadialGradient"),
                      let center = Reflect.child(paint, "center") as? UnitPoint, let radius = Reflect.child(paint, "endRadius") as? CGFloat {
                gradient = Gradient(linear: false, stops: read, center: CGPoint(x: center.x, y: center.y), radius: radius)
            } else {
                // A gradient of any other kind is recorded with its first color.
                color = first.color
            }
        } else if let resolved = Colors.resolved(paint) {
            guard resolved.opacity > 0 else { return nil }
            color = Colors.hex(resolved)
        } else {
            return nil
        }
    }

    var firstColor: String { color ?? gradient?.stops.first?.color ?? "#000000" }

    func apply(to style: inout Style) {
        if let gradient { style.backgroundGradient = gradient } else { style.backgroundColor = color }
    }
}

enum Geometry {
    /// The turn and the scale of a transform, with no move.
    static func transform(of affine: CGAffineTransform) -> Transform {
        let scaleX = (affine.a * affine.a + affine.b * affine.b).squareRoot()
        guard scaleX > 0 else { return Transform() }
        let determinant = affine.a * affine.d - affine.b * affine.c
        return Transform(
            rotation: Double(atan2(affine.b, affine.a)) * 180 / .pi, scaleX: Double(scaleX), scaleY: Double(determinant / scaleX)
        )
    }

    /// Splits a transform that SwiftUI applies from the top left corner of a box into the format's
    /// transform, around a point of the box, and a move of the box.
    static func split(_ affine: CGAffineTransform, size: CGSize) -> (Transform, CGPoint) {
        if affine.a == 1, affine.d == 1, affine.b == 0, affine.c == 0 { return (Transform(), CGPoint(x: affine.tx, y: affine.ty)) }
        var transform = transform(of: affine)
        // The point that stays in place: p = M p + t.
        let determinant = (1 - affine.a) * (1 - affine.d) - affine.b * affine.c
        if abs(determinant) > 1e-6, size.width > 0, size.height > 0 {
            let x = ((1 - affine.d) * affine.tx + affine.c * affine.ty) / determinant
            let y = (affine.b * affine.tx + (1 - affine.a) * affine.ty) / determinant
            transform.originX = Double(x / size.width)
            transform.originY = Double(y / size.height)
            return (transform, .zero)
        }
        // No single point stays in place: turn and scale around the middle, and move the box by the rest.
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        let moved = CGPoint(
            x: affine.a * middle.x + affine.c * middle.y + affine.tx, y: affine.b * middle.x + affine.d * middle.y + affine.ty
        )
        return (transform, CGPoint(x: moved.x - middle.x, y: moved.y - middle.y))
    }
}
