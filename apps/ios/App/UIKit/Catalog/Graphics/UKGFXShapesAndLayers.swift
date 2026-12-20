import MetalKit
import UIKit

/// Rows GFX-12, GFX-13, GFX-51, GFX-53 and GFX-U01 to GFX-U05 of the graphics section: shapes,
/// Metal, a view redrawn every frame, colors, and the layers and pictures only UIKit has.
enum UKGFXLayerRows {
    // MARK: - GFX-12

    /// Shapes made of paths, drawn by `CAShapeLayer`s.
    static func shapes() -> UKElementRow {
        let row = UKElementRow(id: "GFX-12", title: "Shapes", note: "Each shape is a CAShapeLayer with a UIBezierPath or a CGPath, not a view.")
        var tiles: [UIView] = [
            shape("UIBezierPath(rect:)") { UIBezierPath(rect: $0).cgPath },
            shape("roundedRect, circular corners") { CGPath(roundedRect: $0, cornerWidth: 18, cornerHeight: 18, transform: nil) },
            shape("roundedRect, continuous corners") { UIBezierPath(roundedRect: $0, cornerRadius: 18).cgPath },
            shape("four corners of their own") { uneven(in: $0) },
            shape("capsule") { UIBezierPath(roundedRect: $0, cornerRadius: $0.height / 2).cgPath },
            shape("ovalIn, a circle") { UIBezierPath(ovalIn: square(in: $0)).cgPath },
            shape("ovalIn, an ellipse") { UIBezierPath(ovalIn: $0).cgPath },
            shape("a path of lines") { rect in
                let path = UIBezierPath()
                path.move(to: CGPoint(x: rect.midX, y: rect.minY + 2))
                path.addLine(to: CGPoint(x: rect.maxX - 2, y: rect.maxY - 2))
                path.addLine(to: CGPoint(x: rect.minX + 2, y: rect.maxY - 2))
                path.close()
                return path.cgPath
            },
            shape("a star") { star(in: $0, points: 5, inner: 0.45) },
            shape("an arc, stroked", stroked: true) { rect in
                UIBezierPath(arcCenter: CGPoint(x: rect.midX, y: rect.midY + 8), radius: 26, startAngle: .pi, endAngle: 0, clockwise: true).cgPath
            },
            shape("fill and stroke", fillAndStroke: true) { star(in: $0.insetBy(dx: 2, dy: 2), points: 5, inner: 0.45) },
            shape("strokeStart 0.1, strokeEnd 0.75", stroked: true, trim: (0.1, 0.75)) { UIBezierPath(ovalIn: square(in: $0).insetBy(dx: 4, dy: 4)).cgPath },
            shape("fillRule nonZero") { pentagram(in: $0) },
            shape("fillRule evenOdd", rule: .evenOdd) { pentagram(in: $0) },
            shape("CGPath union") { rect in
                let left = CGPath(ellipseIn: CGRect(x: rect.midX - 36, y: rect.midY - 22, width: 44, height: 44), transform: nil)
                let right = CGPath(ellipseIn: CGRect(x: rect.midX - 8, y: rect.midY - 22, width: 44, height: 44), transform: nil)
                return left.union(right)
            },
            shape("CGPath subtracting") { rect in
                let whole = CGPath(ellipseIn: CGRect(x: rect.midX - 24, y: rect.midY - 24, width: 48, height: 48), transform: nil)
                let bite = CGPath(ellipseIn: CGRect(x: rect.midX - 8, y: rect.midY - 34, width: 48, height: 48), transform: nil)
                return whole.subtracting(bite)
            },
        ]
        if #available(iOS 26, *) {
            let outer = UIView().gfxSized(72, 52)
            outer.backgroundColor = UKTheme.surfaceContainerHighest
            outer.cornerConfiguration = .uniformCorners(radius: 22)
            let inner = UIView()
            inner.backgroundColor = UKTheme.accent
            inner.cornerConfiguration = .corners(radius: .containerConcentric())
            outer.addSubview(inner)
            inner.pin(to: outer, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
            tiles.append(UKGFXTile("cornerConfiguration, containerConcentric", width: 150, content: outer))
        } else {
            tiles.append(UKGFXTile("Concentric corners need iOS 26", width: 150, content: UIView()))
        }
        let flow = UKGFXFlow(tiles, spacing: 8)
        flow.accessibilityIdentifier = "GFX-12-shapes"
        row.add(flow, fullWidth: true)
        return row
    }

