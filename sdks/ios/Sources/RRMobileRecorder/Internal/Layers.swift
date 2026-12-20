import AVFoundation
import ObjectiveC
import QuartzCore
import UIKit

/// What a layer is to the reader: the layers an app adds to its views, and what a view or a layer draws
/// in code (specs/feature-specs/008-uikit.md, rules 12 to 21). Main thread only.
enum Layers {
    enum Kind: Equatable {
        /// A layer that is recorded as a view, with its sublayers as children.
        case plain
        case shape
        case gradient
        case text
        /// A layer whose contents is a picture.
        case picture
        case video
        case camera
        /// A layer that draws what the SDK does not read: a placeholder labelled `drawing`.
        case drawing
        /// A layer of a class of Apple's that is not public, such as one UIKit blurs with.
        case leftOut
    }

    /// The public layer classes the reader knows, by name, and what each is. A class that comes from one
    /// of them in the app is read as it.
    private static let known: [String: Kind] = [
        "CALayer": .plain,
        "CATransformLayer": .plain,
        "CAScrollLayer": .plain,
        "CAShapeLayer": .shape,
        "CAGradientLayer": .gradient,
        "CATextLayer": .text,
        "AVPlayerLayer": .video,
        "AVSampleBufferDisplayLayer": .video,
        "AVCaptureVideoPreviewLayer": .camera,
        "CAReplicatorLayer": .drawing,
        "CAEmitterLayer": .drawing,
        "CATiledLayer": .drawing,
        "CAMetalLayer": .drawing,
        "CAEAGLLayer": .drawing,
    ]

    private static var kinds: [ObjectIdentifier: Kind] = [:]
    private static var apples: [ObjectIdentifier: Bool] = [:]
    private static var drawingViews: [ObjectIdentifier: Bool] = [:]

    /// What a layer is, by its class, by whether it draws in code, and, unless `contents` is false, by
    /// its contents.
    static func kind(of layer: CALayer, contents: Bool = true) -> Kind {
        let kind = classKind(of: type(of: layer))
        if kind == .drawing || kind == .leftOut { return kind }
        // A layer whose delegate draws its content in code, and is not a view: a view's drawing is the view's.
        if let delegate = layer.delegate, !(delegate is UIView), delegate.responds(to: #selector(CALayerDelegate.draw(_:in:))) {
            return .drawing
        }
        if contents, kind == .plain, let contents = layer.contents {
            return CFGetTypeID(contents as CFTypeRef) == CGImage.typeID ? .picture : .drawing
        }
        return kind
    }

