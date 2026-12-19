import UIKit

// The rows of section PRG: progress bars, spinners, rings drawn with layers, bars of the app's
// own, and a loading shimmer.

// MARK: - PRG-01

extension UKProgressSectionController {
    /// PRG-01: progress bars. A `UIProgressView` draws a track and a fill whose width is the
    /// value; the recorder must follow the fill as it changes, animated or not.
    func linearProgress() -> UKElementRow {
        let row = UKElementRow(id: "PRG-01", title: "Linear ProgressView")
        var value: Float = 0.4

        row.caption("UIProgressView, the default style")
        let plain = UIProgressView(progressViewStyle: .default)
        plain.accessibilityIdentifier = "PRG-01-plain"
        row.add(plain, fullWidth: true)

        row.caption("With a label above it, and the value in a label of the row's own")
        let labelled = UIProgressView(progressViewStyle: .default)
        let amount = UKLabel(style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1)
        let labels = UIStackView([UKLabel("Uploading the receipt", style: .bodyMedium, color: UKTheme.onSurface), labelled, amount], spacing: 6)
        labels.accessibilityIdentifier = "PRG-01-labels"
        row.add(labels, fullWidth: true)

        row.caption("progressTintColor and trackTintColor, in steps of an eighth")
        let tinted = UIProgressView(progressViewStyle: .default)
        tinted.progressTintColor = UKTheme.accent
        tinted.trackTintColor = UKTheme.accentContainer
        tinted.accessibilityIdentifier = "PRG-01-tinted"
        let steps = UKLabel(style: .bodyMedium, color: UKTheme.onSurface, lines: 1)
        row.add(UIStackView([steps, tinted], spacing: 6), fullWidth: true)

        row.caption("The bar style, as in a toolbar")
        let bar = UIProgressView(progressViewStyle: .bar)
        bar.accessibilityIdentifier = "PRG-01-bar"
        row.add(bar, fullWidth: true)

        row.caption("observedProgress: the bar follows a Progress of 10 units by itself")
        let observed = UIProgressView(progressViewStyle: .default)
        let progress = Progress(totalUnitCount: 10)
        observed.observedProgress = progress
        observed.accessibilityIdentifier = "PRG-01-observed"
        let units = UKReadout()
        row.add(UIStackView([observed, units], spacing: 6), fullWidth: true)

        let slider = UISlider()
        slider.value = value
        slider.accessibilityIdentifier = "PRG-01-slider"
        let readout = UKReadout()
        let show = { (animated: Bool) in
            plain.setProgress(value, animated: animated)
            labelled.setProgress(value, animated: animated)
            amount.text = "\(Int((value * 100).rounded())) of 100"
            let eighths = (value * 8).rounded()
            tinted.setProgress(eighths / 8, animated: animated)
            steps.text = "Steps done: \(Int(eighths)) of 8"
            bar.setProgress(value, animated: animated)
            progress.completedUnitCount = Int64((value * 10).rounded())
            units.text = "Progress: \(progress.completedUnitCount) of 10 units"
            slider.setValue(value, animated: animated)
            readout.text = "value: \(String(format: "%.1f", value))"
        }
        show(false)
        slider.addAction(UIAction { [weak slider] _ in
            value = slider?.value ?? value
            show(false)
        }, for: .valueChanged)
        row.caption("A slider that sets the value")
        row.add(slider, fullWidth: true)
        row.add(UKLAYFlowView([
            ukButton("Less", id: "PRG-01-less") {
                value = max(0, value - 0.2)
                show(true)
            },
            ukButton("More", id: "PRG-01-more") {
                value = min(1, value + 0.2)
                show(true)
            },
            ukButton("Animated to full", id: "PRG-01-animate") {
                value = 1
                show(true)
            },
        ]), fullWidth: true)
        row.add(readout)
        return row
    }
}

// MARK: - PRG-02