    private static func shape(
        _ name: String,
        stroked: Bool = false,
        fillAndStroke: Bool = false,
        trim: (CGFloat, CGFloat)? = nil,
        rule: CAShapeLayerFillRule = .nonZero,
        path: @escaping (CGRect) -> CGPath
    ) -> UIView {
        let layer = CAShapeLayer()
        let view = UKGFXLayerView(width: 72, height: 52) { view in
            layer.frame = view.bounds
            layer.path = path(view.bounds)
            layer.fillRule = rule
            if stroked {
                layer.fillColor = nil
                layer.strokeColor = view.cg(UKTheme.accent)
                layer.lineWidth = 8
                layer.lineCap = .round
            } else if fillAndStroke {
                layer.fillColor = view.cg(UKTheme.accentContainer)
                layer.strokeColor = view.cg(UKTheme.accent)
                layer.lineWidth = 3
                layer.lineJoin = .round
            } else {
                layer.fillColor = view.cg(UKTheme.accent)
            }
            if let trim {
                layer.strokeStart = trim.0
                layer.strokeEnd = trim.1
            }
        }
        view.layer.addSublayer(layer)
        return UKGFXTile(name, width: 150, content: view)
    }

    private static func square(in rect: CGRect) -> CGRect {
        let side = min(rect.width, rect.height)
        return CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
    }

