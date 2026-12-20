import UIKit
import WebKit

/// A cheap look at the UI that says whether anything may have changed since the last one
/// (specs/platforms/ios.md#how-the-ui-is-observed). It reads no display list: for a hosting view it
/// takes the time the view last drew, and for a UIKit view what the reading would read from it.
/// Main thread only.
enum Look {
    /// Where a hosting view keeps the time it last drew, on the releases the list paths were tested on.
    static let drawTimePaths: [[String]] = [
        ["_base", "lastRenderTime", "seconds"],
        ["lastRenderTime", "seconds"],
    ]

    /// A number that differs from the last one when something on the screen may have changed.
    static func signature(of windows: [UIWindow], key: UIWindow) -> Int {
        var hasher = Hasher()
        hasher.combine(key.traitCollection.userInterfaceStyle.rawValue)
        hasher.combine(key.effectiveUserInterfaceLayoutDirection.rawValue)
        for window in windows {
            add(window.frame.origin, to: &hasher)
            add(window, to: &hasher)
        }
        return hasher.finalize()
    }

    /// Takes from a view all that `TreeReader.view` reads from it, so that a reading that would differ
    /// has a look that differs. `LookTests` holds the two together.
    private static func add(_ view: UIView, to hasher: inout Hasher, insideUIKitPart: Bool = false) {
        // As the reading does, a plain view inside one of UIKit's controls, pickers or bars is UIKit's.
        let insideUIKitPart = Layers.isApples(type(of: view)) ? insideUIKitPart || Layers.isUIKitPart(view) : false
        let apps = Layers.isApps(view) && !insideUIKitPart
        hasher.combine(ObjectIdentifier(view))
        // A marker's view is read whatever it looks like.
        if let marker = view as? MarkerView {
            hasher.combine(marker.kind)
            hasher.combine(marker.isStart)
        }
        // The reading leaves out a view that is hidden, with everything in it.
        guard !view.isHidden, view.alpha > 0.01 else { return }
        let layer = view.layer
        let bounds = view.bounds
        add(view.center, to: &hasher)
        add(bounds.origin, to: &hasher)
        hasher.combine(bounds.width)
        hasher.combine(bounds.height)
        add(layer.anchorPoint, to: &hasher)
        hasher.combine(view.alpha)
        let transform = view.transform
        if !transform.isIdentity {
            hasher.combine(transform.a)
            hasher.combine(transform.b)
            hasher.combine(transform.c)
            hasher.combine(transform.d)
            hasher.combine(transform.tx)
            hasher.combine(transform.ty)
        }
        // A view that is turned in three dimensions is read flat.
        let solid = layer.transform
        if !CATransform3DIsAffine(solid) {
            for part in [solid.m11, solid.m12, solid.m21, solid.m22, solid.m41, solid.m42, solid.m43] { hasher.combine(part) }
        }
        // So is what the layer does to its sublayers, as each column of a wheel moves its rows.
        let sub = layer.sublayerTransform
        if !CATransform3DIsIdentity(sub) {
            for part in [sub.m11, sub.m12, sub.m14, sub.m21, sub.m22, sub.m24, sub.m31, sub.m32, sub.m34, sub.m41, sub.m42, sub.m44] { hasher.combine(part) }
        }
        // Colors are read as they are in the view's own appearance, light or dark.
        hasher.combine(view.traitCollection.userInterfaceStyle.rawValue)
        if let color = layer.backgroundColor { hasher.combine(color) }
        if let color = layer.borderColor { hasher.combine(color) }
        hasher.combine(layer.borderWidth)
        hasher.combine(layer.cornerRadius)
        if layer.cornerRadius > 0 {
            hasher.combine(layer.maskedCorners.rawValue)
        } else if #available(iOS 26.0, *) {
            for corner in [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft] {
                hasher.combine(view.effectiveRadius(corner: corner))
            }
        }
        hasher.combine(layer.masksToBounds)
        hasher.combine(layer.shadowOpacity)
        if layer.shadowOpacity > 0 {
            if let color = layer.shadowColor { hasher.combine(color) }
            hasher.combine(layer.shadowOffset.width)
            hasher.combine(layer.shadowOffset.height)
            hasher.combine(layer.shadowRadius)
        }
        hasher.combine(layer.compositingFilter != nil)
        // A layer for video or for the camera makes the view a placeholder.
        hasher.combine(layer.sublayers?.count ?? 0)
        if let identifier = view.accessibilityIdentifier { hasher.combine(identifier) }
        // The markers of a UIKit view, and the layers the app gave it (specs/feature-specs/008-uikit.md).
        if let words = view.rrClass { hasher.combine(words) }
        if let picture = view as? UIImageView, let url = UIKitMarkers.imageUrl(of: picture) { hasher.combine(url) }
        if let mask = layer.mask { addLayer(mask, to: &hasher) }
        // A label as a mask is not in the view tree (specs/feature-specs/008-uikit.md, rule 15).
        if let label = layer.mask?.delegate as? UILabel {
            hasher.combine(label.attributedText)
            hasher.combine(label.font)
            hasher.combine(label.numberOfLines)
        }
        addContent(of: layer, to: &hasher, contents: apps)
        if apps, let sublayers = layer.sublayers, sublayers.count != view.subviews.count || sublayers.contains(where: { $0.zPosition != 0 }) {
            for sublayer in sublayers where !(sublayer.delegate is UIView) { addLayer(sublayer, to: &hasher) }
            for sublayer in sublayers { hasher.combine(sublayer.zPosition) }
        }

