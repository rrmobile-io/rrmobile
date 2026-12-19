import Kingfisher
import UIKit

/// Rows ANI-06 to ANI-10, ANI-51, ANI-U01 and ANI-U02 of the animation section.
enum UKANIRows {
    // MARK: - ANI-06

    /// Layer animations that repeat without end. Core Animation runs them by itself: no state of
    /// the app changes. They are still until the switch is on.
    static func selfRunning() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-06",
            title: "Animations that run by themselves",
            note: "Nobody taps anything, and no state of the app changes while these run: Core Animation repeats them by itself. They are still until the switch is on."
        )
        let gear = symbol("gearshape.fill")
        let ballBox = UIView().gfxSized(100, 64)
        let ball = UIView()
        ball.backgroundColor = UKTheme.accent
        ball.layer.cornerRadius = 11
        ball.translatesAutoresizingMaskIntoConstraints = false
        ballBox.addSubview(ball)
        NSLayoutConstraint.activate([
            ball.widthAnchor.constraint(equalToConstant: 22),
            ball.heightAnchor.constraint(equalToConstant: 22),
            ball.centerXAnchor.constraint(equalTo: ballBox.centerXAnchor),
            ball.bottomAnchor.constraint(equalTo: ballBox.bottomAnchor),
        ])
        let bell = symbol("bell.fill")
        let dot = UIView().gfxSized(22, 22)
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 11

        let samples = UKGFXFlow([
            UKGFXTile("CABasicAnimation, a turn", width: 150, content: gear),
            UKGFXTile("CAKeyframeAnimation, a bounce", width: 150, content: ballBox),
            UKGFXTile("animateKeyframes, repeating", width: 150, content: bell),
            UKGFXTile("autoreverses, a pulse", width: 150, content: dot),
        ], spacing: 4)
        samples.accessibilityIdentifier = "ANI-06-samples"

        row.add(UKGFXToggle("Running", id: "ANI-06-running") { on in
            guard on else {
                [gear, ball, bell, dot].forEach { $0.layer.removeAllAnimations() }
                UIView.performWithoutAnimation { bell.transform = .identity }
                return
            }
            let turn = CABasicAnimation(keyPath: "transform.rotation.z")
            turn.fromValue = 0
            turn.toValue = 2 * CGFloat.pi
            turn.duration = 2
            turn.repeatCount = .infinity
            turn.isRemovedOnCompletion = false
            gear.layer.add(turn, forKey: "turn")

            let lift = CAKeyframeAnimation(keyPath: "transform.translation.y")
            lift.values = [0, -40, 0, 0]
            lift.keyTimes = [0, 0.35, 0.7, 1]
            lift.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .easeIn), CAMediaTimingFunction(name: .linear)]
            let squash = CAKeyframeAnimation(keyPath: "transform.scale.y")
            squash.values = [1, 1, 0.6, 1]
            squash.keyTimes = [0, 0.7, 0.8, 1]
            let bounce = CAAnimationGroup()
            bounce.animations = [lift, squash]
            bounce.duration = 1
            bounce.repeatCount = .infinity
            bounce.isRemovedOnCompletion = false
            ball.layer.add(bounce, forKey: "bounce")

            UIView.animateKeyframes(withDuration: 1.5, delay: 0, options: [.repeat, .calculationModeCubic]) {
                UIView.addKeyframe(withRelativeStartTime: 0, relativeDuration: 1 / 3) {
                    bell.transform = CGAffineTransform(rotationAngle: -.pi / 9).scaledBy(x: 1.25, y: 1.25)
                }
                UIView.addKeyframe(withRelativeStartTime: 1 / 3, relativeDuration: 1 / 3) {
                    bell.transform = CGAffineTransform(rotationAngle: .pi / 9).scaledBy(x: 1.25, y: 1.25)
                }
                UIView.addKeyframe(withRelativeStartTime: 2 / 3, relativeDuration: 1 / 3) {
                    bell.transform = .identity
                }
            }

            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.8
            grow.toValue = 1.6
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0.35
            let pulse = CAAnimationGroup()
            pulse.animations = [grow, fade]
            pulse.duration = 0.9
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            pulse.isRemovedOnCompletion = false
            dot.layer.add(pulse, forKey: "pulse")
        }, fullWidth: true)
        row.add(samples, fullWidth: true)
        return row
    }

    private static func symbol(_ name: String) -> UIImageView {
        let view = UIImageView(image: UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 30)))
        view.tintColor = UKTheme.onSurface
        return view
    }

    // MARK: - ANI-07

    /// A picture that moves from a row of small ones into a large one. The moving picture is a
    /// snapshot of the small one: a view that shows what another view looked like.
    static func matchedGeometry() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-07",
            title: "matchedGeometryEffect",
            note: "Tap a picture. The small one and the large one are two views; a snapshot of the small one, made with snapshotView(afterScreenUpdates:), flies from one place to the other."
        )
        let numbers = [3, 7, 12, 18]
        // The stage is as high as the large picture and its name, at every text size.
        let stage = UIView()
        let thumbs = numbers.map { number -> UKPressableControl in
            let thumb = UKPressableControl()
            let picture = UKGFXNetworkImage(url: DemoImages.product(number), padding: 6)
            picture.isUserInteractionEnabled = false
            thumb.addSubview(picture)
            picture.pin(to: thumb)
            thumb.gfxSized(64, 64)
            thumb.layer.cornerRadius = Radius.small
            thumb.layer.cornerCurve = .continuous
            thumb.clipsToBounds = true
            thumb.accessibilityIdentifier = "ANI-07-item-\(number)"
            thumb.isAccessibilityElement = true
            thumb.accessibilityLabel = ShopData.products[number - 1].name
            thumb.accessibilityTraits = .button
            return thumb
        }
        let strip = UIStackView(thumbs, axis: .horizontal, spacing: 8)
        stage.addSubview(strip)
        strip.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([strip.topAnchor.constraint(equalTo: stage.topAnchor), strip.leadingAnchor.constraint(equalTo: stage.leadingAnchor)])

        let detail = UKPressableControl()
        detail.accessibilityIdentifier = "ANI-07-detail"
        let large = UKGFXNetworkImage(url: DemoImages.product(numbers[0])).gfxSized(nil, 150)
        large.layer.cornerRadius = Radius.medium
        large.layer.cornerCurve = .continuous
        let name = UKLabel(nil, style: .titleSmall, lines: 1)
        let column = UIStackView([large, name], spacing: 8)
        column.isUserInteractionEnabled = false
        detail.addSubview(column)
        column.pin(to: detail)
        stage.addSubview(detail)
        detail.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            detail.topAnchor.constraint(equalTo: stage.topAnchor),
            detail.leadingAnchor.constraint(equalTo: stage.leadingAnchor),
            detail.trailingAnchor.constraint(equalTo: stage.trailingAnchor),
            detail.bottomAnchor.constraint(equalTo: stage.bottomAnchor),
        ])
        detail.isHidden = true
        row.add(stage, fullWidth: true)

        var selected: Int?
        var flying: UIView?
        for (index, thumb) in thumbs.enumerated() {
            thumb.addAction(UIAction { [weak stage, weak thumb] _ in
                guard let stage, let thumb, selected == nil, let snapshot = thumb.snapshotView(afterScreenUpdates: false) else { return }
                let number = numbers[index]
                large.imageView.kf.setImage(with: DemoImages.product(number))
                large.imageView.recordingImageURL(DemoImages.product(number))
                name.text = ShopData.products[number - 1].name
                detail.isHidden = false
                large.alpha = 0
                name.alpha = 0
                stage.layoutIfNeeded()
                snapshot.frame = thumb.convert(thumb.bounds, to: stage)
                stage.addSubview(snapshot)
                let target = large.convert(large.bounds, to: stage)
                let scale = target.height / thumb.bounds.height
                selected = index
                flying = snapshot
                UIView.animate(springDuration: 0.5, bounce: 0.2) {
                    snapshot.center = CGPoint(x: target.midX, y: target.midY)
                    snapshot.transform = CGAffineTransform(scaleX: scale, y: scale)
                    strip.alpha = 0
                    name.alpha = 1
                } completion: { _ in
                    large.alpha = 1
                    snapshot.alpha = 0
                }
            }, for: .primaryActionTriggered)
        }
        detail.addAction(UIAction { [weak stage] _ in
            guard let stage, let index = selected, let snapshot = flying else { return }
            selected = nil
            flying = nil
            snapshot.alpha = 1
            large.alpha = 0
            let source = thumbs[index].convert(thumbs[index].bounds, to: stage)
            UIView.animate(springDuration: 0.5, bounce: 0.2) {
                snapshot.center = CGPoint(x: source.midX, y: source.midY)
                snapshot.transform = .identity
                strip.alpha = 1
                name.alpha = 0
            } completion: { _ in
                snapshot.removeFromSuperview()
                detail.isHidden = true
            }
        }, for: .primaryActionTriggered)

        row.caption("preferredTransition .zoom: a screen that zooms out of the picture and back into it")
        if #available(iOS 18, *) {
            let source = UKPressableControl()
            let picture = UKGFXNetworkImage(url: DemoImages.product(21), padding: 6)
            picture.isUserInteractionEnabled = false
            source.addSubview(picture)
            picture.pin(to: source)
            source.gfxSized(64, 64)
            source.layer.cornerRadius = Radius.small
            source.layer.cornerCurve = .continuous
            source.clipsToBounds = true
            source.accessibilityIdentifier = "ANI-07-zoom"
            source.isAccessibilityElement = true
            source.accessibilityLabel = ShopData.products[20].name
            source.accessibilityTraits = .button
            source.addAction(UIAction { [weak source] _ in
                guard let source, let presenter = source.aniPresenter else { return }
                let screen = UKANIZoomController()
                screen.modalPresentationStyle = .fullScreen
                screen.preferredTransition = .zoom { [weak source] _ in source }
                presenter.present(screen, animated: true)
            }, for: .primaryActionTriggered)
            row.add(source)
        } else {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }
        return row
    }

    // MARK: - ANI-09

    /// An animation the finger scrubs: the pan sets how far a paused property animator is, and
    /// the release lets it finish or go back.
    static func gestureDriven() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-09",
            title: "Gesture-driven animation",
            note: "Drag the card sideways. The drag sets how far a paused UIViewPropertyAnimator is (fractionComplete). "
                + "Let go past the middle, or with a flick, and it finishes; otherwise it goes back."
        )
        let pad = UKGESPad(height: 110, takesDrags: true)
        pad.accessibilityIdentifier = "ANI-09-pad"
        let card = UIView()
        card.backgroundColor = UKTheme.accentContainer
        card.layer.cornerRadius = Radius.medium
        card.layer.cornerCurve = .continuous
        card.isUserInteractionEnabled = false
        card.accessibilityIdentifier = "ANI-09-card"
        let hand = UIImageView(image: UIImage(systemName: "hand.draw", withConfiguration: UIImage.SymbolConfiguration(pointSize: 22)))
        hand.tintColor = UKTheme.onAccentContainer
        let words = UIStackView([
            UKLabel("Drag me", style: .titleSmall, color: UKTheme.onAccentContainer, lines: 1),
            UKLabel("Linen shirt, size M", style: .bodySmall, color: UKTheme.onAccentContainer, lines: 1),
        ], spacing: 2)
        let content = UIStackView([hand, words], axis: .horizontal, spacing: 12, alignment: .center)
        card.addSubview(content)
        content.pin(to: card, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        pad.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: pad.leadingAnchor, constant: 12),
            card.centerYAnchor.constraint(equalTo: pad.centerYAnchor),
            card.topAnchor.constraint(greaterThanOrEqualTo: pad.topAnchor, constant: 12),
            card.trailingAnchor.constraint(lessThanOrEqualTo: pad.trailingAnchor, constant: -12),
        ])
        row.add(pad, fullWidth: true)
        let readout = UKReadout()
        row.add(readout, fullWidth: true)

        var animator: UIViewPropertyAnimator?
        var atEnd = false
        var releases = 0
        var startFraction: CGFloat = 0
        var distance: CGFloat = 1
        var sign: CGFloat = 1
        func show() {
            let fraction = animator?.fractionComplete ?? 0
            readout.text = "fraction: \(String(format: "%.2f", fraction)) · let go: \(releases) · rests at: \(atEnd ? "end" : "start")"
        }
        show()

        let delegate = UKGESDelegate()
        delegate.shouldBegin = { recognizer in
            guard let view = recognizer.view else { return false }
            return card.frame.insetBy(dx: -8, dy: -8).contains(recognizer.location(in: view))
        }
        let pan = UKGESHandler.on(UIPanGestureRecognizer()) { pan in
            guard let pad = pan.view else { return }
            switch pan.state {
            case .began:
                if let running = animator {
                    running.pauseAnimation()
                    running.isReversed = false
                } else {
                    sign = pad.effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1
                    distance = max(1, pad.bounds.width - card.bounds.width - 24)
                    let target = atEnd ? CGAffineTransform.identity : CGAffineTransform(translationX: sign * distance, y: 0).rotated(by: sign * 0.08)
                    let made = UIViewPropertyAnimator(duration: 0.6, dampingRatio: 0.75) {
                        card.transform = target
                    }
                    made.addCompletion { position in
                        if position == .end { atEnd.toggle() }
                        animator = nil
                        show()
                    }
                    made.pauseAnimation()
                    animator = made
                }
                startFraction = animator?.fractionComplete ?? 0
            case .changed:
                let direction = (atEnd ? -1 : 1) * sign
                let fraction = startFraction + pan.translation(in: pad).x * direction / distance
                animator?.fractionComplete = min(max(fraction, 0), 1)
                show()
            case .ended, .cancelled:
                guard let animator else { return }
                releases += 1
                let direction = (atEnd ? -1 : 1) * sign
                let velocity = pan.velocity(in: pad).x * direction
                let finish = animator.fractionComplete > 0.5 ? velocity > -300 : velocity > 300
                animator.isReversed = !finish
                animator.continueAnimation(withTimingParameters: nil, durationFactor: 0)
                show()
            default:
                break
            }
        }
        pan.gesHold(delegate)
        pad.addGestureRecognizer(pan)
        return row
    }

    // MARK: - ANI-10

    /// Changes that land at once: when the user asks for less motion, inside
    /// `performWithoutAnimation`, and on a layer whose implicit animations are turned off.
    static func animationsOff() -> UKElementRow {
        let row = UKElementRow(id: "ANI-10", title: "Animations turned off")
        row.caption("Reduce Motion, read from UIAccessibility. When it is on, the app moves this dot with no animation")
        let motion = UKANIReduceMotionLine()
        row.add(motion, fullWidth: true)
        let first = UKANILane(height: 30, dotSize: 22, filledTrack: true)
        first.inset = 4
        row.add(first, fullWidth: true)
        row.add(ukButton("Move", id: "ANI-10-move") {
            first.moved.toggle()
            if UIAccessibility.isReduceMotionEnabled {
                first.layoutIfNeeded()
            } else {
                UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseInOut) { first.layoutIfNeeded() }
            }
        })

        row.caption("Two dots moved in one spring animation. The second is moved inside UIView.performWithoutAnimation, so it always jumps")
        let animated = UKANILane(height: 30, dotSize: 22, filledTrack: true)
        animated.inset = 4
        let jumping = UKANILane(height: 30, dotSize: 22, filledTrack: true)
        jumping.inset = 4
        row.add(animated, fullWidth: true)
        row.add(jumping, fullWidth: true)

        row.caption("A CALayer that is no view's own animates every change by itself, in a quarter of a second. CATransaction.setDisableActions(true) makes it jump")
        let layerLane = UKANILayerLane()
        row.add(layerLane, fullWidth: true)

        let buttons = UKGFXFlow([
            ukButton("Move, animated", id: "ANI-10-animated") {
                animated.moved.toggle()
                jumping.moved.toggle()
                UIView.animate(springDuration: 0.7, bounce: 0.4) {
                    animated.layoutIfNeeded()
                    UIView.performWithoutAnimation { jumping.layoutIfNeeded() }
                }
            },
            ukButton("Move, animations disabled", id: "ANI-10-disabled") {
                animated.moved.toggle()
                jumping.moved.toggle()
                UIView.performWithoutAnimation {
                    animated.layoutIfNeeded()
                    jumping.layoutIfNeeded()
                }
            },
            ukButton("Move the layer", id: "ANI-10-layer") {
                layerLane.move(disablingActions: false)
            },
            ukButton("Move the layer, actions disabled", id: "ANI-10-layer-disabled") {
                layerLane.move(disablingActions: true)
            },
        ], spacing: 8)
        row.add(buttons, fullWidth: true)
        return row
    }

    // MARK: - ANI-51

    /// Animations the app builds from Core Animation's parts. While each runs, the layer's model
    /// value is already the new one; only its presentation layer moves.
    static func appMadeAnimations() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-51",
            title: "Animations the app makes",
            note: "Each animation is added to a layer whose model value is already the new one. While it runs, the presentation layer, what is drawn, differs from the model."
        )
        row.caption("CABasicAnimation of a shape layer's strokeEnd: a wedge from 20 to 85 percent. A display link counts the price through every value in between")
        let wedge = CAShapeLayer()
        wedge.strokeEnd = 0.2
        let pie = UKGFXLayerView(width: 64, height: 64) { view in
            wedge.frame = view.bounds
            let middle = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            wedge.path = UIBezierPath(arcCenter: middle, radius: 16, startAngle: -.pi / 2, endAngle: .pi * 1.5, clockwise: true).cgPath
            wedge.fillColor = nil
            wedge.lineWidth = 32
            wedge.strokeColor = view.cg(UKTheme.accent)
        }
        pie.backgroundColor = UKTheme.surfaceContainerHighest
        pie.layer.cornerRadius = 32
        pie.layer.addSublayer(wedge)
        let price = UILabel()
        price.font = UKANIFonts.rounded(size: 22, weight: .semibold, style: .title2)
        price.adjustsFontForContentSizeCategory = true
        price.textColor = UKTheme.onSurface
        price.text = UKANIRows.dollars(1999)
        let values = UIStackView([pie, price], axis: .horizontal, spacing: 20, alignment: .center)
        values.accessibilityIdentifier = "ANI-51-animatable"
        row.add(values)
        let modelLine = UKReadout("strokeEnd, model: 0.20, presentation: 0.20")
        row.add(modelLine, fullWidth: true)
        var full = false
        var counter: UKANICounter?
        row.add(ukButton("Animate the values", id: "ANI-51-values") {
            full.toggle()
            let target: CGFloat = full ? 0.85 : 0.2
            let start = wedge.presentation()?.strokeEnd ?? wedge.strokeEnd
            let fill = CABasicAnimation(keyPath: "strokeEnd")
            fill.fromValue = start
            fill.toValue = target
            fill.duration = 1.2
            fill.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            wedge.strokeEnd = target
            CATransaction.commit()
            wedge.add(fill, forKey: "fill")
            let from = Double(start - 0.2) / 0.65 * (12950 - 1999) + 1999
            let to: Double = full ? 12950 : 1999
            counter?.stop()
            counter = UKANICounter(duration: 1.2) { progress in
                let eased = progress < 0.5 ? 2 * progress * progress : 1 - pow(-2 * progress + 2, 2) / 2
                price.text = UKANIRows.dollars(Int((from + (to - from) * eased).rounded()))
                let shown = wedge.presentation()?.strokeEnd ?? wedge.strokeEnd
                modelLine.text = "strokeEnd, model: \(String(format: "%.2f", wedge.strokeEnd)), presentation: \(String(format: "%.2f", shown))"
            }
        })

        row.caption("CAAnimationGroup: the box turns, shrinks and fades as it goes, all in one animation")
        let box = UKGFXSwatch(side: 52)
        let boxHolder = UIView().gfxSized(64, 64)
        boxHolder.addSubview(box)
        NSLayoutConstraint.activate([box.centerXAnchor.constraint(equalTo: boxHolder.centerXAnchor), box.centerYAnchor.constraint(equalTo: boxHolder.centerYAnchor)])
        var shown = true
        let twirl = UIButton(configuration: .bordered())
        twirl.configuration?.title = "Hide"
        twirl.accessibilityIdentifier = "ANI-51-transition"
        twirl.addAction(UIAction { [weak twirl] _ in
            shown.toggle()
            twirl?.configuration?.title = shown ? "Hide" : "Show"
            let turn = CABasicAnimation(keyPath: "transform.rotation.z")
            turn.fromValue = shown ? -CGFloat.pi : 0
            turn.toValue = shown ? 0 : CGFloat.pi
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = shown ? 0.2 : 1
            scale.toValue = shown ? 1 : 0.2
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = shown ? 0 : 1
            fade.toValue = shown ? 1 : 0
            let group = CAAnimationGroup()
            group.animations = [turn, scale, fade]
            group.duration = 0.7
            group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            box.layer.opacity = shown ? 1 : 0
            CATransaction.commit()
            box.layer.add(group, forKey: "twirl")
        }, for: .primaryActionTriggered)
        row.add(UIStackView([boxHolder, twirl], axis: .horizontal, spacing: 16, alignment: .center))

        row.caption("A custom curve: a UIViewPropertyAnimator whose cubic curve goes past its end and comes back")
        let overshoot = UKANILane(height: 30, dotSize: 22, filledTrack: true)
        overshoot.inset = 40
        row.add(overshoot, fullWidth: true)
        row.add(ukButton("Move with the curve", id: "ANI-51-curve") {
            overshoot.moved.toggle()
            UIViewPropertyAnimator(duration: 0.9, controlPoint1: CGPoint(x: 0.3, y: -0.3), controlPoint2: CGPoint(x: 0.5, y: 1.6)) {
                overshoot.layoutIfNeeded()
            }.startAnimation()
        })

        row.caption("CAKeyframeAnimation with calculationMode discrete: the dot gets there in five jumps")
        let stepped = UKANILane(height: 30, dotSize: 22, filledTrack: true)
        stepped.inset = 40
        row.add(stepped, fullWidth: true)
        row.add(ukButton("Move in steps", id: "ANI-51-steps") {
            let from = stepped.dot.center.x
            stepped.moved.toggle()
            UIView.performWithoutAnimation { stepped.layoutIfNeeded() }
            let to = stepped.dot.center.x
            let jumps = CAKeyframeAnimation(keyPath: "position.x")
            jumps.values = (0..<5).map { from + (to - from) * CGFloat($0) / 5 }
            jumps.keyTimes = (0...5).map { NSNumber(value: Double($0) / 5) }
            jumps.calculationMode = .discrete
            jumps.duration = 1.5
            stepped.dot.layer.add(jumps, forKey: "steps")
        })

        row.caption("CASpringAnimation: a spring of mass 1, stiffness 180 and damping 8 scales the box")
        let springBox = UKGFXSwatch(side: 44)
        let springHolder = UIView().gfxSized(72, 72)
        springHolder.addSubview(springBox)
        NSLayoutConstraint.activate([springBox.centerXAnchor.constraint(equalTo: springHolder.centerXAnchor), springBox.centerYAnchor.constraint(equalTo: springHolder.centerYAnchor)])
        let springLine = UKReadout("model scale: 1.0")
        var large = false
        let spring = ukButton("Spring", id: "ANI-51-spring") {
            large.toggle()
            let target: CGFloat = large ? 1.4 : 1
            let start = (springBox.layer.presentation()?.value(forKeyPath: "transform.scale") as? CGFloat) ?? (large ? 1 : 1.4)
            let animation = CASpringAnimation(keyPath: "transform.scale")
            animation.mass = 1
            animation.stiffness = 180
            animation.damping = 8
            animation.fromValue = start
            animation.toValue = target
            animation.duration = animation.settlingDuration
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            springBox.layer.setValue(target, forKeyPath: "transform.scale")
            CATransaction.commit()
            springBox.layer.add(animation, forKey: "spring")
            springLine.text = "model scale: \(String(format: "%.1f", target)), settles in \(String(format: "%.1f", animation.settlingDuration)) s"
        }
        row.add(UIStackView([springHolder, spring], axis: .horizontal, spacing: 16, alignment: .center))
        row.add(springLine, fullWidth: true)
        return row
    }

    /// A price as the shop writes it.
    fileprivate static func dollars(_ cents: Int) -> String {
        formatPrice(cents)
    }

    // MARK: - ANI-U01

    /// One animation made of four parts, each with its share of the time.
    static func keyframes() -> UKElementRow {
        let row = UKElementRow(id: "ANI-U01", title: "Keyframes", note: "UIView.animateKeyframes: the box goes round the four corners, each part a quarter of the time.")
        let track = UIView().gfxSized(nil, 100)
        track.backgroundColor = UKTheme.surfaceContainerLow
        track.layer.cornerRadius = Radius.small
        track.layer.cornerCurve = .continuous
        let box = UKGFXSwatch(side: 40)
        box.accessibilityIdentifier = "ANI-U01-box"
        track.addSubview(box)
        NSLayoutConstraint.activate([
            box.topAnchor.constraint(equalTo: track.topAnchor, constant: 8),
            box.leadingAnchor.constraint(equalTo: track.leadingAnchor, constant: 8),
        ])
        row.add(track, fullWidth: true)
        var plays = 0
        let readout = UKReadout("played: 0")
        row.add(ukButton("Play the keyframes", id: "ANI-U01-play") {
            let sign: CGFloat = track.effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1
            let across = (track.bounds.width - 56) * sign
            let down = track.bounds.height - 56
            plays += 1
            readout.text = "played: \(plays)"
            UIView.animateKeyframes(withDuration: 2.4, delay: 0, options: [.calculationModeLinear, .beginFromCurrentState]) {
                UIView.addKeyframe(withRelativeStartTime: 0, relativeDuration: 0.25) {
                    box.transform = CGAffineTransform(translationX: across, y: 0)
                }
                UIView.addKeyframe(withRelativeStartTime: 0.25, relativeDuration: 0.25) {
                    box.transform = CGAffineTransform(translationX: across, y: down)
                }
                UIView.addKeyframe(withRelativeStartTime: 0.5, relativeDuration: 0.25) {
                    box.transform = CGAffineTransform(translationX: 0, y: down)
                }
                UIView.addKeyframe(withRelativeStartTime: 0.75, relativeDuration: 0.25) {
                    box.transform = .identity
                }
            }
        })
        row.add(readout, fullWidth: true)
        return row
    }

    // MARK: - ANI-U02

    /// UIKit Dynamics: the blocks are moved by a physics simulation, not by animations.
    static func dynamics() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-U02",
            title: "UIKit Dynamics",
            note: "A UIDynamicAnimator moves the blocks: gravity pulls them, they collide with each other and with the box, and a tap snaps the first one to the finger."
        )
        let pad = UKGESPad(height: 220)
        let readout = UKReadout()
        let arena = UKANIArena { text in readout.text = text }
        arena.accessibilityIdentifier = "ANI-U02-box"
        pad.addSubview(arena)
        arena.pin(to: pad)
        row.add(pad, fullWidth: true)
        row.add(UIStackView([
            ukButton("Drop", id: "ANI-U02-drop") { arena.drop() },
            ukButton("Put back", id: "ANI-U02-reset") { arena.putBack() },
        ], axis: .horizontal, spacing: 12))
        row.add(readout, fullWidth: true)
        return row
    }
}