    /// A rectangle with 24 points at the top left and bottom right corners, and 4 at the others.
    private static func uneven(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        let big: CGFloat = 24
        let small: CGFloat = 4
        path.move(to: CGPoint(x: rect.minX + big, y: rect.minY))
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: small)
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY), radius: big)
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.minY), radius: small)
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY), radius: big)
        path.closeSubpath()
        return path
    }

    private static func star(in rect: CGRect, points: Int, inner: CGFloat) -> CGPath {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let path = CGMutablePath()
        for step in 0..<(points * 2) {
            let radius = step.isMultiple(of: 2) ? outer : outer * inner
            let angle = CGFloat(step) * .pi / CGFloat(points) - .pi / 2
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    /// A five-pointed star drawn in one stroke, so its lines cross: the fill rule decides whether
    /// the middle is inside.
    private static func pentagram(in rect: CGRect) -> CGPath {
        let center = CGPoint(x: rect.midX, y: rect.midY + 2)
        let radius = min(rect.width, rect.height) / 2
        let path = CGMutablePath()
        for step in 0..<5 {
            let angle = CGFloat(step * 2) * 2 * .pi / 5 - .pi / 2
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    // MARK: - GFX-13

    /// An `MTKView`: one view whose pixels the graphics chip makes. Here Metal clears it to a
    /// color, which changes 30 times a second while it runs.
    static func metal() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-13",
            title: "A Metal view",
            note: "An MTKView is one UIKit view. What is inside it is drawn by the graphics chip: here Metal clears it to a color, "
                + "which changes 30 times a second while it runs."
        )
        guard let view = UKGFXMetalView.make() else {
            row.add(UKGFXNoMetal(), fullWidth: true)
            return row
        }
        view.layer.cornerRadius = Radius.medium
        view.layer.cornerCurve = .continuous
        view.clipsToBounds = true
        view.accessibilityIdentifier = "GFX-13-view"
        row.add(view.gfxSized(nil, 160), fullWidth: true)
        row.add(UKGFXToggle("Running", id: "GFX-13-running") { on in
            view.running = on
        }, fullWidth: true)
        return row
    }

    // MARK: - GFX-51

    /// A view drawn again on every frame of the screen, by a display link, with no state of the
    /// app changing. SwiftUI's TimelineView does the same.
    static func displayLink() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-51",
            title: "TimelineView",
            note: "A CADisplayLink calls the app on every frame of the screen. The view is drawn again each time, with no other state changing in the app."
        )
        let clock = UILabel()
        clock.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .monospacedSystemFont(ofSize: 22, weight: .semibold))
        clock.adjustsFontForContentSizeCategory = true
        clock.textColor = UKTheme.onSurface
        clock.accessibilityIdentifier = "GFX-51-clock"
        let wave = UKGFXWaveView(clock: clock)
        wave.accessibilityIdentifier = "GFX-51-wave"
        row.caption("A clock, set again when its second changes")
        row.add(clock)
        row.caption("A sine wave drawn in draw(_:) on every frame")
        row.add(wave.gfxSized(nil, 80), fullWidth: true)
        row.add(UKGFXToggle("Running", id: "GFX-51-running") { on in
            wave.running = on
        }, fullWidth: true)
        return row
    }

    // MARK: - GFX-53

    /// System colors, colors that change with the theme, wide color, transparency, and the tint
    /// a view passes down to the views in it.
    static func colors() -> UKElementRow {
        let row = UKElementRow(id: "GFX-53", title: "Colors")
        row.caption("System colors. Each has a light and a dark value")
        let system: [(String, UIColor)] = [
            ("red", .systemRed), ("orange", .systemOrange), ("yellow", .systemYellow), ("green", .systemGreen), ("mint", .systemMint),
            ("teal", .systemTeal), ("cyan", .systemCyan), ("blue", .systemBlue), ("indigo", .systemIndigo), ("purple", .systemPurple),
            ("pink", .systemPink), ("brown", .systemBrown), ("gray", .systemGray),
        ]
        let systemFlow = UKGFXFlow(system.map { dot($0.0, $0.1) }, spacing: 6)
        systemFlow.accessibilityIdentifier = "GFX-53-system"
        row.add(systemFlow, fullWidth: true)

        row.caption("A color from the asset catalog with a dark value of its own, and one made in code with UIColor(dynamicProvider:)")
        let made = UIColor { traits in
            traits.userInterfaceStyle == .dark ? .systemYellow : .systemIndigo
        }
        row.add(UIStackView([dot("CatalogBrand", UIColor(named: "CatalogBrand") ?? .clear), dot("dynamicProvider", made)], axis: .horizontal, spacing: 6))

        row.caption("The same red in sRGB and in Display P3. They differ only on a wide-color screen")
        row.add(UIStackView([
            dot("sRGB", UIColor(red: 1, green: 0, blue: 0, alpha: 1)),
            dot("displayP3", UIColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)),
        ], axis: .horizontal, spacing: 6))

        row.caption("withAlphaComponent: the accent at 1, 0.6, 0.3 and 0.1")
        let alphas = UIStackView([1.0, 0.6, 0.3, 0.1].map { (alpha: CGFloat) -> UIView in
            dot(alpha == 1 ? "1" : "\(alpha)", UKTheme.accent.withAlphaComponent(alpha))
        }, axis: .horizontal, spacing: 6)
        alphas.accessibilityIdentifier = "GFX-53-alpha"
        row.add(alphas)

        row.caption("Label colors: one ink at four strengths, label to quaternaryLabel")
        let levels = UIStackView([
            level("label", .label), level("secondary", .secondaryLabel), level("tertiary", .tertiaryLabel), level("quaternary", .quaternaryLabel),
        ], axis: .horizontal, spacing: 16)
        levels.accessibilityIdentifier = "GFX-53-levels"
        row.add(levels)

        row.caption("tintColor passed down: the box's tint is pink, and the button, the symbol, the slider and the progress bar take it. The last button sets a tint of its own")
        let tinted = ukButton("Tinted", style: .borderedTinted(), action: {})
        let symbol = UIImageView(image: UIImage(systemName: "bag.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24)))
        let slider = UISlider()
        slider.value = 0.6
        let progress = UIProgressView(progressViewStyle: .default)
        progress.progress = 0.4
        let own = ukButton("Its own", style: .borderedTinted(), action: {})
        own.tintColor = .systemTeal
        let controls = UIStackView([tinted, symbol, own], axis: .horizontal, spacing: 16, alignment: .center)
        let box = UIStackView([controls, slider, progress], spacing: 12)
        box.tintColor = .systemPink
        box.isLayoutMarginsRelativeArrangement = true
        box.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
        box.backgroundColor = UKTheme.surfaceContainerLow
        box.layer.cornerRadius = Radius.small
        box.layer.cornerCurve = .continuous
        box.accessibilityIdentifier = "GFX-53-tint"
        row.add(box, fullWidth: true)
        row.add(UKGFXToggle("tintAdjustmentMode dimmed", id: "GFX-53-dimmed") { on in
            box.tintAdjustmentMode = on ? .dimmed : .automatic
        }, fullWidth: true)
        return row
    }

    private static func dot(_ name: String, _ color: UIColor) -> UIView {
        let circle = UIView().gfxSized(32, 32)
        circle.backgroundColor = color
        circle.layer.cornerRadius = 16
        let label = UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)
        let column = UIStackView([circle, label], spacing: 4, alignment: .center)
        column.widthAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        return column
    }

    private static func level(_ name: String, _ color: UIColor) -> UIView {
        let symbol = UIImageView(image: UIImage(systemName: "bag.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24)))
        symbol.tintColor = color
        return UIStackView([symbol, UKLabel(name, style: .labelSmall, color: color, lines: 1)], spacing: 4, alignment: .center)
    }

    // MARK: - GFX-U01

    /// `CAGradientLayer` in its three types, with the points and stops that shape it.
    static func gradientLayers() -> UKElementRow {
        let row = UKElementRow(id: "GFX-U01", title: "Gradient layers", note: "Each tile is one CAGradientLayer. Core Animation draws the colors in between.")
        let tiles = [
            gradient("axial, top to bottom", id: "axial") { layer in
                layer.startPoint = CGPoint(x: 0.5, y: 0)
                layer.endPoint = CGPoint(x: 0.5, y: 1)
            },
            gradient("axial, startPoint and endPoint on a diagonal", id: "diagonal") { layer in
                layer.startPoint = CGPoint(x: 0, y: 0)
                layer.endPoint = CGPoint(x: 1, y: 1)
            },
            gradient("locations 0, 0.45, 0.55 and 1", id: "locations", stops: [0, 0.45, 0.55, 1]) { layer in
                layer.startPoint = CGPoint(x: 0, y: 0.5)
                layer.endPoint = CGPoint(x: 1, y: 0.5)
            },
            gradient("radial", id: "radial") { layer in
                layer.type = .radial
                layer.startPoint = CGPoint(x: 0.5, y: 0.5)
                layer.endPoint = CGPoint(x: 1, y: 1)
            },
            gradient("conic", id: "conic", closed: true) { layer in
                layer.type = .conic
                layer.startPoint = CGPoint(x: 0.5, y: 0.5)
                layer.endPoint = CGPoint(x: 0.5, y: 0)
            },
        ]
        row.add(UKGFXFlow(tiles, spacing: 4), fullWidth: true)
        return row
    }

    private static func gradient(
        _ name: String,
        id: String,
        stops: [NSNumber]? = nil,
        closed: Bool = false,
        configure: @escaping (CAGradientLayer) -> Void
    ) -> UIView {
        let layer = CAGradientLayer()
        let view = UKGFXLayerView { view in
            layer.frame = view.bounds
            var colors = [view.cg(UKTheme.accent), view.cg(.systemPurple), view.cg(.systemBlue)]
            if stops != nil { colors = [colors[0], colors[0], colors[2], colors[1]] }
            if closed { colors.append(colors[0]) }
            layer.colors = colors
            layer.locations = stops
            configure(layer)
        }
        view.layer.addSublayer(layer)
        view.layer.cornerRadius = Radius.small
        view.layer.cornerCurve = .continuous
        view.clipsToBounds = true
        view.accessibilityIdentifier = "GFX-U01-\(id)"
        return UKGFXTile(name, width: 100, fills: true, content: view)
    }

    // MARK: - GFX-U02

    /// Layers that make more of what is in them: copies by a replicator, particles by an emitter.
    /// None of the copies and none of the particles is a layer the app can reach.
    static func replicatorAndEmitter() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-U02",
            title: "Layers that copy and emit",
            note: "A CAReplicatorLayer draws its sublayer many times; a CAEmitterLayer draws particles. Neither the copies nor the particles are layers of the app."
        )
        row.caption("CAReplicatorLayer: a row of 8 copies, each moved 18 points and a little fainter")
        let bar = CALayer()
        let line = CAReplicatorLayer()
        line.addSublayer(bar)
        let lineView = UKGFXLayerView(width: 160, height: 32) { view in
            line.frame = view.bounds
            bar.frame = CGRect(x: 0, y: 2, width: 12, height: 28)
            bar.cornerRadius = 4
            bar.backgroundColor = view.cg(UKTheme.accent)
            line.instanceCount = 8
            line.instanceTransform = CATransform3DMakeTranslation(18, 0, 0)
            line.instanceAlphaOffset = -0.1
        }
        lineView.layer.addSublayer(line)
        lineView.accessibilityIdentifier = "GFX-U02-row"
        row.add(lineView)

        row.caption("A ring of 12 copies, each turned 30 degrees")
        let spoke = CALayer()
        let ring = CAReplicatorLayer()
        ring.addSublayer(spoke)
        let ringView = UKGFXLayerView(width: 72, height: 72) { view in
            ring.frame = view.bounds
            spoke.frame = CGRect(x: view.bounds.midX - 3, y: 2, width: 6, height: 18)
            spoke.cornerRadius = 3
            spoke.backgroundColor = view.cg(UKTheme.onSurface)
            ring.instanceCount = 12
            ring.instanceTransform = CATransform3DMakeRotation(.pi / 6, 0, 0, 1)
            ring.instanceAlphaOffset = -1 / 12
        }
        ringView.layer.addSublayer(ring)
        ringView.accessibilityIdentifier = "GFX-U02-ring"
        row.add(ringView)

        row.caption("CAEmitterLayer: particles that rise from the bottom edge, off at launch")
        let emitter = CAEmitterLayer()
        let cell = CAEmitterCell()
        cell.contents = UKGFXPictures.dot(side: 10).cgImage
        cell.birthRate = 14
        cell.lifetime = 2.4
        cell.velocity = 60
        cell.velocityRange = 30
        cell.emissionLongitude = -.pi / 2
        cell.emissionRange = .pi / 6
        cell.scale = 0.8
        cell.scaleRange = 0.4
        cell.alphaSpeed = -0.4
        emitter.emitterCells = [cell]
        emitter.emitterShape = .line
        emitter.birthRate = 0
        let emitterView = UKGFXLayerView(height: 120) { view in
            emitter.frame = view.bounds
            emitter.emitterPosition = CGPoint(x: view.bounds.midX, y: view.bounds.maxY)
            emitter.emitterSize = CGSize(width: view.bounds.width * 0.8, height: 1)
            cell.color = view.cg(UKTheme.accent)
            emitter.emitterCells = [cell]
        }
        emitterView.backgroundColor = UKTheme.surfaceContainerLow
        emitterView.layer.cornerRadius = Radius.small
        emitterView.layer.cornerCurve = .continuous
        emitterView.clipsToBounds = true
        emitterView.layer.addSublayer(emitter)
        emitterView.accessibilityIdentifier = "GFX-U02-emitter"
        row.add(emitterView, fullWidth: true)
        row.add(UKGFXToggle("Emitting", id: "GFX-U02-emitting") { on in
            emitter.birthRate = on ? 1 : 0
        }, fullWidth: true)
        return row
    }

    // MARK: - GFX-U03

    /// A picture set straight on a plain layer, with no image view: how the layer fits it in its
    /// bounds, and which part of it the layer shows.
    static func layerContents() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-U03",
            title: "A picture in a layer",
            note: "Each tile is a CALayer whose contents is a CGImage of 56 by 56 points. The dashed line is the layer's frame."
        )
        let gravities: [(String, CALayerContentsGravity, CGRect)] = [
            ("contentsGravity resize", .resize, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("resizeAspect", .resizeAspect, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("resizeAspectFill, masksToBounds", .resizeAspectFill, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("center", .center, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("top", .top, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("bottomLeft", .bottomLeft, CGRect(x: 0, y: 0, width: 1, height: 1)),
            ("contentsRect, the top left quarter", .resize, CGRect(x: 0, y: 0, width: 0.5, height: 0.5)),
        ]
        let tiles = gravities.map { name, gravity, part -> UIView in
            let picture = CALayer()
            let view = UKGFXLayerView(width: 104, height: 72) { view in
                picture.frame = view.bounds
                let image = UKGFXPictures.swatch(side: 56, traits: view.traitCollection)
                picture.contents = image.cgImage
                picture.contentsScale = image.scale
                picture.contentsGravity = gravity
                picture.contentsRect = part
                picture.masksToBounds = gravity == .resizeAspectFill
            }
            view.layer.addSublayer(picture)
            UKGFXDashedOutline.over(view)
            return UKGFXTile(name, width: 104, height: 72, content: view)
        }
        let flow = UKGFXFlow(tiles, spacing: 8)
        flow.accessibilityIdentifier = "GFX-U03-layers"
        row.add(flow, fullWidth: true)
        return row
    }

    // MARK: - GFX-U04

    /// A small picture with cap insets: its corners stay as they are, and its middle is stretched
    /// or tiled to fill a larger view.
    static func stretchableImages() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-U04",
            title: "Images that stretch",
            note: "One picture of 48 by 40 points, with cap insets of 12, 16, 20 and 16 points. The hole in its middle shows what is stretched."
        )
        let bubble = UKGFXPictures.bubble()
        let insets = UIEdgeInsets(top: 12, left: 16, bottom: 20, right: 16)

        row.caption("The picture at its own size")
        let original = UIImageView(image: bubble)
        original.tintColor = UKTheme.accent
        row.add(original)

        row.caption("resizableImage(withCapInsets:resizingMode: .stretch), 240 by 64")
        let stretched = UIImageView(image: bubble.resizableImage(withCapInsets: insets, resizingMode: .stretch)).gfxSized(240, 64)
        stretched.tintColor = UKTheme.accent
        stretched.accessibilityIdentifier = "GFX-U04-stretch"
        row.add(stretched)

        row.caption("resizingMode .tile, 240 by 64")
        let tiled = UIImageView(image: bubble.resizableImage(withCapInsets: insets, resizingMode: .tile)).gfxSized(240, 64)
        tiled.tintColor = UKTheme.accent
        tiled.accessibilityIdentifier = "GFX-U04-tile"
        row.add(tiled)

        row.caption("What it is for: a message bubble that grows with its text")
        let message = UIImageView(image: UKGFXPictures.bubble(withHole: false).resizableImage(withCapInsets: insets, resizingMode: .stretch))
        message.tintColor = UKTheme.accentContainer
        let text = UKLabel("See you at the Mill Lane store at five. I'll bring the shirt back.", style: .bodyMedium, color: UKTheme.onAccentContainer)
        message.addSubview(text)
        text.pin(to: message, insets: NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 18, trailing: 14))
        message.widthAnchor.constraint(lessThanOrEqualToConstant: 260).isActive = true
        message.accessibilityIdentifier = "GFX-U04-message"
        row.add(message)
        return row
    }

    // MARK: - GFX-U05

    /// Pictures made of frames that an image view plays: an animated `UIImage`, and an image
    /// view's `animationImages`. Both are still until the switch is on.
    static func animatedImages() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-U05",
            title: "Pictures that play",
            note: "Eight frames, each a picture the app draws. The image view shows them one after another, a full turn every 0.8 seconds."
        )
        let frames = (0..<8).map { UKGFXPictures.spinnerFrame($0, of: 8) }
        let animated = UIImage.animatedImage(with: frames, duration: 0.8)?.withRenderingMode(.alwaysTemplate)
        let first = UIImageView(image: frames[0])
        first.tintColor = UKTheme.accent
        first.accessibilityIdentifier = "GFX-U05-animated-image"
        let second = UIImageView(image: frames[0])
        second.tintColor = UKTheme.onSurface
        second.animationImages = frames
        second.animationDuration = 0.8
        second.accessibilityIdentifier = "GFX-U05-animation-images"
        row.add(UIStackView([
            UKGFXTile("UIImage.animatedImage", width: 150, content: first),
            UKGFXTile("animationImages", width: 150, content: second),
        ], axis: .horizontal, spacing: 16))
        row.add(UKGFXToggle("Playing", id: "GFX-U05-playing") { on in
            first.image = on ? animated : frames[0]
            if on {
                second.startAnimating()
            } else {
                second.stopAnimating()
            }
        }, fullWidth: true)
        return row
    }
}