    private static func classKind(of layerClass: AnyClass) -> Kind {
        let key = ObjectIdentifier(layerClass)
        if let known = kinds[key] { return known }
        var current: AnyClass? = layerClass
        var draws = false
        // The app's own classes, down to the first class of Apple's.
        while let checked = current, !isApples(checked) {
            if overrides(checked, #selector(CALayer.draw(in:))) { draws = true }
            current = class_getSuperclass(checked)
        }
        let kind: Kind = draws ? .drawing : current.flatMap { known[NSStringFromClass($0)] } ?? .leftOut
        kinds[key] = kind
        return kind
    }

    /// True when a view draws in `draw(_:)`: its class, or a class between it and the first class of
    /// Apple's, has a `draw(_:)` of its own.
    static func drawsItself(_ view: UIView) -> Bool {
        let viewClass: AnyClass = type(of: view)
        let key = ObjectIdentifier(viewClass)
        if let known = drawingViews[key] { return known }
        var current: AnyClass? = viewClass
        var found = false
        while let checked = current, !isApples(checked), !found {
            found = overrides(checked, #selector(UIView.draw(_:)))
            current = class_getSuperclass(checked)
        }
        drawingViews[key] = found
        return found
    }

    /// True for a view the app made its own: a plain `UIView`, or a view of a class of the app's. The
    /// layers inside such a view are the app's; those inside a view of Apple's are UIKit's own.
    static func isApps(_ view: UIView) -> Bool {
        let viewClass: AnyClass = type(of: view)
        // A table cell's content view is UIKit's class, but what is in it is the app's.
        return viewClass == UIView.self || !isApples(viewClass) || NSStringFromClass(viewClass) == "UITableViewCellContentView"
    }

    /// An attributed string of a text layer with Core Text's color key also under UIKit's, which the
    /// text reader reads: a text layer draws with either.
    static func withUIKitColors(_ string: NSAttributedString) -> NSAttributedString {
        let coreText = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
        var found = false
        string.enumerateAttribute(coreText, in: NSRange(location: 0, length: string.length)) { value, _, stop in
            if value != nil { found = true; stop.pointee = true }
        }
        guard found else { return string }
        let copy = NSMutableAttributedString(attributedString: string)
        string.enumerateAttribute(coreText, in: NSRange(location: 0, length: string.length)) { value, range, _ in
            guard let value, CFGetTypeID(value as CFTypeRef) == CGColor.typeID else { return }
            if copy.attribute(.foregroundColor, at: range.location, effectiveRange: nil) == nil {
                copy.addAttribute(.foregroundColor, value: UIColor(cgColor: value as! CGColor), range: range)
            }
        }
        return copy
    }

    /// True when a text is written from right to left: when the language it is most likely in is.
    static func isRightToLeft(_ text: String) -> Bool {
        guard !text.isEmpty,
              let language = CFStringTokenizerCopyBestStringLanguage(text as CFString, CFRange(location: 0, length: min(200, (text as NSString).length)))
        else { return false }
        return NSLocale.characterDirection(forLanguage: language as String) == .rightToLeft
    }

    /// True for one of UIKit's controls, pickers and bars, which build themselves from plain views of
    /// UIKit's: a wheel keeps its fade in a gradient layer of one.
    static func isUIKitPart(_ view: UIView) -> Bool {
        view is UIControl || view is UIPickerView || view is UINavigationBar || view is UIToolbar || view is UITabBar
            || view is UISearchBar
    }

    /// True for a class of Apple's: its code is in one of the system's frameworks, not in the app.
    static func isApples(_ someClass: AnyClass) -> Bool {
        let key = ObjectIdentifier(someClass)
        if let known = apples[key] { return known }
        var found = true
        if let image = class_getImageName(someClass) {
            let path = String(cString: image)
            found = path.contains("/System/Library/") || path.hasPrefix("/usr/lib/") || path.contains("/RuntimeRoot/usr/lib/")
        }
        apples[key] = found
        return found
    }

    /// True when a class has a method of its own for the selector, and does not only take its parent's.
    static func overrides(_ someClass: AnyClass, _ selector: Selector) -> Bool {
        guard let own = class_getInstanceMethod(someClass, selector) else { return false }
        guard let parent = class_getSuperclass(someClass), let inherited = class_getInstanceMethod(parent, selector) else { return true }
        return method_getImplementation(own) != method_getImplementation(inherited)
    }

    /// The radius of the corners a mask cuts, when it cuts a rectangle with rounded corners or a circle,
    /// in the box of what it masks. Nil for a mask of any other shape, which cuts at the box only.
    static func maskRadius(_ mask: CALayer, box: CGSize) -> CGFloat? {
        guard let shape = mask as? CAShapeLayer, let path = shape.path, mask.sublayers?.isEmpty ?? true else {
            // A plain layer that fills the box with a color and rounds its corners.
            if type(of: mask) == CALayer.self, mask.contents == nil, mask.backgroundColor != nil,
               mask.frame.insetBy(dx: -0.5, dy: -0.5).contains(CGRect(origin: .zero, size: box)) {
                return mask.cornerRadius
            }
            return nil
        }
        let bounds = path.boundingBoxOfPath.offsetBy(dx: mask.frame.minX, dy: mask.frame.minY)
        guard abs(bounds.minX) < 0.5, abs(bounds.minY) < 0.5, abs(bounds.width - box.width) < 0.5, abs(bounds.height - box.height) < 0.5 else { return nil }
        let local = path.boundingBoxOfPath
        let rule: CGPathFillRule = shape.fillRule == .evenOdd ? .evenOdd : .winding
        // The middle of each side is inside a rounded rectangle and a circle.
        let inset: CGFloat = 0.5
        let sides = [
            CGPoint(x: local.midX, y: local.minY + inset), CGPoint(x: local.midX, y: local.maxY - inset),
            CGPoint(x: local.minX + inset, y: local.midY), CGPoint(x: local.maxX - inset, y: local.midY),
            CGPoint(x: local.midX, y: local.midY),
        ]
        guard sides.allSatisfy({ path.contains($0, using: rule) }) else { return nil }
        // Along the diagonal from a corner, a corner of radius r begins at r(1 - 1/√2).
        let largest = min(local.width, local.height) / 2
        var low: CGFloat = 0
        var high = largest
        for _ in 0..<12 {
            let middle = (low + high) / 2
            if path.contains(CGPoint(x: local.minX + middle, y: local.minY + middle), using: rule) {
                high = middle
            } else {
                low = middle
            }
        }
        let radius = high / (1 - 1 / 2.0.squareRoot())
        return radius < 0.5 ? 0 : min(radius, largest)
    }
}

extension TreeReader {
    /// The wireframe of a layer the app added, with its sublayers; nil for one that shows nothing.
    func layer(_ layer: CALayer, at origin: CGPoint, context: Context, traits: UITraitCollection) -> Node? {
        guard !layer.isHidden, layer.opacity > 0.01, origin.x.isFinite, origin.y.isFinite else { return nil }
        let kind = Layers.kind(of: layer)
        guard kind != .leftOut else { return nil }
        let size = layer.bounds.size
        // A shape layer draws its path whatever its size; any other layer needs one.
        guard kind == .shape || (size.width > 0 && size.height > 0) else { return nil }
        let id = ids.id(for: layer)
        let node = Node(id: id, type: .view, frame: CGRect(origin: origin, size: size))

        switch kind {
        case .video, .camera, .drawing:
            guard size.width > 0, size.height > 0 else { return nil }
            node.type = .placeholder
            node.label = kind == .video ? "video" : kind == .camera ? "camera" : "drawing"
            placeLayer(layer, node: node)
            return node
        default:
            break
        }

        style(of: layer, into: node, traits: traits)
        var content: Node?
        switch kind {
        case .shape:
            content = shape(of: layer as! CAShapeLayer, id: id, traits: traits)
        case .gradient:
            gradient(of: layer as! CAGradientLayer, into: node, traits: traits)
        case .text:
            content = text(of: layer as! CATextLayer, id: id, context: context, traits: traits)
        case .picture:
            guard let picture = picture(of: layer, id: id, context: context) else { return nil }
            content = picture
        default:
            break
        }
        if content == nil, let mask = layer.mask, TreeReader.holdsNothing(layer),
           let letters = letters(of: mask, filling: node, box: layer.bounds, context: context, traits: traits) {
            node.children = [letters]
            return node
        }
        if let content { node.children.append(content) }
        node.children += sublayers(of: layer, context: context, traits: traits)
        return TreeReader.simplify(node)
    }

    /// The layers inside a layer the app added, from back to front, as Core Animation draws them.
    func sublayers(of layer: CALayer, context: Context, traits: UITraitCollection) -> [Node] {
        guard let sublayers = layer.sublayers, !sublayers.isEmpty else { return [] }
        let bounds = layer.bounds.origin
        return TreeReader.drawOrder(sublayers).compactMap { sub in
            self.layer(sub, at: TreeReader.origin(of: sub, in: bounds), context: context, traits: traits)
        }
    }

    /// The layers in the order they are drawn: by `zPosition`, and in their order where it is the same.
    static func drawOrder(_ layers: [CALayer]) -> [CALayer] {
        guard layers.contains(where: { $0.zPosition != 0 }) else { return layers }
        return layers.enumerated().sorted { ($0.element.zPosition, $0.offset) < ($1.element.zPosition, $1.offset) }.map(\.element)
    }

    /// Where a layer's box lies in the layer around it, before its own transform.
    static func origin(of layer: CALayer, in bounds: CGPoint) -> CGPoint {
        let anchor = layer.anchorPoint
        let size = layer.bounds.size
        return CGPoint(x: layer.position.x - size.width * anchor.x - bounds.x, y: layer.position.y - size.height * anchor.y - bounds.y)
    }

    /// What a layer says of its look, as a view's layer says it (specs/platforms/ios.md#uikit-views).
    private func style(of layer: CALayer, into node: Node, traits: UITraitCollection) {
        let size = layer.bounds.size
        if layer is CAShapeLayer == false, let color = layer.backgroundColor, let hex = Colors.hex(color), Colors.alpha(of: hex) > 0 {
            node.style.backgroundColor = hex
        }
        let largest = min(size.width, size.height) / 2
        if layer.cornerRadius > 0, largest > 0 {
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
        }
        if layer.borderWidth > 0, let border = layer.borderColor, let hex = Colors.hex(border), Colors.alpha(of: hex) > 0 {
            node.style.borderWidth = layer.borderWidth
            node.style.borderColor = hex
        }
        if layer.opacity < 1 { node.style.opacity = Double(layer.opacity) }
        if layer.masksToBounds { node.style.clip = true }
        clip(by: layer.mask, size: size, into: node)
        if layer.shadowOpacity > 0, let color = layer.shadowColor, let hex = Colors.hex(color, opacity: CGFloat(layer.shadowOpacity)),
           Colors.alpha(of: hex) > 0 {
            node.style.shadow = Shadow(color: hex, offsetX: layer.shadowOffset.width, offsetY: layer.shadowOffset.height, blur: layer.shadowRadius * 2)
        }
        if node.style.borderRadius != nil, node.style.backgroundColor == nil, node.style.borderWidth == nil, !node.style.clip {
            node.style.borderRadius = nil
        }
        placeLayer(layer, node: node)
    }

    /// Moves, turns and scales a layer's wireframe as its transform does in the plane of the screen.
    private func placeLayer(_ layer: CALayer, node: Node) {
        let transform = TreeReader.flat(layer) ?? CATransform3DGetAffineTransform(layer.transform)
        guard !transform.isIdentity, [transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty].allSatisfy(\.isFinite) else { return }
        node.frame.origin.x += transform.tx
        node.frame.origin.y += transform.ty
        guard node.type != .placeholder else { return }
        var turned = Geometry.transform(of: CGAffineTransform(a: transform.a, b: transform.b, c: transform.c, d: transform.d, tx: 0, ty: 0))
        turned.originX = Double(layer.anchorPoint.x)
        turned.originY = Double(layer.anchorPoint.y)
        if !turned.isIdentity { node.style.transform = turned }
    }

    /// A mask cuts what it masks at its box, and rounds the corners where the mask has round ones
    /// (specs/feature-specs/008-uikit.md, rule 15).
    func clip(by mask: CALayer?, size: CGSize, into node: Node) {
        guard let mask else { return }
        node.style.clip = true
        if node.style.borderRadius == nil, let radius = Layers.maskRadius(mask, box: size), radius > 0 {
            node.style.borderRadius = [radius]
        }
    }

    /// A mask that is a text, a label's or a text layer's, cuts what it masks to the text's letters.
    /// A view or a layer that shows only a fill, one color or an axial or radial gradient, is recorded
    /// as that text, filled with the color or the gradient (specs/feature-specs/008-uikit.md, rule 15).
    /// Returns the text, and leaves the node only what does not show through the letters: its opacity,
    /// its transform and its blur. Nil for any other mask or fill, which clips at the box.
    func letters(of mask: CALayer, filling node: Node, box: CGRect, context: Context, traits: UITraitCollection) -> Node? {
        let gradient = node.style.backgroundGradient
        let color = node.style.backgroundColor
        guard gradient != nil || color != nil, !mask.isHidden, mask.opacity > 0.01 else { return nil }
        let origin = TreeReader.origin(of: mask, in: box.origin)
        let text: Node
        if let label = mask.delegate as? UILabel, label.layer === mask {
            guard let read = try? view(label, at: origin, context: context, collapse: false), read.type == .text else { return nil }
            text = read
        } else if let layer = mask as? CATextLayer {
            guard let read = self.text(of: layer, id: ids.id(for: layer), context: context, traits: traits) else { return nil }
            read.frame.origin = origin
            text = read
        } else {
            return nil
        }
        // A text with a background masks its whole box, not its letters.
        guard text.style.backgroundColor == nil, text.style.backgroundGradient == nil else { return nil }
        // The letters show the fill, not the text's own colors.
        text.style.color = nil
        text.spans = text.spans?.compactMap { span in
            var span = span
            span.style.color = nil
            return span.style.isEmpty && !span.link ? nil : span
        }
        if text.spans?.isEmpty == true { text.spans = nil }
        if let gradient {
            text.style.colorGradient = TreeReader.rebased(gradient, from: box.size, to: text.frame)
        } else {
            text.style.color = color
        }
        var kept = Style()
        kept.opacity = node.style.opacity
        kept.transform = node.style.transform
        kept.blur = node.style.blur
        node.style = kept
        return text
    }

    /// A gradient given in fractions of one box, in fractions of another box placed in it.
    static func rebased(_ gradient: Gradient, from size: CGSize, to frame: CGRect) -> Gradient {
        guard frame.width > 0, frame.height > 0 else { return gradient }
        func point(_ fraction: CGPoint) -> CGPoint {
            CGPoint(x: (fraction.x * size.width - frame.minX) / frame.width, y: (fraction.y * size.height - frame.minY) / frame.height)
        }
        var out = gradient
        if gradient.linear {
            out.from = point(gradient.from)
            out.to = point(gradient.to)
        } else {
            out.center = point(gradient.center)
        }
        return out
    }

    /// True when a layer shows nothing inside it: no sublayer, or none that can be seen.
    static func holdsNothing(_ layer: CALayer) -> Bool {
        (layer.sublayers ?? []).allSatisfy { $0.isHidden || $0.opacity <= 0.01 }
    }

    /// A shape layer's path, as an image whose drawing holds it.
    func shape(of layer: CAShapeLayer, id: Int, traits: UITraitCollection) -> Node? {
        guard let path = layer.path, !path.isEmpty else { return nil }
        let stroke = layer.strokeColor.flatMap { Colors.hex($0) }.flatMap { Colors.alpha(of: $0) > 0 && layer.lineWidth > 0 ? $0 : nil }
        let fill = layer.fillColor.flatMap { Colors.hex($0) }.flatMap { Colors.alpha(of: $0) > 0 ? $0 : nil }
        guard stroke != nil || fill != nil else { return nil }
        // The outline reaches half its width past the path.
        let reach = stroke == nil ? 0 : layer.lineWidth / 2
        let extent = path.boundingBoxOfPath.insetBy(dx: -reach, dy: -reach)
        guard extent.width.isFinite, extent.height.isFinite else { return nil }
        let space = extent.width > 0 || extent.height > 0 ? extent : CGRect(origin: .zero, size: layer.bounds.size)
        let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "shape")
        let node = Node(id: ids.id(for: key), type: .image, frame: space)
        node.fit = "fill"
        guard let data = Pictures.pathData(path) else { return node }
        var drawn: [String: JSONValue] = ["type": "path", "d": .string(data)]
        if let fill { drawn["fill"] = .string(fill) }
        if layer.fillRule == .evenOdd { drawn["fillRule"] = "evenodd" }
        if let stroke {
            drawn["stroke"] = .string(stroke)
            if layer.lineWidth != 1 { drawn["strokeWidth"] = .number(r2(layer.lineWidth)) }
            switch layer.lineCap {
            case .round: drawn["lineCap"] = "round"
            case .square: drawn["lineCap"] = "square"
            default: break
            }
            switch layer.lineJoin {
            case .round: drawn["lineJoin"] = "round"
            case .bevel: drawn["lineJoin"] = "bevel"
            default: if layer.miterLimit != 4 { drawn["miterLimit"] = .number(r2(layer.miterLimit)) }
            }
            if layer.strokeStart > 0 || layer.strokeEnd < 1 {
                drawn["trim"] = [.number(r2(layer.strokeStart)), .number(r2(layer.strokeEnd)), .number(0)]
            }
        }
        var children: [JSONValue] = [.object(drawn)]
        if space.minX != 0 || space.minY != 0 {
            children = [["type": "group", "transform": [1, 0, 0, 1, .number(r2(-space.minX)), .number(r2(-space.minY))], "children": .array(children)]]
        }
        node.vector = ["width": .number(r2(space.width)), "height": .number(r2(space.height)), "children": .array(children)]
        return node
    }

    /// A gradient layer fills its box: axial and radial ones as a gradient, a conic one with its first color.
    func gradient(of layer: CAGradientLayer, into node: Node, traits: UITraitCollection) {
        let colors = (layer.colors ?? []).compactMap { value -> String? in
            let object = value as AnyObject
            guard CFGetTypeID(object) == CGColor.typeID else { return nil }
            return Colors.hex(object as! CGColor)
        }
        guard let first = colors.first else { return }
        guard colors.count > 1, layer.type != .conic else {
            node.style.backgroundColor = first
            return
        }
        let locations = layer.locations?.map { CGFloat($0.doubleValue) }
        let stops = colors.enumerated().map { index, color in
            GradientStop(offset: locations.flatMap { index < $0.count ? $0[index] : nil } ?? CGFloat(index) / CGFloat(colors.count - 1), color: color)
        }
        if layer.type == .radial {
            let size = layer.bounds.size
            var gradient = Gradient(linear: false, stops: stops)
            gradient.center = layer.startPoint
            gradient.radius = max(abs(layer.endPoint.x - layer.startPoint.x) * size.width, abs(layer.endPoint.y - layer.startPoint.y) * size.height)
            node.style.backgroundGradient = gradient
        } else {
            var gradient = Gradient(linear: true, stops: stops)
            gradient.from = layer.startPoint
            gradient.to = layer.endPoint
            node.style.backgroundGradient = gradient
        }
    }

    /// A text layer's string, laid out as the layer lays it out.
    func text(of layer: CATextLayer, id: Int, context: Context, traits: UITraitCollection) -> Node? {
        let string: NSAttributedString
        if let attributed = layer.string as? NSAttributedString {
            string = Layers.withUIKitColors(attributed)
        } else if let plain = layer.string as? String, !plain.isEmpty {
            var attributes: [NSAttributedString.Key: Any] = [.font: TreeReader.font(of: layer)]
            if let color = layer.foregroundColor { attributes[.foregroundColor] = UIColor(cgColor: color) }
            string = NSAttributedString(string: plain, attributes: attributes)
        } else {
            return nil
        }
        guard string.length > 0 else { return nil }
        let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "text")
        let node = Node(id: ids.id(for: key), type: .text, frame: CGRect(origin: .zero, size: layer.bounds.size))
        node.maskDecision = context.mask
        let alignment: NSTextAlignment? = switch layer.alignmentMode {
        case .center: .center
        case .right: .right
        case .left: .left
        case .justified: .justified
        default: nil
        }
        let truncation: NSLineBreakMode = switch layer.truncationMode {
        case .start: .byTruncatingHead
        case .middle: .byTruncatingMiddle
        case .end: .byTruncatingTail
        default: layer.isWrapped ? .byWordWrapping : .byClipping
        }
        traits.performAsCurrent {
            // A text layer lays out by the direction of its text's script, not by the view's.
            TextReader.fill(
                node, from: string, lineLimit: layer.isWrapped ? nil : 1, rightToLeft: Layers.isRightToLeft(string.string),
                alignment: alignment, fit: TextReader.Fit(truncation: truncation), cache: textCache
            )
        }
        return node
    }

