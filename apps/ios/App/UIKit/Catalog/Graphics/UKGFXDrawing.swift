import UIKit

/// Rows GFX-06 to GFX-11 of the graphics section: symbol effects, drawing in code, and what
/// changes how a view is drawn.
enum UKGFXRows {
    // MARK: - GFX-06

    /// The layers inside a symbol move; the image view's frame does not change.
    static func symbolEffects() -> UKElementRow {
        let row = UKElementRow(id: "GFX-06", title: "Symbol effects", note: "The symbol's own layers move. The image view's frame does not change.")

        row.caption("One-shot effects, played each time Play is tapped: addSymbolEffect with nonRepeating")
        let bell = symbol("bell.fill")
        var oneShots: [(String, UIImageView)] = [("bounce", bell)]
        let wiggle = symbol("bell.badge.fill")
        let turn = symbol("arrow.trianglehead.2.clockwise")
        if #available(iOS 18, *) {
            oneShots += [("wiggle", wiggle), ("rotate", turn)]
        }
        let play = ukButton("Play", id: "GFX-06-play") {
            bell.addSymbolEffect(.bounce, options: .nonRepeating)
            if #available(iOS 18, *) {
                wiggle.addSymbolEffect(.wiggle, options: .nonRepeating)
                turn.addSymbolEffect(.rotate, options: .nonRepeating)
            }
        }
        row.add(UIStackView(oneShots.map { effect($0.0, $0.1) } + [play], axis: .horizontal, spacing: 24, alignment: .center))

        row.caption("Effects that repeat for as long as they are on: off at launch")
        let pulse = symbol("dot.radiowaves.left.and.right")
        let wifi = symbol("wifi")
        let heart = symbol("heart.fill")
        let gear = symbol("gearshape.fill")
        row.add(UKGFXToggle("Active", id: "GFX-06-active") { on in
            if on {
                pulse.addSymbolEffect(.pulse, options: .repeating)
                wifi.addSymbolEffect(.variableColor.iterative, options: .repeating)
                if #available(iOS 18, *) {
                    heart.addSymbolEffect(.breathe, options: .repeating)
                    gear.addSymbolEffect(.rotate, options: .repeating)
                }
            } else {
                pulse.removeSymbolEffect(ofType: .pulse)
                wifi.removeSymbolEffect(ofType: .variableColor)
                if #available(iOS 18, *) {
                    heart.removeSymbolEffect(ofType: .breathe)
                    gear.removeSymbolEffect(ofType: .rotate)
                }
            }
        }, fullWidth: true)
        var repeating = [effect("pulse", pulse), effect("variableColor", wifi)]
        if #available(iOS 18, *) {
            repeating += [effect("breathe", heart), effect("rotate", gear)]
        }
        row.add(UIStackView(repeating, axis: .horizontal, spacing: 24, alignment: .center))
        if #unavailable(iOS 18) {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }

        row.caption("setSymbolImage(_:contentTransition: .replace): one symbol turns into another")
        var muted = false
        let speaker = symbol("speaker.wave.2.fill")
        let replace = UIButton(configuration: .bordered())
        replace.accessibilityIdentifier = "GFX-06-replace"
        func showSound() {
            var configuration = replace.configuration ?? .bordered()
            configuration.title = muted ? "Muted" : "Sound on"
            configuration.image = UIImage(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
            configuration.imagePadding = 8
            // A button's own symbol transition is new in iOS 26. Before it, the image just changes.
            if #available(iOS 26, *) {
                configuration.symbolContentTransition = UISymbolContentTransition(.replace)
            }
            replace.configuration = configuration
            if let image = UIImage(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill") {
                speaker.setSymbolImage(image, contentTransition: .replace)
            }
        }
        replace.addAction(UIAction { _ in
            muted.toggle()
            showSound()
        }, for: .primaryActionTriggered)
        showSound()
        row.add(UIStackView([effect("image view", speaker), replace], axis: .horizontal, spacing: 24, alignment: .center))
        return row
    }

    private static func symbol(_ name: String) -> UIImageView {
        let view = UIImageView(image: UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 28)))
        view.tintColor = UKTheme.onSurface
        view.contentMode = .center
        view.gfxSized(nil, 36)
        return view
    }

    private static func effect(_ name: String, _ symbol: UIImageView) -> UIView {
        UIStackView([symbol, UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant)], spacing: 6, alignment: .center)
    }

    // MARK: - GFX-07

    /// Views that draw themselves. What they draw, lines, bars and text, are not views.
    static func canvases() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-07",
            title: "Canvas",
            note: "Each view draws itself in draw(_:). The lines, the bars and even the text inside it are drawn, and are not views."
        )
        row.caption("draw(_:) with UIBezierPath: lines, an arc, a filled path and a text")
        let canvas = UKGFXPathCanvas()
        canvas.accessibilityIdentifier = "GFX-07-canvas"
        row.add(canvas.gfxSized(nil, 110), fullWidth: true)

        row.caption("draw(_:) with Core Graphics: sales of one week, with a UILabel on top")
        let chart = UKGFXChartCanvas()
        chart.accessibilityIdentifier = "GFX-07-chart"
        chart.isAccessibilityElement = true
        chart.accessibilityLabel = "Sales of one week, highest on Sunday"
        // A subview over what the view draws: the recording keeps it in front of the drawing.
        let badge = UKLabel("This week", style: .labelSmall, color: UKTheme.onSurfaceVariant)
        badge.accessibilityIdentifier = "GFX-07-chart-badge"
        badge.translatesAutoresizingMaskIntoConstraints = false
        chart.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.topAnchor.constraint(equalTo: chart.topAnchor, constant: 4),
            badge.leadingAnchor.constraint(equalTo: chart.leadingAnchor, constant: 4),
        ])
        row.add(chart.gfxSized(nil, 130), fullWidth: true)

        row.caption("A CALayer whose delegate draws it in draw(_:in:): three rings")
        let host = UKGFXRingsView()
        host.accessibilityIdentifier = "GFX-07-layer"
        row.add(host)
        return row
    }

    // MARK: - GFX-08

    /// Every tile is the first picture with one change to how its layer is drawn.
    static func drawModifiers() -> UKElementRow {
        let row = UKElementRow(id: "GFX-08", title: "Draw modifiers", note: "Every tile is the first picture with one change to how its view or layer is drawn.")
        var tiles: [UIView] = []
        tiles.append(UKGFXTile("no change", content: UKGFXSwatch()))

        let faded = UKGFXSwatch()
        faded.alpha = 0.4
        tiles.append(UKGFXTile("alpha 0.4", content: faded))

        let round = UKGFXSwatch()
        round.layer.cornerRadius = 28
        round.clipsToBounds = true
        tiles.append(UKGFXTile("cornerRadius, clipsToBounds", content: round))

        let window = UIView().gfxSized(56, 40)
        window.clipsToBounds = true
        let large = UKGFXSwatch(side: 80)
        window.addSubview(large)
        NSLayoutConstraint.activate([
            large.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            large.centerYAnchor.constraint(equalTo: window.centerYAnchor),
        ])
        UKGFXDashedOutline.over(window)
        tiles.append(UKGFXTile("clipsToBounds", content: window))

        let masked = UKGFXSwatch()
        let fade = CAGradientLayer()
        fade.colors = [UIColor.black.cgColor, UIColor.clear.cgColor]
        fade.frame = CGRect(x: 0, y: 0, width: 56, height: 56)
        masked.layer.mask = fade
        tiles.append(UKGFXTile("layer.mask, a gradient", content: masked))

        let shadow = UKGFXSwatch(side: 48)
        shadow.layer.shadowColor = UIColor.black.cgColor
        shadow.layer.shadowOpacity = 0.35
        shadow.layer.shadowRadius = 6
        shadow.layer.shadowOffset = CGSize(width: 0, height: 4)
        tiles.append(UKGFXTile("shadow", content: shadow))

        let pathShadow = UKGFXSwatch(side: 48)
        pathShadow.layer.shadowColor = UIColor.black.cgColor
        pathShadow.layer.shadowOpacity = 0.35
        pathShadow.layer.shadowRadius = 6
        pathShadow.layer.shadowOffset = CGSize(width: 0, height: 4)
        pathShadow.layer.shadowPath = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 48, height: 48), cornerRadius: Radius.small).cgPath
        tiles.append(UKGFXTile("shadow with shadowPath", content: pathShadow))

        let blurred = UKGFXSwatch()
        let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
        blur.isUserInteractionEnabled = false
        blurred.addSubview(blur)
        blur.pin(to: blurred, insets: NSDirectionalEdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14))
        tiles.append(UKGFXTile("UIVisualEffectView, blur", width: 120, content: blurred))

        let dimmed = UIImageView(image: UIImage(systemName: "bag.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 32)))
        dimmed.tintColor = UKTheme.accent
        dimmed.tintAdjustmentMode = .dimmed
        tiles.append(UKGFXTile("tintAdjustmentMode dimmed", width: 120, content: dimmed))

        row.add(UKGFXFlow(tiles, spacing: 4), fullWidth: true)

        row.caption("layer.compositingFilter: the orange circle blends with the blue one behind it")
        let blends = [("multiply", "multiplyBlendMode"), ("screen", "screenBlendMode"), ("difference", "differenceBlendMode"), ("overlay", "overlayBlendMode")]
        let blendFlow = UKGFXFlow(blends.map { UKGFXTile($0.0, content: blend($0.1)) }, spacing: 4)
        blendFlow.accessibilityIdentifier = "GFX-08-blend"
        row.add(blendFlow, fullWidth: true)
        return row
    }

    /// An orange circle over a blue one; the orange one's layer blends with what is behind it.
    private static func blend(_ filter: String) -> UIView {
        let holder = UIView().gfxSized(60, 40)
        let blue = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        blue.backgroundColor = .systemBlue
        blue.layer.cornerRadius = 20
        let orange = UIView(frame: CGRect(x: 20, y: 0, width: 40, height: 40))
        orange.backgroundColor = .systemOrange
        orange.layer.cornerRadius = 20
        orange.layer.compositingFilter = filter
        holder.addSubview(blue)
        holder.addSubview(orange)
        return holder
    }

    // MARK: - GFX-09

    /// Transforms move what is drawn, not the frame that layout sees; and two layer settings
    /// that change how a group of views is put together.
    static func transformsAndLayers() -> UKElementRow {
        let row = UKElementRow(id: "GFX-09", title: "Transforms and layers")
        row.caption("Transforms: the view is drawn somewhere else, and layout still sees its frame, the dashed line")
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / 200
        var tilt = CATransform3DIdentity
        tilt.m34 = -1 / 160
        let transforms: [(String, CATransform3D)] = [
            ("rotation, 20 degrees", CATransform3DMakeAffineTransform(CGAffineTransform(rotationAngle: .pi / 9))),
            ("scale 1.3 by 0.6", CATransform3DMakeAffineTransform(CGAffineTransform(scaleX: 1.3, y: 0.6))),
            ("skew", CATransform3DMakeAffineTransform(CGAffineTransform(a: 1, b: 0, c: -0.4, d: 1, tx: 12, ty: 0))),
            ("3D turn, with perspective", CATransform3DRotate(perspective, .pi * 50 / 180, 0, 1, 0)),
            ("tilt back, with perspective", CATransform3DRotate(tilt, .pi / 3.5, 1, 0, 0)),
        ]
        var tiles = transforms.map { name, transform -> UIView in
            let (holder, swatch) = framedSwatch()
            swatch.layer.transform = transform
            return UKGFXTile(name, width: 104, content: holder)
        }
        let (anchored, corner) = framedSwatch()
        corner.layer.anchorPoint = .zero
        corner.transform = CGAffineTransform(rotationAngle: .pi / 9)
        // The layer is placed by its top left corner, so it is drawn from the middle of its frame.
        let room = UIView().gfxSized(104, 116)
        room.addSubview(anchored)
        NSLayoutConstraint.activate([
            anchored.topAnchor.constraint(equalTo: room.topAnchor, constant: 4),
            anchored.leadingAnchor.constraint(equalTo: room.leadingAnchor, constant: 8),
        ])
        tiles.append(UKGFXTile("anchorPoint (0, 0), then turned", width: 104, height: 116, content: room))
        let transformFlow = UKGFXFlow(tiles, spacing: 4)
        transformFlow.accessibilityIdentifier = "GFX-09-transforms"
        row.add(transformFlow, fullWidth: true)

        row.caption("allowsGroupOpacity: two boxes in a view at alpha 0.5. Off, each box fades by itself; on, they fade as one picture")
        let separate = overlapping()
        separate.layer.allowsGroupOpacity = false
        let together = overlapping()
        together.layer.allowsGroupOpacity = true
        let groups = UIStackView([UKGFXTile("off", width: 104, content: separate), UKGFXTile("on", width: 104, content: together)], axis: .horizontal, spacing: 24)
        groups.accessibilityIdentifier = "GFX-09-group-opacity"
        row.add(groups)

        row.caption("shouldRasterize: 120 circles drawn off screen into one bitmap, which is used again while nothing in it changes")
        let circles = (0..<120).map { index -> UIView in
            let circle = UIView(frame: CGRect(x: 0, y: 0, width: 28, height: 28))
            circle.layer.cornerRadius = 14
            circle.backgroundColor = UIColor(hue: CGFloat(index) / 120, saturation: 0.8, brightness: 0.95, alpha: 0.5)
            return circle
        }
        let cloud = UKGFXLayerView(height: 84) { view in
            let middle = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            for (index, circle) in view.subviews.enumerated() {
                let step = Double(index)
                circle.center = CGPoint(x: middle.x + cos(step * 0.42) * step, y: middle.y + sin(step * 0.42) * 26)
            }
            view.layer.rasterizationScale = view.traitCollection.displayScale
        }
        circles.forEach(cloud.addSubview)
        cloud.layer.shouldRasterize = true
        cloud.accessibilityIdentifier = "GFX-09-group"
        row.add(cloud, fullWidth: true)
        return row
    }

    /// A swatch in a holder of its own size, with a dashed line around the holder.
    private static func framedSwatch() -> (UIView, UKGFXSwatch) {
        let holder = UIView().gfxSized(56, 56)
        let swatch = UKGFXSwatch()
        holder.addSubview(swatch)
        NSLayoutConstraint.activate([
            swatch.centerXAnchor.constraint(equalTo: holder.centerXAnchor),
            swatch.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
        ])
        UKGFXDashedOutline.over(holder)
        return (holder, swatch)
    }

    private static func overlapping() -> UIView {
        let holder = UIView().gfxSized(68, 56)
        holder.alpha = 0.5
        for (color, origin) in [(UKTheme.primary, CGPoint(x: 0, y: 0)), (UKTheme.accent, CGPoint(x: 24, y: 12))] {
            let box = UIView(frame: CGRect(origin: origin, size: CGSize(width: 44, height: 44)))
            box.backgroundColor = color
            box.layer.cornerRadius = 6
            holder.addSubview(box)
        }
        return holder
    }

    // MARK: - GFX-10

    /// What can fill a view's background: a color, a repeated picture, a gradient layer.
    static func backgrounds() -> UKElementRow {
        let row = UKElementRow(id: "GFX-10", title: "Backgrounds")
        let color = UIView()
        color.backgroundColor = UKTheme.accent
        color.layer.cornerRadius = Radius.small
        color.layer.cornerCurve = .continuous

        let pattern = UKGFXLayerView { view in
            view.backgroundColor = UIColor(patternImage: stripes(view.traitCollection))
        }
        pattern.layer.cornerRadius = Radius.small
        pattern.layer.cornerCurve = .continuous
        pattern.clipsToBounds = true

        let gradient = CAGradientLayer()
        let behind = UKGFXLayerView { view in
            gradient.frame = view.bounds
            gradient.colors = [view.cg(UKTheme.accent), view.cg(.systemPurple), view.cg(.systemBlue)]
            gradient.startPoint = CGPoint(x: 0, y: 0)
            gradient.endPoint = CGPoint(x: 1, y: 1)
        }
        behind.layer.insertSublayer(gradient, at: 0)
        behind.layer.cornerRadius = Radius.small
        behind.layer.cornerCurve = .continuous
        behind.clipsToBounds = true
        let over = UKLabel("Text", style: .labelLarge, color: .white)
        over.textAlignment = .center
        behind.addSubview(over)
        over.pin(to: behind)

        row.add(UKGFXFlow([
            UKGFXTile("backgroundColor", width: 112, fills: true, content: color),
            UKGFXTile("UIColor(patternImage:)", width: 112, fills: true, content: pattern),
            UKGFXTile("CAGradientLayer behind a label", width: 112, fills: true, content: behind),
        ], spacing: 4), fullWidth: true)

        row.caption("A background in a shape, behind a text")
        let season = UKGFXLayerView { view in
            guard let layer = view.layer.sublayers?.first as? CAGradientLayer else { return }
            layer.frame = view.bounds
            layer.cornerRadius = view.bounds.height / 2
            layer.colors = [view.cg(.systemBlue), view.cg(.systemPurple)]
            layer.startPoint = CGPoint(x: 0, y: 0.5)
            layer.endPoint = CGPoint(x: 1, y: 0.5)
        }
        season.layer.addSublayer(CAGradientLayer())
        padded(UKLabel("New season", style: .labelLarge, color: .white, lines: 1), in: season, horizontal: 16, vertical: 10)

        let sale = UKGFXLayerView { view in
            view.layer.cornerRadius = view.bounds.width / 2
        }
        sale.backgroundColor = UKTheme.accent
        padded(UKLabel("Sale", style: .labelLarge, color: UKTheme.onAccent, lines: 1), in: sale, horizontal: 18, vertical: 18)
        sale.widthAnchor.constraint(equalTo: sale.heightAnchor).isActive = true

        let few = UKGFXLayerView { view in
            view.layer.cornerRadius = 16
            // Top leading and bottom trailing, in either layout direction.
            view.layer.maskedCorners = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
                ? [.layerMaxXMinYCorner, .layerMinXMaxYCorner]
                : [.layerMinXMinYCorner, .layerMaxXMaxYCorner]
        }
        few.backgroundColor = UKTheme.surfaceContainerHighest
        padded(UKLabel("Final few", style: .labelLarge, color: UKTheme.onSurface, lines: 1), in: few, horizontal: 16, vertical: 10)
        row.add(UKGFXFlow([season, sale, few], spacing: 12), fullWidth: true)
        row.caption("The last one rounds two corners only, with maskedCorners")
        return row
    }

    /// Diagonal stripes in the accent, as a picture of 12 by 12 points that the pattern repeats.
    private static func stripes(_ traits: UITraitCollection) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 12))
        return renderer.image { context in
            UKTheme.accentContainer.resolvedColor(with: traits).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 12, height: 12))
            UKTheme.accent.resolvedColor(with: traits).setStroke()
            let line = UIBezierPath()
            line.lineWidth = 3
            line.move(to: CGPoint(x: -3, y: 15))
            line.addLine(to: CGPoint(x: 15, y: -3))
            line.move(to: CGPoint(x: -9, y: 9))
            line.addLine(to: CGPoint(x: 9, y: -9))
            line.move(to: CGPoint(x: 3, y: 21))
            line.addLine(to: CGPoint(x: 21, y: 3))
            line.stroke()
        }
    }

    private static func padded(_ label: UILabel, in view: UIView, horizontal: CGFloat, vertical: CGFloat) {
        label.textAlignment = .center
        view.addSubview(label)
        label.pin(to: view, insets: NSDirectionalEdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal))
    }

    // MARK: - GFX-11

    /// Borders drawn by the layer and strokes drawn by a shape layer.
    static func borders() -> UKElementRow {
        let row = UKElementRow(id: "GFX-11", title: "Borders")
        let square = UIView().gfxSized(72, 48)
        square.gfxBorder(UKTheme.onSurface, width: 2)

        let rounded = UIView().gfxSized(72, 48)
        rounded.layer.cornerRadius = Radius.small
        rounded.layer.cornerCurve = .continuous
        rounded.gfxBorder(UKTheme.accent, width: 4)

        let dash = CAShapeLayer()
        let dashed = UKGFXLayerView(width: 72, height: 48) { view in
            dash.frame = view.bounds
            dash.path = UIBezierPath(roundedRect: view.bounds.insetBy(dx: 1, dy: 1), cornerRadius: Radius.small).cgPath
            dash.fillColor = nil
            dash.strokeColor = view.cg(UKTheme.onSurface)
            dash.lineWidth = 2
            dash.lineCap = .round
            dash.lineDashPattern = [6, 5]
        }
        dashed.layer.addSublayer(dash)

        let conic = CAGradientLayer()
        let ring = CAShapeLayer()
        let gradientRing = UKGFXLayerView(width: 56, height: 56) { view in
            conic.frame = view.bounds
            conic.type = .conic
            conic.startPoint = CGPoint(x: 0.5, y: 0.5)
            conic.endPoint = CGPoint(x: 0.5, y: 0)
            conic.colors = [view.cg(.systemBlue), view.cg(.systemPurple), view.cg(UKTheme.accent), view.cg(.systemBlue)]
            ring.frame = view.bounds
            ring.path = UIBezierPath(ovalIn: view.bounds.insetBy(dx: 3, dy: 3)).cgPath
            ring.fillColor = nil
            ring.strokeColor = UIColor.black.cgColor
            ring.lineWidth = 6
        }
        conic.mask = ring
        gradientRing.layer.addSublayer(conic)

        row.add(UKGFXFlow([
            UKGFXTile("layer.border", width: 100, content: square),
            UKGFXTile("border with corners", width: 100, content: rounded),
            UKGFXTile("dashed, CAShapeLayer", width: 100, content: dashed),
            UKGFXTile("gradient, masked by a ring", width: 100, content: gradientRing),
        ], spacing: 4), fullWidth: true)

        row.caption("layer.border is drawn inside the bounds; a shape layer's stroke is centered on its path, half outside it. The dashed line is the frame of each")
        let inside = UIView().gfxSized(52, 52)
        inside.layer.cornerRadius = 26
        inside.gfxBorder(UKTheme.accent.withAlphaComponent(0.7), width: 10)
        UKGFXDashedOutline.over(inside)
        let stroke = CAShapeLayer()
        let centered = UKGFXLayerView(width: 52, height: 52) { view in
            stroke.frame = view.bounds
            stroke.path = UIBezierPath(ovalIn: view.bounds).cgPath
            stroke.fillColor = nil
            stroke.strokeColor = view.cg(UKTheme.accent.withAlphaComponent(0.7))
            stroke.lineWidth = 10
        }
        centered.layer.addSublayer(stroke)
        UKGFXDashedOutline.over(centered)
        let compare = UIStackView([inside, centered], axis: .horizontal, spacing: 32)
        row.add(UKPaddingView(compare, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 0)))

        row.caption("A border in a shape, around a text")
        let capsule = UKGFXLayerView { view in
            view.layer.cornerRadius = view.bounds.height / 2
            view.layer.borderWidth = 1.5
            view.layer.borderColor = view.cg(UKTheme.onSurface)
        }
        padded(UKLabel("Free returns", style: .labelLarge, color: UKTheme.onSurface, lines: 1), in: capsule, horizontal: 16, vertical: 10)
        row.add(capsule)
        return row
    }
}