/// The screen ANI-07 zooms into: the product, large.
final class UKANIZoomController: UKController {
    override func viewDidLoad() {
        showsSettingsButton = false
        super.viewDidLoad()
        screenName = "uikit/catalog/ANI/ANI-07-zoom"
        view.accessibilityIdentifier = "ANI-07-zoom-screen"
        view.tintColor = .systemBlue
        let picture = UKGFXNetworkImage(url: DemoImages.product(21)).gfxSized(nil, 320)
        picture.layer.cornerRadius = Radius.large
        picture.layer.cornerCurve = .continuous
        let name = UKLabel(ShopData.products[20].name, style: .headlineSmall)
        name.textAlignment = .center
        let close = ukButton("Close", style: .filled(), id: "ANI-07-zoom-close") { [weak self] in
            self?.dismiss(animated: true)
        }
        let column = UIStackView([picture, name, close], spacing: 16, alignment: .fill)
        let holder = UIStackView([column], spacing: 0, alignment: .fill)
        view.addSubview(holder)
        holder.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            holder.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            holder.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            holder.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
    }
}

/// The box of ANI-U02, with its blocks and the dynamic animator that moves them.
final class UKANIArena: UIView, UIDynamicAnimatorDelegate {
    private let blocks = [UKBlock("Shirt", tone: .strong), UKBlock("Shoes", tone: .accent), UKBlock("Hat")]
    private let report: (String) -> Void
    private var animator: UIDynamicAnimator?
    private var snap: UISnapBehavior?
    private var placed = false
    private var lastTap = "none"

