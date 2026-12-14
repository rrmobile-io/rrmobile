import SwiftUI
import UIKit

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
        /// Inside an ignore marker, or a view that `ignoreSelector` matches.
        var ignore = false
        /// True while the one view an unmask marker is on is read: the marker decides before a selector
        /// or SwiftUI's own mark on that view does. Not true for the views inside it.
        var unmaskedItself = false
        /// Inside glass of a bar: the appearance its glyphs are drawn in, which is the window's and not the view's.
        var appearance: UITraitCollection?
    }

    let options: RecordOptions
    let ids: IDStore
    let pictures: Pictures
    private let texts = TextReader.Cache()
    private var listPath: [String]?
    private var rightToLeft = false
    private var screenScale: CGFloat = 3
    /// Whether the hosting view that is being read is in the dark appearance.
    private var dark = false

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
        let root = Node(id: IDStore.root, type: .root, frame: CGRect(origin: .zero, size: key.bounds.size))
        defer { ids.endReading() }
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
        let size = view.bounds.size
        guard size.width > 0, size.height > 0, size.width.isFinite, size.height.isFinite,
              origin.x.isFinite, origin.y.isFinite else { return nil }
        let hosting = TreeReader.isHostingView(view)
        if context.insideInput, hosting || view is UILabel || view is UITextView || view is UITextField { return nil }

        var context = context
        let unmaskedItself = context.unmaskedItself
        context.unmaskedItself = false
        let id = ids.id(for: view)
        let node = Node(id: id, type: .view, frame: CGRect(origin: origin, size: size))

        var identifier = view.accessibilityIdentifier.flatMap { $0.isEmpty ? nil : $0 }
        // UIKit gives the view of a symbol the symbol's name. That is not an identifier of the developer's.
        if let image = (view as? UIImageView)?.image, image.accessibilityIdentifier == identifier { identifier = nil }
        // SwiftUI gives some of its UIKit views the name of a class of its own.
        if identifier?.hasPrefix("_Tt") == true { identifier = nil }
        if let identifier {
            if options.blockSelector.contains(where: { $0.matches(identifier) }) {
                node.type = .placeholder
                node.label = "blocked"
                return node
            }
            if !unmaskedItself, options.maskTextSelector.contains(where: { $0.matches(identifier) }) { context.mask = true }
            if options.ignoreSelector.contains(where: { $0.matches(identifier) }) { context.ignore = true }
            node.identifier = identifier
        }

        if let label = TreeReader.placeholderLabel(for: view) {
            node.type = .placeholder
            node.label = label
            return node
        }

        layerStyle(of: view, into: node)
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
            if backdrop.leaf { return collapse ? TreeReader.passing(node) : node }
            if backdrop.bar {
                if node.style.borderRadius == nil { node.style.borderRadius = [min(size.width, size.height) / 2] }
                context.appearance = view.window?.traitCollection
            }
        }

        if hosting {
            if let list = try displayList(of: view) {
                dark = view.traitCollection.userInterfaceStyle == .dark
                node.children = try items(of: list, host: id, parent: id, context: context).filter { $0.edge == nil }
            }
        } else if let label = view as? UILabel {
            var string = label.attributedText ?? NSAttributedString(string: label.text ?? "")
            if string.length > 0 {
                node.type = .text
                node.maskDecision = context.mask
                var fit = TextReader.Fit(truncation: label.lineBreakMode)
                // A label that shrinks its one line to fit draws it as wide as itself. A text that fits by
                // shrinking is shown whole; one that stops at its smallest scale may still be cut.
                if label.adjustsFontSizeToFitWidth, label.numberOfLines == 1,
                   let scale = TextReader.fittingScale(string, width: size.width, least: label.minimumScaleFactor) {
                    string = TextReader.scaled(string, by: scale)
                    if scale > label.minimumScaleFactor + 0.001 { fit.cut = false }
                }
                TextReader.fill(
                    node, from: string, lineLimit: label.numberOfLines == 0 ? nil : label.numberOfLines,
                    rightToLeft: rightToLeft, alignment: label.textAlignment == .natural ? nil : label.textAlignment,
                    fit: fit, cache: texts
                )
                return node
            }
        } else if let field = view as? UITextField {
            try input(field, node: node, context: context)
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
                node.type = .text
                node.maskDecision = context.mask
                let limit = textView.textContainer.maximumNumberOfLines
                // A text view scrolls what does not fit its height. It cuts the text only at a number of lines.
                let fit = TextReader.Fit(truncation: textView.textContainer.lineBreakMode, cutsAtHeight: false)
                TextReader.fill(node, from: string, lineLimit: limit == 0 ? nil : limit, rightToLeft: rightToLeft, fit: fit, cache: texts)
                return node
            }
        } else if let toggle = view as? UISwitch {
            node.type = .switchControl
            node.checked = toggle.isOn
            node.ignored = context.ignore
            node.style = Style()
            return node
        } else if let slider = view as? UISlider {
            node.type = .slider
            node.number = Double(slider.value)
            node.minimum = Double(slider.minimumValue)
            node.maximum = Double(slider.maximumValue)
            node.ignored = context.ignore
            node.style = Style()
            return node
        } else if let progress = view as? UIProgressView {
            node.type = .progress
            node.shape = "linear"
            node.number = Double(progress.progress)
            node.style = Style()
            return node
        } else if let spinner = view as? UIActivityIndicatorView {
            guard spinner.isAnimating || !spinner.hidesWhenStopped else { return nil }
            node.type = .progress
            node.shape = "circular"
            node.style = Style()
            return node
        } else if let imageView = view as? UIImageView, let image = imageView.image {
            node.type = .image
            switch imageView.contentMode {
            case .scaleToFill, .redraw: node.fit = "fill"
            case .scaleAspectFill: node.fit = "cover"
            default: break
            }
            let template = image.renderingMode == .alwaysTemplate || (image.renderingMode == .automatic && image.isSymbolImage)
            node.isOneColor = template
            node.maskDecision = context.mask
            let traits = context.appearance ?? view.traitCollection
            if template, context.mask != true, let mask = image.cgImage, let tint = Colors.hex(imageView.tintColor, in: traits) {
                node.src = picture(mask: mask, tint: imageView.tintColor.resolvedColor(with: traits).cgColor, tintHex: tint, box: size)
            }
            return node
        } else if let scroll = view as? UIScrollView {
            let inset = scroll.adjustedContentInset
            node.scroll = CGPoint(x: max(0, scroll.contentOffset.x + inset.left), y: max(0, scroll.contentOffset.y + inset.top))
            node.children = try children(of: view, context: context, content: CGPoint(x: inset.left, y: inset.top))
        } else {
            node.children = try children(of: view, context: context)
        }
        return collapse ? TreeReader.passing(node) : node
    }

    private func children(of view: UIView, context: Context, content: CGPoint? = nil) throws -> [Node] {
        var nodes: [Node] = []
        let bounds = view.bounds.origin
        for sub in view.subviews {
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
            if let node = try self.view(sub, at: origin, context: context) { TreeReader.append(node, to: &nodes) }
        }
        return nodes
    }

    /// Reads a text field into `node`. A field that draws a border or a background, or that holds
    /// pictures beside its text, becomes a box that holds those and the input, so that the input's own
    /// box is where the text is.
    private func input(_ field: UITextField, node: Node, context: Context) throws {
        // What the field shows besides its value. No text is read inside it.
        var inner = context
        inner.insideInput = true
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
        input.inputKind = TreeReader.inputKind(
            keyboard: field.keyboardType, returnKey: field.returnKeyType, search: field is UISearchTextField, multiline: false
        )
        input.maskDecision = context.mask
        input.ignored = context.ignore
        if let font = field.font { TextReader.apply(font, to: &input.style) }
        if let color = field.textColor { input.style.color = Colors.hex(color, in: field.traitCollection) }
        input.style.textAlign = TextReader.side(field.textAlignment, rightToLeft: rightToLeft)

        guard value.isEmpty else { return }
        var placeholder = field.attributedPlaceholder ?? NSAttributedString(string: field.placeholder ?? "")
        guard placeholder.length > 0 else { return }
        if placeholder.attribute(.font, at: 0, effectiveRange: nil) == nil {
            let styled = NSMutableAttributedString(attributedString: placeholder)
            let all = NSRange(location: 0, length: styled.length)
            if let font = field.font { styled.addAttribute(.font, value: font, range: all) }
            if styled.attribute(.foregroundColor, at: 0, effectiveRange: nil) == nil {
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
            }
        }
        if layer.borderWidth > 0, let border = layer.borderColor, let hex = Colors.hex(border), Colors.alpha(of: hex) > 0 {
            node.style.borderWidth = layer.borderWidth
            node.style.borderColor = hex
        }
        if view.alpha < 1 { node.style.opacity = Double(view.alpha) }
        if view.clipsToBounds { node.style.clip = true }
        if layer.shadowOpacity > 0, let color = layer.shadowColor, let hex = Colors.hex(color, opacity: CGFloat(layer.shadowOpacity)),
           Colors.alpha(of: hex) > 0 {
            node.style.shadow = Shadow(color: hex, offsetX: layer.shadowOffset.width, offsetY: layer.shadowOffset.height, blur: layer.shadowRadius * 2)
        }
        // Rounded corners show only on something that is drawn or cut off.
        if node.style.borderRadius != nil, node.style.backgroundColor == nil, node.style.borderWidth == nil, !node.style.clip {
            node.style.borderRadius = nil
        }
        let transform = view.transform
        if !transform.isIdentity {
            // UIKit turns and scales a view around its anchor point, and its move is a move of the box.
            node.frame.origin.x += transform.tx
            node.frame.origin.y += transform.ty
            var turned = Geometry.transform(of: CGAffineTransform(a: transform.a, b: transform.b, c: transform.c, d: transform.d, tx: 0, ty: 0))
            turned.originX = Double(layer.anchorPoint.x)
            turned.originY = Double(layer.anchorPoint.y)
            if !turned.isIdentity { node.style.transform = turned }
        }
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
        guard node.children.count == 1 else { return node }
        let child = node.children[0]
        child.frame.origin.x += node.frame.minX
        child.frame.origin.y += node.frame.minY
        return child
    }

    /// The largest `inlineIconSize` that is used, in points.
    static let largestIcon = 1024

    private func picture(mask: CGImage, tint: CGColor, tintHex: String, box: CGSize) -> String? {
        // A picture larger than this is longer than the format allows whatever the option says.
        let limit = CGFloat(min(options.inlineIconSize, TreeReader.largestIcon))
        guard limit > 0, box.width <= limit + 0.01, box.height <= limit + 0.01 else { return nil }
        return pictures.dataURL(mask: mask, tint: tint, tintHex: tintHex, maxPixels: Int((limit * screenScale).rounded(.up)))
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

    /// True for the name of a class of SwiftUI's whose own name, without what it is generic over and
    /// without what it is nested in, holds the word.
    static func isHostingViewName(_ name: String) -> Bool {
        guard name.hasPrefix("SwiftUI.") else { return false }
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
            // Nothing of a blocked view is read.
            at = found.map { $0 + 1 } ?? limit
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
        if edge.view.kind == .unmask, inside.count == 1 {
            // The marker is on an input itself when the input is all it marks.
            let input = inside[0].type == .input ? inside[0] : inside[0].ownInput
            input?.unmaskedItself = true
        }
        guard let identifier else {
            nodes.append(contentsOf: inside)
            return
        }
        // One wireframe takes the identifier itself. More than one are put into a view that has it.
        if inside.count == 1 {
            let target = inside[0].ownInput ?? inside[0]
            if target.identifier == nil { target.identifier = identifier }
            if target.identifier == identifier {
                nodes.append(inside[0])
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
            TextReader.fill(node, from: string, lineLimit: lineLimit, rightToLeft: rightToLeft, fit: fit, cache: texts)
            return node
        case "image":
            guard frame.width > 0, frame.height > 0 else { return nil }
            let node = Node(id: id(), type: .image, frame: frame)
            node.fit = "fill"
            let tint = Colors.resolved(Reflect.child(inner, "maskColor"))
            node.isOneColor = tint != nil
            node.maskDecision = context.mask
            if context.mask != true, let tint,
               let contents = Reflect.child(inner, "contents"), let mask = TreeReader.cgImage(Reflect.enumCase(contents).payload) {
                let color = CGColor(srgbRed: CGFloat(tint.red), green: CGFloat(tint.green), blue: CGFloat(tint.blue), alpha: CGFloat(tint.opacity))
                node.src = picture(mask: mask, tint: color, tintHex: Colors.hex(tint), box: frame.size)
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
            return try self.view(view, at: frame.origin, context: context)
        case "drawing":
            guard frame.width > 0, frame.height > 0 else { return nil }
            let node = Node(id: id(), type: .placeholder, frame: frame)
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
        guard held else { return TreeReader.simplify(node) }
        // The scrolling view and what lies over it are held by one view, so that only the first scrolls.
        let holder = Node(id: ids.id(for: ItemKey(host: host, identity: 0, parent: id, index: 0, kind: "over")), type: .view, frame: node.frame)
        node.frame.origin = .zero
        holder.children = [node] + over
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