/// Stands in for a Metal sample on a device that has no Metal.
final class UKGFXNoMetal: UIView {
    init() {
        super.init(frame: .zero)
        let label = UKLabel("This device has no Metal.", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        addSubview(label)
        label.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// An MTKView that Metal clears to a color. Paused, it draws once and stays still; running, it
/// draws 30 times a second, a little further round the color wheel each time.
final class UKGFXMetalView: MTKView, MTKViewDelegate {
    private let queue: MTLCommandQueue
    private var hue: CGFloat = 0.02

    var running = false {
        didSet {
            isPaused = !running
            enableSetNeedsDisplay = !running
            if !running { setNeedsDisplay() }
        }
    }

    /// Nil on a device that has no Metal.
    static func make() -> UKGFXMetalView? {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        return UKGFXMetalView(device: device, queue: queue)
    }

    private init(device: MTLDevice, queue: MTLCommandQueue) {
        self.queue = queue
        super.init(frame: .zero, device: device)
        colorPixelFormat = .bgra8Unorm
        preferredFramesPerSecond = 30
        isPaused = true
        enableSetNeedsDisplay = true
        delegate = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        if running {
            hue = (hue + 0.004).truncatingRemainder(dividingBy: 1)
        }
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        UIColor(hue: hue, saturation: 0.7, brightness: 0.85, alpha: 1).getRed(&red, green: &green, blue: &blue, alpha: nil)
        clearColor = MTLClearColor(red: Double(red), green: Double(green), blue: Double(blue), alpha: 1)
        guard let pass = currentRenderPassDescriptor,
              let drawable = currentDrawable,
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }
        // Nothing is drawn: the pass clears the picture to the color, and that is all.
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}

/// A sine wave and a dot riding it, drawn for the time of each frame. A display link asks for a
/// new drawing on every frame while the view runs; the clock beside it changes with the second.
final class UKGFXWaveView: UIView {
    private let clock: UILabel
    private var link: CADisplayLink?
    private var time = Date.timeIntervalSinceReferenceDate
    private var shownSecond = -1

    var running = false {
        didSet { updateLink() }
    }

    init(clock: UILabel) {
        self.clock = clock
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        contentMode = .redraw
        showTime()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGFXWaveView, _: UITraitCollection) in
            view.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateLink()
    }

    /// Runs the display link only while the switch is on and the view is on the screen.
    private func updateLink() {
        if running, window != nil {
            guard link == nil else { return }
            let link = CADisplayLink(target: UKGFXFrameTarget(self), selector: #selector(UKGFXFrameTarget.step(_:)))
            link.add(to: .main, forMode: .common)
            self.link = link
        } else {
            link?.invalidate()
            link = nil
        }
    }

    fileprivate func step(_ link: CADisplayLink) {
        time = link.targetTimestamp
        setNeedsDisplay()
        showTime()
    }

    private func showTime() {
        let now = Date()
        let second = Int(now.timeIntervalSinceReferenceDate)
        guard second != shownSecond else { return }
        shownSecond = second
        clock.text = now.formatted(.dateTime.hour().minute().second())
    }

    override func draw(_ rect: CGRect) {
        let wave = UIBezierPath()
        var x: CGFloat = 0
        wave.move(to: CGPoint(x: 0, y: height(at: 0)))
        while x <= bounds.width {
            wave.addLine(to: CGPoint(x: x, y: height(at: x)))
            x += 2
        }
        wave.lineWidth = 3
        UKTheme.accent.setStroke()
        wave.stroke()
        let middle = bounds.width / 2
        UKTheme.onSurface.setFill()
        UIBezierPath(ovalIn: CGRect(x: middle - 7, y: height(at: middle) - 7, width: 14, height: 14)).fill()
    }

    private func height(at x: CGFloat) -> CGFloat {
        let swing = bounds.height / 2 - 12
        let phase = Double(x) / 28 + time * 2
        return bounds.height / 2 + CGFloat(sin(phase)) * swing
    }
}

/// The display link's target. A display link keeps its target, so the view is held weakly here.
private final class UKGFXFrameTarget: NSObject {
    private weak var view: UKGFXWaveView?

    init(_ view: UKGFXWaveView) {
        self.view = view
    }

    @objc func step(_ link: CADisplayLink) {
        view?.step(link)
    }
}

/// The pictures the layer rows draw while the app runs.
enum UKGFXPictures {
    /// A white dot, for the emitter's particles; the cell's color tints it.
    static func dot(side: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
            UIColor.white.setFill()
            UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: side, height: side)).fill()
        }
    }