    init(report: @escaping (String) -> Void) {
        self.report = report
        super.init(frame: .zero)
        blocks.forEach { block in
            block.translatesAutoresizingMaskIntoConstraints = true
            block.isUserInteractionEnabled = false
            addSubview(block)
        }
        UKGESHandler.on(UITapGestureRecognizer()) { [weak self] tap in
            self?.snapFirst(to: tap.location(in: tap.view))
        }.gesAttach(to: self)
        show(atRest: true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        if !placed, bounds.width > 0 {
            placed = true
            putBack()
        }
    }

    /// Gravity, collisions with the box's edges and with each other, and a little bounce.
    func drop() {
        let animator = makeAnimator()
        animator.removeAllBehaviors()
        snap = nil
        animator.addBehavior(UIGravityBehavior(items: blocks))
        let collision = UICollisionBehavior(items: blocks)
        collision.translatesReferenceBoundsIntoBoundary = true
        animator.addBehavior(collision)
        let bounce = UIDynamicItemBehavior(items: blocks)
        bounce.elasticity = 0.45
        bounce.friction = 0.3
        animator.addBehavior(bounce)
    }

    /// The blocks back in a row at the top, still.
    func putBack() {
        animator?.removeAllBehaviors()
        snap = nil
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 16
        for block in blocks {
            block.transform = .identity
            let size = block.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            let originX = rightToLeft ? bounds.width - x - size.width : x
            block.frame = CGRect(x: originX, y: 16, width: size.width, height: size.height)
            x += size.width + 12
        }
        lastTap = "none"
        show(atRest: true)
    }

    private func snapFirst(to point: CGPoint) {
        let animator = makeAnimator()
        if animator.behaviors.isEmpty {
            let collision = UICollisionBehavior(items: blocks)
            collision.translatesReferenceBoundsIntoBoundary = true
            animator.addBehavior(collision)
        }
        if let snap { animator.removeBehavior(snap) }
        let next = UISnapBehavior(item: blocks[0], snapTo: point)
        next.damping = 0.4
        animator.addBehavior(next)
        snap = next
        lastTap = "\(Int(point.x)), \(Int(point.y))"
        show(atRest: false)
    }

    private func makeAnimator() -> UIDynamicAnimator {
        if let animator { return animator }
        let animator = UIDynamicAnimator(referenceView: self)
        animator.delegate = self
        self.animator = animator
        return animator
    }

    private func show(atRest: Bool) {
        report("at rest: \(atRest ? "yes" : "no") · last tap: \(lastTap)")
    }

    func dynamicAnimatorDidPause(_ animator: UIDynamicAnimator) {
        show(atRest: true)
    }

    func dynamicAnimatorWillResume(_ animator: UIDynamicAnimator) {
        show(atRest: false)
    }
}

/// A line that says whether Reduce Motion is on, and follows the setting.
final class UKANIReduceMotionLine: UIView {
    private let readout = UKReadout()