// MARK: - The drawing views of GFX-07

/// Lines, an arc, a filled path and a text, drawn with UIBezierPath in draw(_:).
final class UKGFXPathCanvas: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        contentMode = .redraw
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { (view: UKGFXPathCanvas, _: UITraitCollection) in
            view.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func draw(_ rect: CGRect) {
        let grid = UIBezierPath()
        for x in stride(from: 0, through: bounds.width, by: 24) {
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: bounds.height))
        }
        grid.lineWidth = 0.5
        UKTheme.outline.withAlphaComponent(0.35).setStroke()
        grid.stroke()

        let zigzag = UIBezierPath()
        zigzag.move(to: CGPoint(x: 12, y: 84))
        for step in 1...6 {
            zigzag.addLine(to: CGPoint(x: 12 + CGFloat(step) * 18, y: step.isMultiple(of: 2) ? 84 : 52))
        }
        zigzag.lineWidth = 3
        zigzag.lineCapStyle = .round
        zigzag.lineJoinStyle = .round
        UKTheme.onSurface.setStroke()
        zigzag.stroke()

        let arc = UIBezierPath(arcCenter: CGPoint(x: 176, y: 62), radius: 34, startAngle: .pi, endAngle: .pi * 350 / 180, clockwise: true)
        arc.lineWidth = 8
        arc.lineCapStyle = .round
        UKTheme.accent.setStroke()
        arc.stroke()

        let drop = UIBezierPath()
        drop.move(to: CGPoint(x: 262, y: 24))
        drop.addCurve(to: CGPoint(x: 262, y: 96), controlPoint1: CGPoint(x: 310, y: 60), controlPoint2: CGPoint(x: 292, y: 96))
        drop.addCurve(to: CGPoint(x: 262, y: 24), controlPoint1: CGPoint(x: 232, y: 96), controlPoint2: CGPoint(x: 214, y: 60))
        if let context = UIGraphicsGetCurrentContext(),
           let gradient = CGGradient(colorsSpace: nil, colors: [UIColor.systemBlue.cgColor, UIColor.systemPurple.cgColor] as CFArray, locations: nil) {
            context.saveGState()
            drop.addClip()
            context.drawLinearGradient(gradient, start: CGPoint(x: 262, y: 24), end: CGPoint(x: 262, y: 96), options: [])
            context.restoreGState()
        }

        let label = "Drawn text" as NSString
        label.draw(at: CGPoint(x: 12, y: 8), withAttributes: [
            .font: UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .semibold), compatibleWith: traitCollection),
            .foregroundColor: UKTheme.onSurface,
        ])
    }
}

