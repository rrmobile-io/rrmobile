import Kingfisher
import UIKit

// The small parts the rows of the graphics, animation, gestures and unstructured sections share:
// the labelled tile, the picture most samples change, a layout that wraps, a network picture and
// a switch with its label. They mirror `Tile`, `Swatch`, `FlowLayout` and `ShopImage` of the SwiftUI side.

/// The picture most samples of these sections change: a gradient square with a white symbol.
/// The gradient is the view's own layer.
final class UKGFXSwatch: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    init(side: CGFloat = 56) {
        super.init(frame: .zero)
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        if let gradient = layer as? CAGradientLayer {
            gradient.startPoint = CGPoint(x: 0, y: 0)
            gradient.endPoint = CGPoint(x: 1, y: 1)
        }
        let symbol = UIImageView(image: UIImage(
            systemName: "tshirt.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: side * 0.45)
        ))
        symbol.tintColor = .white
        symbol.translatesAutoresizingMaskIntoConstraints = false
        addSubview(symbol)
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: side),
            heightAnchor.constraint(equalToConstant: side),
            symbol.centerXAnchor.constraint(equalTo: centerXAnchor),
            symbol.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        applyColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGFXSwatch, _: UITraitCollection) in
            view.applyColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func applyColors() {
        (layer as? CAGradientLayer)?.colors = [
            UKTheme.accent.resolvedColor(with: traitCollection).cgColor,
            UIColor.systemBlue.resolvedColor(with: traitCollection).cgColor,
        ]
    }
}

/// One small sample with its name under it, for the rows that show many variants side by side.
/// The sample sits in the middle of a box of a fixed size, or fills it.
final class UKGFXTile: UIView {
    let box = UIView()

    init(_ label: String, width: CGFloat = 84, height: CGFloat = 64, fills: Bool = false, content: UIView) {
        super.init(frame: .zero)
        box.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(content)
        if fills {
            content.pin(to: box)
        } else {
            NSLayoutConstraint.activate([
                content.centerXAnchor.constraint(equalTo: box.centerXAnchor),
                content.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            ])
        }
        let name = UKLabel(label, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        name.textAlignment = .center
        let column = UIStackView([box, name], spacing: 6, alignment: .center)
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: width),
            box.heightAnchor.constraint(equalToConstant: height),
            name.widthAnchor.constraint(equalToConstant: width),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// Puts its views in lines, left to right (right to left in that layout direction), and starts a
/// new line when one is full. Each view keeps the size its constraints give it. Add it to a row
/// with `fullWidth: true`: its height comes from its width.
final class UKGFXFlow: UIView {
    private let spacing: CGFloat
    private let lineSpacing: CGFloat
    private var height: CGFloat = 0

    init(_ views: [UIView], spacing: CGFloat = 8, lineSpacing: CGFloat? = nil) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing ?? spacing
        super.init(frame: .zero)
        views.forEach(add)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: UKGFXFlow, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Adds a view at the end of the last line.
    func add(_ view: UIView) {
        view.translatesAutoresizingMaskIntoConstraints = true
        addSubview(view)
        setNeedsLayout()
    }

    /// Replaces every view.
    func setViews(_ views: [UIView]) {
        subviews.forEach { $0.removeFromSuperview() }
        views.forEach(add)
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for view in subviews where !view.isHidden {
            var size = view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            size.width = min(size.width, max(width, 1))
            if x > 0, x + size.width > width {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            let origin = rightToLeft ? width - x - size.width : x
            view.frame = CGRect(x: origin, y: y, width: size.width, height: size.height)
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        let total = y + lineHeight
        if abs(total - height) > 0.5 {
            height = total
            invalidateIntrinsicContentSize()
        }
    }
}

/// A picture from the network in an image view, loaded by Kingfisher, on the quiet fill the shop
/// uses while it loads. The address is given to the recorder; the recorder reads no pixels.
final class UKGFXNetworkImage: UIView {
    let imageView = UIImageView()

    init(url: URL, padding: CGFloat = 12, mode: UIView.ContentMode = .scaleAspectFit) {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        clipsToBounds = true
        imageView.contentMode = mode
        imageView.clipsToBounds = true
        addSubview(imageView)
        imageView.pin(to: self, insets: NSDirectionalEdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding))
        imageView.kf.setImage(with: url, options: [.transition(.fade(0.2))])
        imageView.recordingImageURL(url)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A switch with its label before it, as wide as the row, as SwiftUI's `Toggle` is.
final class UKGFXToggle: UIView {
    let toggle = UISwitch()

    init(_ title: String, id: String, isOn: Bool = false, changed: @escaping (Bool) -> Void) {
        super.init(frame: .zero)
        let label = UKLabel(title, style: .bodyLarge)
        toggle.isOn = isOn
        toggle.accessibilityIdentifier = id
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
        toggle.addAction(UIAction { [weak toggle] _ in
            changed(toggle?.isOn ?? false)
        }, for: .valueChanged)
        let row = UIStackView([label, toggle], axis: .horizontal, spacing: 12, alignment: .center)
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A view that runs `update` on every layout and every change of theme, with implicit layer
/// animations turned off. A sample made of layers sets their frames, paths and colors there:
/// a layer's colors are fixed values, and do not follow the theme by themselves.
final class UKGFXLayerView: UIView {
    private let update: (UKGFXLayerView) -> Void

    init(width: CGFloat? = nil, height: CGFloat? = nil, update: @escaping (UKGFXLayerView) -> Void) {
        self.update = update
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        if let width { widthAnchor.constraint(equalToConstant: width).isActive = true }
        if let height { heightAnchor.constraint(equalToConstant: height).isActive = true }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGFXLayerView, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        traitCollection.performAsCurrent {
            update(self)
        }
        CATransaction.commit()
    }

    /// A color as a layer takes it, for the theme now on.
    func cg(_ color: UIColor) -> CGColor {
        color.resolvedColor(with: traitCollection).cgColor
    }
}

/// A dashed line around a view's bounds, so a sample can show where layout puts a view when that
/// differs from where the view is drawn. It takes no touches.
final class UKGFXDashedOutline: UIView {
    override class var layerClass: AnyClass { CAShapeLayer.self }

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        if let shape = layer as? CAShapeLayer {
            shape.fillColor = nil
            shape.lineWidth = 1
            shape.lineDashPattern = [4, 3]
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGFXDashedOutline, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let shape = layer as? CAShapeLayer else { return }
        shape.path = UIBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
        shape.strokeColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
    }

    /// Lays a dashed line over `view`, as the last of its subviews.
    static func over(_ view: UIView) {
        let outline = UKGFXDashedOutline()
        view.addSubview(outline)
        outline.pin(to: view)
    }
}

extension UIView {
    /// Gives the view a fixed size with constraints, and returns it.
    @discardableResult
    func gfxSized(_ width: CGFloat?, _ height: CGFloat?) -> Self {
        translatesAutoresizingMaskIntoConstraints = false
        if let width { widthAnchor.constraint(equalToConstant: width).isActive = true }
        if let height { heightAnchor.constraint(equalToConstant: height).isActive = true }
        return self
    }
}

extension UIView {
    /// Gives the view's layer a border in a color that follows the theme.
    func gfxBorder(_ color: UIColor, width: CGFloat) {
        layer.borderWidth = width
        layer.borderColor = color.resolvedColor(with: traitCollection).cgColor
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, _: UITraitCollection) in
            view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        }
    }
}