    /// The swatch of these sections as a picture: a gradient square with the shirt symbol.
    static func swatch(side: CGFloat, traits: UITraitCollection) -> UIImage {
        let format = UIGraphicsImageRendererFormat(for: traits)
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            let bounds = CGRect(x: 0, y: 0, width: side, height: side)
            UIBezierPath(roundedRect: bounds, cornerRadius: Radius.small).addClip()
            let colors = [UKTheme.accent.resolvedColor(with: traits).cgColor, UIColor.systemBlue.resolvedColor(with: traits).cgColor]
            if let gradient = CGGradient(colorsSpace: nil, colors: colors as CFArray, locations: nil) {
                context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: side, y: side), options: [])
            }
            if let symbol = UIImage(systemName: "tshirt.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: side * 0.45))?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                symbol.draw(at: CGPoint(x: (side - symbol.size.width) / 2, y: (side - symbol.size.height) / 2))
            }
        }
    }

    /// A speech bubble of 48 by 40 points with its tail at the bottom left, as a template, so the
    /// image view's tint fills it. The hole in the middle shows how the middle is stretched or tiled.
    static func bubble(withHole: Bool = true) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 48, height: 40)).image { context in
            let body = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 48, height: 32), cornerRadius: 12)
            body.move(to: CGPoint(x: 10, y: 31))
            body.addLine(to: CGPoint(x: 20, y: 31))
            body.addLine(to: CGPoint(x: 6, y: 40))
            body.close()
            UIColor.black.setFill()
            body.fill()
            if withHole {
                context.cgContext.setBlendMode(.clear)
                UIBezierPath(ovalIn: CGRect(x: 21, y: 13, width: 6, height: 6)).fill()
            }
        }.withRenderingMode(.alwaysTemplate)
    }

    /// One frame of a spinner: a faint ring and a dot on it, turned to frame `index`.
    static func spinnerFrame(_ index: Int, of count: Int) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 48, height: 48)).image { _ in
            let ring = UIBezierPath(ovalIn: CGRect(x: 8, y: 8, width: 32, height: 32))
            ring.lineWidth = 4
            UIColor.black.withAlphaComponent(0.25).setStroke()
            ring.stroke()
            let angle = CGFloat(index) / CGFloat(count) * 2 * .pi - .pi / 2
            let center = CGPoint(x: 24 + cos(angle) * 16, y: 24 + sin(angle) * 16)
            UIColor.black.setFill()
            UIBezierPath(ovalIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)).fill()
        }.withRenderingMode(.alwaysTemplate)
    }
}