/// A small bar and line chart drawn with Core Graphics calls in draw(_:).
final class UKGFXChartCanvas: UIView {
    private static let sales: [CGFloat] = [12, 18, 9, 22, 27, 16, 31]
    private static let days = ["M", "T", "W", "T", "F", "S", "S"]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { (view: UKGFXChartCanvas, _: UITraitCollection) in
            view.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let top = Self.sales.max() ?? 1
        let slot = bounds.width / CGFloat(Self.sales.count)
        let floor = bounds.height - 20
        let line = CGMutablePath()
        let font = UIFontMetrics(forTextStyle: .caption2).scaledFont(for: .systemFont(ofSize: 11), compatibleWith: traitCollection)
        for (index, value) in Self.sales.enumerated() {
            let height = (floor - 12) * value / top
            let middle = slot * (CGFloat(index) + 0.5)
            let bar = CGRect(x: middle - slot * 0.3, y: floor - height, width: slot * 0.6, height: height)
            context.addPath(CGPath(roundedRect: bar, cornerWidth: 4, cornerHeight: 4, transform: nil))
            context.setFillColor(UKTheme.accentContainer.cgColor)
            context.fillPath()
            let point = CGPoint(x: middle, y: floor - height)
            if index == 0 {
                line.move(to: point)
            } else {
                line.addLine(to: point)
            }
            context.setFillColor(UKTheme.accent.cgColor)
            context.fillEllipse(in: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6))
            let day = Self.days[index] as NSString
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UKTheme.onSurfaceVariant]
            let size = day.size(withAttributes: attributes)
            day.draw(at: CGPoint(x: middle - size.width / 2, y: bounds.height - 8 - size.height / 2), withAttributes: attributes)
        }
        context.addPath(line)
        context.setStrokeColor(UKTheme.accent.cgColor)
        context.setLineWidth(2)
        context.strokePath()
    }
}