        if TreeReader.isHostingView(view) {
            hasher.combine(drawTime(of: view))
        } else if let label = view as? UILabel {
            hasher.combine(label.attributedText)
            hasher.combine(label.text)
            hasher.combine(label.font)
            hasher.combine(label.textColor)
            hasher.combine(label.numberOfLines)
            hasher.combine(label.textAlignment.rawValue)
        } else if let field = view as? UITextField {
            hasher.combine(field.text)
            hasher.combine((field as? UISearchTextField)?.tokens.count ?? 0)
            hasher.combine(field.placeholder)
            hasher.combine(field.attributedPlaceholder)
            hasher.combine(field.isFirstResponder)
            hasher.combine(field.isSecureTextEntry)
            hasher.combine(field.textContentType)
            hasher.combine(field.keyboardType.rawValue)
            hasher.combine(field.returnKeyType.rawValue)
            hasher.combine(field.font)
            hasher.combine(field.textColor)
            hasher.combine(field.textAlignment.rawValue)
        } else if let text = view as? UITextView {
            hasher.combine(text.isEditable)
            if text.isEditable {
                hasher.combine(text.text)
            } else {
                hasher.combine(text.attributedText)
                hasher.combine(text.textContainer.maximumNumberOfLines)
                // Where the text lies in the view (specs/feature-specs/008-uikit.md, rules 26 to 28).
                let container = text.textContainer
                for edge in [text.textContainerInset.top, text.textContainerInset.left, text.textContainerInset.bottom, text.textContainerInset.right] {
                    hasher.combine(edge)
                }
                hasher.combine(container.lineFragmentPadding)
                hasher.combine(container.size.width)
                hasher.combine(container.size.height)
                for path in container.exclusionPaths { add(path.bounds.origin, to: &hasher); hasher.combine(path.bounds.width); hasher.combine(path.bounds.height) }
            }
            hasher.combine(text.isFirstResponder)
            hasher.combine(text.isSecureTextEntry)
            hasher.combine(text.textContentType)
            hasher.combine(text.keyboardType.rawValue)
            hasher.combine(text.returnKeyType.rawValue)
            hasher.combine(text.font)
            hasher.combine(text.textColor)
        } else if let image = view as? UIImageView {
            hasher.combine(image.image)
            hasher.combine(image.contentMode.rawValue)
            hasher.combine(image.isHighlighted)
        } else if let toggle = view as? UISwitch {
            hasher.combine(toggle.isOn)
            hasher.combine(toggle.thumbTintColor)
        } else if let slider = view as? UISlider {
            hasher.combine(slider.value)
            hasher.combine(slider.minimumValue)
            hasher.combine(slider.maximumValue)
            hasher.combine(slider.minimumTrackTintColor)
            hasher.combine(slider.maximumTrackTintColor)
            hasher.combine(slider.thumbTintColor)
        } else if let progress = view as? UIProgressView {
            hasher.combine(progress.progress)
            hasher.combine(progress.progressViewStyle.rawValue)
            hasher.combine(progress.progressTintColor)
            hasher.combine(progress.trackTintColor)
            hasher.combine(progress.progressImage)
            hasher.combine(progress.trackImage)
        } else if let spinner = view as? UIActivityIndicatorView {
            hasher.combine(spinner.isAnimating)
            hasher.combine(spinner.hidesWhenStopped)
            hasher.combine(spinner.color)
        } else if let segmented = view as? UISegmentedControl {
            // Where the segments are is in the subviews, which are taken as any other.
            hasher.combine(segmented.selectedSegmentIndex)
            hasher.combine(segmented.numberOfSegments)
            hasher.combine(segmented.selectedSegmentTintColor)
            hasher.combine(segmented.backgroundImage(for: .normal, barMetrics: .default) != nil)
        } else if let paste = view as? UIPasteControl {
            // What the control shows is in its configuration (specs/platforms/ios.md#controls, rule 16).
            let configuration = paste.configuration
            hasher.combine(configuration.displayMode.rawValue)
            hasher.combine(String(describing: configuration.cornerStyle))
            hasher.combine(configuration.cornerRadius)
            hasher.combine(configuration.baseBackgroundColor)
            hasher.combine(configuration.baseForegroundColor)
            hasher.combine(paste.subviews.first?.alpha)
        } else if view is UIControl, UIKitNames.inherits(view, from: UIKitNames.appleButton) {
            hasher.combine(Reflect.integer(UIKitNames.appleButtonStyle, of: view))
            hasher.combine(TreeReader.appleButtonRadius(view))
            hasher.combine(view.accessibilityLabel)
        }
        // Whether the view blurs what is behind it. What an edge or glass of UIKit's own shows is in its
        // subviews and in the window's appearance, which are taken as any other.
        if let effect = view as? UIVisualEffectView { hasher.combine(Blur.backdrop(of: effect)?.tint) }
        hasher.combine(Blur.glassBeside(view) != nil)
        if let scroll = view as? UIScrollView {
            let inset = scroll.adjustedContentInset
            hasher.combine(inset.left)
            hasher.combine(inset.top)
        }
        if let control = view as? UIControl { hasher.combine(control.state.rawValue) }
        hasher.combine(view.tintColor)