    /// The font a text layer draws a plain string with: its `font`, a font or a font's name, at its `fontSize`.
    static func font(of layer: CATextLayer) -> UIFont {
        let size = layer.fontSize
        guard let font = layer.font else { return .systemFont(ofSize: size) }
        if let name = font as? String { return UIFont(name: name, size: size) ?? .systemFont(ofSize: size) }
        if let given = font as? UIFont { return given.withSize(size) }
        let object = font as AnyObject
        if CFGetTypeID(object) == CTFontGetTypeID() {
            return UIFont(name: CTFontCopyPostScriptName(object as! CTFont) as String, size: size) ?? .systemFont(ofSize: size)
        }
        if CFGetTypeID(object) == CGFont.typeID, let name = (object as! CGFont).postScriptName {
            return UIFont(name: name as String, size: size) ?? .systemFont(ofSize: size)
        }
        return .systemFont(ofSize: size)
    }

    /// A picture set as a layer's contents: an image, placed as the layer places it. Its pixels are not read.
    func picture(of layer: CALayer, id: Int, context: Context) -> Node? {
        if context.leavesPicturesOut { return nil }
        let key = ItemKey(host: id, identity: 0, parent: id, index: 0, kind: "picture")
        let node = Node(id: ids.id(for: key), type: .image, frame: CGRect(origin: .zero, size: layer.bounds.size))
        switch layer.contentsGravity {
        case .resize: node.fit = "fill"
        case .resizeAspectFill: node.fit = "cover"
        default: break
        }
        node.maskDecision = context.mask
        return node
    }
}