extension UKProgressSectionController {
    /// PRG-02: spinners. A `UIActivityIndicatorView` turns by itself while it animates, and may
    /// hide when it stops; the recorder sees a view whose drawing never settles.
    func circularProgress() -> UKElementRow {
        let row = UKElementRow(
            id: "PRG-02",
            title: "Circular ProgressView",
            note: "A spinner never stops by itself. It turns for as long as the switch is on."
        )
        var spinners: [UIActivityIndicatorView] = []
        func spinner(_ style: UIActivityIndicatorView.Style, hides: Bool = false, color: UIColor? = nil) -> UIActivityIndicatorView {
            let view = UIActivityIndicatorView(style: style)
            view.hidesWhenStopped = hides
            if let color { view.color = color }
            spinners.append(view)
            return view
        }
        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "PRG-02-toggle"
        row.add(UKLAYControlRow("Spinning", control: toggle), fullWidth: true)

        row.caption("The medium and large styles")
        let sizes = UIStackView([("medium", UIActivityIndicatorView.Style.medium), ("large", .large)].map { name, style in
            UIStackView([spinner(style), UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)], spacing: 6, alignment: .center) as UIView
        }, axis: .horizontal, spacing: 32, alignment: .bottom)
        sizes.accessibilityIdentifier = "PRG-02-sizes"
        row.add(sizes)

        row.caption("color, and a label beside it")
        let labelled = UIStackView([spinner(.large, color: UKTheme.accent), UKLabel("Loading the order", style: .bodyMedium, color: UKTheme.onSurface)], axis: .horizontal, spacing: 12, alignment: .center)
        labelled.accessibilityIdentifier = "PRG-02-label"
        row.add(labelled)

        row.caption("hidesWhenStopped true, then false: with the switch off, the first is gone and the second stands still")
        let hides = spinner(.medium, hides: true)
        hides.accessibilityIdentifier = "PRG-02-hides"
        let stays = spinner(.medium)
        stays.accessibilityIdentifier = "PRG-02-stays"
        let pair = UIStackView([UKStage(hides, alignment: .center), UKStage(stays, alignment: .center)], axis: .horizontal, spacing: 12, distribution: .fillEqually)
        pair.heightAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
        row.add(pair, fullWidth: true)

        let readout = UKReadout("isAnimating: false")
        row.add(readout)
        toggle.addAction(UIAction { [weak toggle] _ in
            let on = toggle?.isOn ?? false
            for spinner in spinners {
                if on { spinner.startAnimating() } else { spinner.stopAnimating() }
            }
            readout.text = "isAnimating: \(on)"
        }, for: .valueChanged)
        return row
    }
}

// MARK: - PRG-51

extension UKProgressSectionController {
    /// PRG-51: gauges. UIKit has none: these are drawn with layers. A `CAShapeLayer` draws the
    /// ring, and its `strokeEnd` is the value; the recorder must draw the part of the path the
    /// stroke covers.
    func gauges() -> UKElementRow {
        let row = UKElementRow(id: "PRG-51", title: "Gauge")
        let slider = UISlider()
        slider.minimumValue = 0
        slider.maximumValue = 100
        slider.value = 62
        slider.accessibilityIdentifier = "PRG-51-slider"
        row.add(slider, fullWidth: true)

        row.caption("A ring drawn by a CAShapeLayer, with the value inside and the range under it")
        let ring = UKPRGRing(size: 88, gradient: false)
        ring.accessibilityIdentifier = "PRG-51-ring"
        row.add(ring)

        row.caption("A linear capacity bar, with its labels")
        let linear = UKPRGLinearGauge()
        linear.accessibilityIdentifier = "PRG-51-linear"
        row.add(linear, fullWidth: true)

        row.caption("A ring whose stroke is a conic gradient: a CAGradientLayer masked by the ring's shape")
        let gradient = UKPRGRing(size: 88, gradient: true)
        gradient.accessibilityIdentifier = "PRG-51-gradient"
        row.add(gradient)

        let readout = UKReadout()
        row.add(readout)
        let show = { (value: Float) in
            let fraction = CGFloat(value / 100)
            ring.fraction = fraction
            linear.fraction = fraction
            gradient.fraction = fraction
            readout.text = "value: \(Int(value.rounded()))"
        }
        show(slider.value)
        slider.addAction(UIAction { [weak slider] _ in show(slider?.value ?? 0) }, for: .valueChanged)
        return row
    }
}

/// A ring whose stroke covers `fraction` of a circle, with the value in the middle. As a gauge
/// it has a title above and the range, 0 and 100, under it; as a progress ring it shows a
/// percentage and nothing else.
final class UKPRGRing: UIView {
    private let canvas: UKPRGRingCanvas
    private let value = UILabel()
    private let isGauge: Bool

    var fraction: CGFloat = 0 {
        didSet {
            canvas.fraction = fraction
            let number = Int((fraction * 100).rounded())
            value.text = isGauge ? "\(number)" : "\(number)%"
        }
    }