    init() {
        super.init(frame: .zero)
        addSubview(readout)
        readout.pin(to: self)
        update()
        NotificationCenter.default.addObserver(self, selector: #selector(update), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func update() {
        readout.text = "Reduce Motion: \(UIAccessibility.isReduceMotionEnabled ? "on" : "off")"
    }
}

/// A track with a dot that is a plain CALayer, no view's own. Such a layer animates a change of
/// its position by itself, unless the change is made with its actions turned off.
final class UKANILayerLane: UIView {
    private let dot = CALayer()
    private var moved = false

    init() {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerLow
        layer.cornerRadius = 15
        dot.bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
        dot.cornerRadius = 11
        layer.addSublayer(dot)
        accessibilityIdentifier = "ANI-10-layer-lane"
        heightAnchor.constraint(equalToConstant: 30).isActive = true
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKANILayerLane, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        dot.backgroundColor = UKTheme.accent.resolvedColor(with: traitCollection).cgColor
        dot.position = place
        CATransaction.commit()
    }

    func move(disablingActions: Bool) {
        moved.toggle()
        CATransaction.begin()
        CATransaction.setDisableActions(disablingActions)
        dot.position = place
        CATransaction.commit()
    }

    private var place: CGPoint {
        let start: CGFloat = 4 + 11
        let end = bounds.width - 4 - 11
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        return CGPoint(x: moved != rightToLeft ? end : start, y: bounds.midY)
    }
}

/// Calls `step` on every frame for a while, with how far through it is, from 0 to 1.
final class UKANICounter: NSObject {
    private var link: CADisplayLink?
    private let duration: TimeInterval
    private let started = CACurrentMediaTime()
    private let step: (Double) -> Void

    init(duration: TimeInterval, step: @escaping (Double) -> Void) {
        self.duration = duration
        self.step = step
        super.init()
        // The display link keeps its target until it is stopped, at the end.
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func frame(_ link: CADisplayLink) {
        let progress = min(1, (CACurrentMediaTime() - started) / duration)
        step(progress)
        if progress >= 1 { stop() }
    }

    func stop() {
        link?.invalidate()
        link = nil
    }
}

extension UIView {
    /// The view controller that can present a screen over this view's: the topmost one presented
    /// from the controller that owns the view.
    var aniPresenter: UIViewController? {
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let controller = next as? UIViewController {
                var top = controller
                while let presented = top.presentedViewController { top = presented }
                return top
            }
            responder = next
        }
        return nil
    }
}

extension UIGestureRecognizer {
    /// Adds the recognizer to a view, and returns nothing: for a recognizer made in one expression.
    func gesAttach(to view: UIView) {
        view.addGestureRecognizer(self)
    }
}