        // Nothing inside a web view is read: it is a placeholder, or its page records itself.
        if view is WKWebView { return }
        for sub in view.subviews { add(sub, to: &hasher, insideUIKitPart: insideUIKitPart) }
    }

    /// Takes from a layer the app added all that the reading reads from it, with its sublayers.
    private static func addLayer(_ layer: CALayer, to hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(layer))
        hasher.combine(layer.isHidden)
        guard !layer.isHidden else { return }
        add(layer.position, to: &hasher)
        add(layer.bounds.origin, to: &hasher)
        hasher.combine(layer.bounds.width)
        hasher.combine(layer.bounds.height)
        add(layer.anchorPoint, to: &hasher)
        hasher.combine(layer.opacity)
        hasher.combine(layer.zPosition)
        let solid = layer.transform
        for part in [solid.m11, solid.m12, solid.m21, solid.m22, solid.m41, solid.m42] { hasher.combine(part) }
        if let color = layer.backgroundColor { hasher.combine(color) }
        if let color = layer.borderColor { hasher.combine(color) }
        hasher.combine(layer.borderWidth)
        hasher.combine(layer.cornerRadius)
        hasher.combine(layer.maskedCorners.rawValue)
        hasher.combine(layer.masksToBounds)
        hasher.combine(layer.shadowOpacity)
        if layer.shadowOpacity > 0 {
            if let color = layer.shadowColor { hasher.combine(color) }
            hasher.combine(layer.shadowOffset.width)
            hasher.combine(layer.shadowOffset.height)
            hasher.combine(layer.shadowRadius)
        }
        if let mask = layer.mask { addLayer(mask, to: &hasher) }
        addContent(of: layer, to: &hasher)
        for sublayer in layer.sublayers ?? [] { addLayer(sublayer, to: &hasher) }
    }

    /// What a shape, gradient, text or picture layer draws. A picture counts only where `contents` is
    /// true: the reading reads none in a view of Apple's.
    private static func addContent(of layer: CALayer, to hasher: inout Hasher, contents: Bool = true) {
        if let shape = layer as? CAShapeLayer {
            if let path = shape.path { hasher.combine(path) }
            if let color = shape.fillColor { hasher.combine(color) }
            if let color = shape.strokeColor { hasher.combine(color) }
            hasher.combine(shape.lineWidth)
            hasher.combine(shape.strokeStart)
            hasher.combine(shape.strokeEnd)
            hasher.combine(shape.lineCap.rawValue)
            hasher.combine(shape.lineJoin.rawValue)
        } else if let gradient = layer as? CAGradientLayer {
            hasher.combine(gradient.type.rawValue)
            for color in gradient.colors ?? [] { hasher.combine(String(describing: color)) }
            hasher.combine(gradient.locations)
            add(gradient.startPoint, to: &hasher)
            add(gradient.endPoint, to: &hasher)
        } else if let text = layer as? CATextLayer {
            if let string = text.string as? NSAttributedString { hasher.combine(string) } else if let string = text.string as? String { hasher.combine(string) }
            hasher.combine(text.fontSize)
            if let color = text.foregroundColor { hasher.combine(color) }
            hasher.combine(text.alignmentMode.rawValue)
            hasher.combine(text.isWrapped)
        } else if contents, let picture = layer.contents {
            hasher.combine(ObjectIdentifier(picture as AnyObject))
            hasher.combine(layer.contentsGravity.rawValue)
        }
    }

    /// The time a hosting view last drew. It stands still on a screen that does not change.
    static func drawTime(of host: UIView) -> Double {
        for path in drawTimePaths {
            if case .value(let seconds) = Reflect.path(host, path), let seconds = seconds as? Double { return seconds }
        }
        // Not found: the view counts as drawn every time, so nothing it shows is missed.
        return Date().timeIntervalSinceReferenceDate
    }

    private static func add(_ point: CGPoint, to hasher: inout Hasher) {
        hasher.combine(point.x)
        hasher.combine(point.y)
    }
}