    init(size: CGFloat, gradient: Bool, gauge: Bool = true) {
        canvas = UKPRGRingCanvas(gradient: gradient)
        isGauge = gauge
        super.init(frame: .zero)
        value.font = UIFontMetrics(forTextStyle: .callout).scaledFont(for: .monospacedDigitSystemFont(ofSize: 16, weight: .semibold))
        value.adjustsFontForContentSizeCategory = true
        value.adjustsFontSizeToFitWidth = true
        value.minimumScaleFactor = 0.5
        value.textAlignment = .center
        value.textColor = UKTheme.onSurface
        canvas.addSubview(value)
        value.translatesAutoresizingMaskIntoConstraints = false
        let range = UIStackView([UKLabel("0", style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1), UIView(), UKLabel("100", style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)], axis: .horizontal, spacing: 8)
        let column = UIStackView([UKLabel("Stock", style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1), canvas, range], spacing: 4, alignment: .center)
        if !gauge {
            column.arrangedSubviews[0].isHidden = true
            range.isHidden = true
        }
        addSubview(column)
        column.pin(to: self)
        NSLayoutConstraint.activate([
            range.widthAnchor.constraint(greaterThanOrEqualTo: canvas.widthAnchor),
            canvas.widthAnchor.constraint(equalToConstant: size),
            canvas.heightAnchor.constraint(equalToConstant: size),
            value.centerXAnchor.constraint(equalTo: canvas.centerXAnchor),
            value.centerYAnchor.constraint(equalTo: canvas.centerYAnchor),
            value.widthAnchor.constraint(lessThanOrEqualTo: canvas.widthAnchor, constant: -28),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The ring itself: a track and a stroke drawn by shape layers, the stroke's `strokeEnd` being
/// the value. With `gradient`, the stroke is the mask of a conic gradient.
final class UKPRGRingCanvas: UIView {
    private let track = CAShapeLayer()
    private let stroke = CAShapeLayer()
    private let colors = CAGradientLayer()
    private let gradient: Bool
    private let lineWidth: CGFloat = 10

    var fraction: CGFloat = 0 {
        didSet {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            stroke.strokeEnd = max(0, min(1, fraction))
            CATransaction.commit()
        }
    }

    init(gradient: Bool) {
        self.gradient = gradient
        super.init(frame: .zero)
        track.fillColor = nil
        track.lineWidth = lineWidth
        stroke.fillColor = nil
        stroke.lineWidth = lineWidth
        stroke.lineCap = .round
        stroke.strokeEnd = 0
        layer.addSublayer(track)
        if gradient {
            colors.type = .conic
            colors.startPoint = CGPoint(x: 0.5, y: 0.5)
            colors.endPoint = CGPoint(x: 0.5, y: 0)
            stroke.strokeColor = UIColor.black.cgColor
            colors.mask = stroke
            layer.addSublayer(colors)
        } else {
            layer.addSublayer(stroke)
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPRGRingCanvas, _: UITraitCollection) in
            view.applyColors()
        }
        applyColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func applyColors() {
        track.strokeColor = UKTheme.surfaceContainerHighest.resolvedColor(with: traitCollection).cgColor
        if gradient {
            colors.colors = [UIColor.systemGreen, .systemYellow, .systemRed, .systemGreen].map { $0.resolvedColor(with: traitCollection).cgColor }
        } else {
            stroke.strokeColor = UKTheme.accent.resolvedColor(with: traitCollection).cgColor
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let inset = bounds.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        // From the top, clockwise. A layer does not mirror in a right-to-left layout.
        let path = UIBezierPath(arcCenter: CGPoint(x: inset.midX, y: inset.midY), radius: inset.width / 2, startAngle: -.pi / 2, endAngle: 1.5 * .pi, clockwise: true)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        track.path = path.cgPath
        stroke.path = path.cgPath
        if gradient {
            colors.frame = bounds
            stroke.frame = colors.bounds
        }
        CATransaction.commit()
    }
}

/// A bar that fills by `fraction`, with a title, the value, and the range under it.
final class UKPRGLinearGauge: UIView {
    private let fill = UIView()
    private let track = UIView()
    private let value = UKLabel(style: .labelMedium, color: UKTheme.onSurface, lines: 1)
    private var width: NSLayoutConstraint?

    var fraction: CGFloat = 0 {
        didSet {
            value.text = "\(Int((fraction * 100).rounded()))"
            width?.isActive = false
            width = fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: max(0.0001, min(1, fraction)))
            width?.isActive = true
        }
    }

    init(title: String = "Stock") {
        super.init(frame: .zero)
        track.backgroundColor = UKTheme.surfaceContainerHighest
        track.layer.cornerRadius = 6
        track.clipsToBounds = true
        fill.backgroundColor = UKTheme.accent
        fill.layer.cornerRadius = 6
        track.addSubview(fill)
        fill.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            track.heightAnchor.constraint(equalToConstant: 12),
            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
        ])
        let top = UIStackView([UKLabel(title, style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1), UIView(), value], axis: .horizontal)
        let range = UIStackView([UKLabel("0", style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1), UIView(), UKLabel("100", style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)], axis: .horizontal)
        let column = UIStackView([top, track, range], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - PRG-53

extension UKProgressSectionController {
    /// PRG-53: progress drawn the app's own way: a progress view with pictures for its track
    /// and fill, a bar made of two views, a ring, and steps.
    func customProgress() -> UKElementRow {
        let row = UKElementRow(id: "PRG-53", title: "Custom ProgressViewStyle", note: "The app draws these itself from the value it holds.")
        var value: CGFloat = 0.5

        row.caption("progressImage and trackImage: a UIProgressView with pictures of the app's own")
        let pictured = UKPRGPicturedProgress()
        pictured.accessibilityIdentifier = "PRG-53-images"
        row.add(pictured, fullWidth: true)

        row.caption("A bar of the row's own: the fill is a view whose width is a fraction of the track's")
        let bar = UKPRGLinearGauge(title: "Downloading the catalog")
        bar.accessibilityIdentifier = "PRG-53-bar"
        row.add(bar, fullWidth: true)

        row.caption("A ring with the percentage inside")
        let ring = UKPRGRing(size: 72, gradient: false, gauge: false)
        ring.accessibilityIdentifier = "PRG-53-ring"
        row.add(ring)

        row.caption("Five steps")
        let steps = UKPRGSteps(count: 5)
        steps.accessibilityIdentifier = "PRG-53-steps"
        row.add(steps, fullWidth: true)

        let show = { (animated: Bool) in
            let change = {
                pictured.setProgress(Float(value), animated: animated)
                bar.fraction = value
                ring.fraction = value
                steps.fraction = value
                bar.layoutIfNeeded()
                steps.layoutIfNeeded()
            }
            if animated { UIView.animate(withDuration: 0.3, animations: change) } else { change() }
        }
        show(false)
        row.add(UIStackView([
            ukButton("Less", id: "PRG-53-less") {
                value = max(0, value - 0.2)
                show(true)
            },
            ukButton("More", id: "PRG-53-more") {
                value = min(1, value + 0.2)
                show(true)
            },
        ], axis: .horizontal, spacing: 8))
        return row
    }
}

/// A `UIProgressView` whose fill is a picture of diagonal stripes and whose track is a rounded
/// gray picture. The pictures are drawn again when the theme changes.
final class UKPRGPicturedProgress: UIProgressView {
    init() {
        super.init(frame: .zero)
        progressViewStyle = .default
        heightAnchor.constraint(equalToConstant: 10).isActive = true
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPRGPicturedProgress, _: UITraitCollection) in
            view.drawPictures()
        }
        drawPictures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func drawPictures() {
        let traits = traitCollection
        let size = CGSize(width: 20, height: 10)
        let format = UIGraphicsImageRendererFormat(for: traits)
        let stripes = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UKTheme.accent.resolvedColor(with: traits).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UKTheme.accentContainer.resolvedColor(with: traits).setFill()
            for x in stride(from: -10.0, to: 20, by: 10) {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x, y: 10))
                path.addLine(to: CGPoint(x: x + 5, y: 10))
                path.addLine(to: CGPoint(x: x + 15, y: 0))
                path.addLine(to: CGPoint(x: x + 10, y: 0))
                path.close()
                path.fill()
            }
        }
        let track = UIGraphicsImageRenderer(size: CGSize(width: 11, height: 10), format: format).image { _ in
            UKTheme.surfaceContainerHighest.resolvedColor(with: traits).setFill()
            UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 11, height: 10), cornerRadius: 5).fill()
        }
        progressImage = stripes.resizableImage(withCapInsets: .zero, resizingMode: .tile)
        trackImage = track.resizableImage(withCapInsets: UIEdgeInsets(top: 0, left: 5, bottom: 0, right: 5), resizingMode: .stretch)
    }
}