/// A view with one more layer in it, which is not a view's own: the layer asks its delegate to
/// draw three rings.
final class UKGFXRingsView: UIView {
    private let drawer = Drawer()
    private let rings = CALayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gfxSized(96, 96)
        drawer.host = self
        rings.delegate = drawer
        layer.addSublayer(rings)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGFXRingsView, _: UITraitCollection) in
            view.rings.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        rings.frame = bounds
        rings.contentsScale = traitCollection.displayScale
        rings.setNeedsDisplay()
    }

    private final class Drawer: NSObject, CALayerDelegate {
        weak var host: UIView?

        func draw(_ layer: CALayer, in context: CGContext) {
            let traits = host?.traitCollection ?? UITraitCollection.current
            let center = CGPoint(x: layer.bounds.midX, y: layer.bounds.midY)
            let rings: [(CGFloat, UIColor, CGFloat)] = [(42, UKTheme.accent, 0.8), (30, .systemBlue, 0.55), (18, .systemGreen, 0.35)]
            context.setLineWidth(9)
            context.setLineCap(.round)
            for (radius, color, fraction) in rings {
                context.setStrokeColor(color.withAlphaComponent(0.2).resolvedColor(with: traits).cgColor)
                context.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
                context.strokePath()
                context.setStrokeColor(color.resolvedColor(with: traits).cgColor)
                context.addArc(center: center, radius: radius, startAngle: -.pi / 2, endAngle: -.pi / 2 + .pi * 2 * fraction, clockwise: false)
                context.strokePath()
            }
        }
    }
}