/// Calls `tick` at most once per `interval` while the main thread has work, and not at all while it
/// has none: a screen nobody touches and nothing draws on costs nothing. Main thread only.
final class Watcher {
    private let interval: TimeInterval
    /// Looks at the UI. True when it found something, which keeps the ticks coming.
    private let tick: () -> Bool
    private var observer: CFRunLoopObserver?
    private var timer: Timer?
    /// True while the main thread is awake for the watcher's own timer and for nothing else.
    private var ownPass = false
    private var quietTicks = 0
    /// How many ticks in a row may find nothing before the timer stops. They cover what the queue still
    /// holds back: a slider that has to stand still, the last position of a scroll.
    private let patience: Int

    init(interval: TimeInterval, tick: @escaping () -> Bool) {
        self.interval = max(interval, 0.016)
        self.tick = tick
        patience = max(3, Int((0.6 / self.interval).rounded(.up)))
    }

    func start() {
        guard observer == nil else { return }
        // The main thread is about to sleep, so it has just done something: a touch, a timer, a frame.
        let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, .max) { [weak self] _, _ in
            guard let self else { return }
            if self.ownPass {
                self.ownPass = false
            } else {
                self.poke()
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
        self.observer = observer
        poke()
    }

    func stop() {
        if let observer { CFRunLoopRemoveObserver(CFRunLoopGetMain(), observer, .commonModes) }
        observer = nil
        timer?.invalidate()
        timer = nil
    }

    /// Something happened: look again soon.
    func poke() {
        quietTicks = 0
        arm()
    }

    private func arm() {
        guard timer == nil, observer != nil else { return }
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in self?.fired() }
        timer.tolerance = interval / 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func fired() {
        timer = nil
        guard observer != nil else { return }
        ownPass = true
        quietTicks = tick() ? 0 : quietTicks + 1
        if quietTicks < patience { arm() }
    }
}