/// A label, a row of capsules of which `fraction` are filled, and how many steps that is.
final class UKPRGSteps: UIView {
    private let capsules: [UIView]
    private let readout = UKReadout()

    var fraction: CGFloat = 0 {
        didSet {
            let done = Int((fraction * CGFloat(capsules.count)).rounded())
            for (index, capsule) in capsules.enumerated() {
                capsule.backgroundColor = index < done ? UKTheme.primary : UKTheme.surfaceContainerHighest
            }
            readout.text = "\(done) of \(capsules.count) steps"
        }
    }

    init(count: Int) {
        capsules = (0..<count).map { _ in
            let capsule = UIView()
            capsule.layer.cornerRadius = 4
            capsule.heightAnchor.constraint(equalToConstant: 8).isActive = true
            return capsule
        }
        super.init(frame: .zero)
        let line = UIStackView(capsules, axis: .horizontal, spacing: 4, distribution: .fillEqually)
        let column = UIStackView([UKLabel("Checkout", style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1), line, readout], spacing: 6)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - PRG-U01

extension UKProgressSectionController {
    /// PRG-U01: a loading shimmer. Gray blocks stand in for content that has not come yet, and a
    /// band of light moves across them: a gradient layer whose colors' locations are animated
    /// for as long as the switch is on.
    func shimmer() -> UKElementRow {
        let row = UKElementRow(id: "PRG-U01", title: "A loading shimmer", note: "The light moves without end while the switch is on.")
        let toggle = UISwitch()
        toggle.accessibilityIdentifier = "PRG-U01-toggle"
        row.add(UKLAYControlRow("Shimmering", control: toggle), fullWidth: true)
        let skeleton = UKPRGShimmerView()
        skeleton.accessibilityIdentifier = "PRG-U01-skeleton"
        row.add(skeleton, fullWidth: true)
        toggle.addAction(UIAction { [weak toggle, weak skeleton] _ in
            skeleton?.isShimmering = toggle?.isOn ?? false
        }, for: .valueChanged)
        return row
    }
}

/// Placeholders for two product rows: a square and three lines each. While `isShimmering`,
/// each block holds a gradient layer laid out in the whole view's coordinates, so the band of
/// light runs across all the blocks as one.
final class UKPRGShimmerView: UIView {
    private var blocks: [UIView] = []
    private var bands: [CAGradientLayer] = []

    var isShimmering = false {
        didSet { setNeedsLayout() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        var rows: [UIView] = []
        for _ in 0..<2 {
            let square = block(width: 56, height: 56)
            let lines = UIStackView([block(width: nil, height: 14), block(width: 140, height: 12), block(width: 80, height: 12)], spacing: 8, alignment: .leading)
            lines.arrangedSubviews[0].widthAnchor.constraint(equalTo: lines.widthAnchor).isActive = true
            rows.append(UIStackView([square, lines], axis: .horizontal, spacing: 12, alignment: .center))
        }
        let column = UIStackView(rows, spacing: 16)
        addSubview(column)
        column.pin(to: self)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPRGShimmerView, _: UITraitCollection) in
            view.applyColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func block(width: CGFloat?, height: CGFloat) -> UIView {
        let view = UIView()
        view.backgroundColor = UKTheme.surfaceContainerHighest
        view.layer.cornerRadius = min(6, height / 2)
        view.clipsToBounds = true
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        if let width { view.widthAnchor.constraint(equalToConstant: width).isActive = true }
        let band = CAGradientLayer()
        band.startPoint = CGPoint(x: 0, y: 0.5)
        band.endPoint = CGPoint(x: 1, y: 0.5)
        band.locations = [0.35, 0.5, 0.65]
        view.layer.addSublayer(band)
        blocks.append(view)
        bands.append(band)
        return view
    }

    private func applyColors() {
        let light = traitCollection.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.12) : UIColor.white.withAlphaComponent(0.6)
        for band in bands {
            band.colors = [UIColor.clear.cgColor, light.cgColor, UIColor.clear.cgColor]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyColors()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (block, band) in zip(blocks, bands) {
            band.frame = convert(bounds, to: block)
            band.isHidden = !isShimmering
        }
        CATransaction.commit()
        for band in bands {
            if isShimmering, band.animation(forKey: "shimmer") == nil {
                let animation = CABasicAnimation(keyPath: "locations")
                animation.fromValue = [-0.3, -0.15, 0]
                animation.toValue = [1, 1.15, 1.3]
                animation.duration = 1.4
                animation.repeatCount = .infinity
                // Added in the same pass, the bands start together and move as one.
                band.add(animation, forKey: "shimmer")
            } else if !isShimmering {
                band.removeAnimation(forKey: "shimmer")
            }
        }
    }
}
