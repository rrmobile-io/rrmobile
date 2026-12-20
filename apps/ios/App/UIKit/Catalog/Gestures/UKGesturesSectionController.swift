import UIKit
import UIKit.UIGestureRecognizerSubclass

/// The UIKit catalog's section "Gestures and input" (GES): taps, presses, drags, pinches, touches,
/// drag and drop, keys, the text loupe and the edges of the screen. Rows GES-01 to GES-11, GES-51
/// and GES-52 mirror the SwiftUI rows; GES-U01 and GES-U02 show swipes and shakes, which have a
/// recognizer or an event of their own in UIKit.
///
/// Every row shows what it read from the finger in a line of its own, so a recording can be
/// compared with what the app saw. A sample that takes drags sits in a box with an outline: a drag
/// that starts in the box belongs to the sample, not to the page.
final class UKGesturesSectionController: UKSectionController, UKCatalogSection {
    static let code = "GES"
    static let title = "Gestures and input"
    static let elementCount = 15
    static let built = true
    static var demos: [String: () -> UIViewController] {
        ["GES-11-edges": { UKGESEdgesController() }]
    }

    /// What the rows do when Command-K is pressed, and when the device is shaken.
    private var onShortcut: () -> Void = {}
    private var onShake: () -> Void = {}

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(taps())
        add(pressAndDoubleTap())
        add(checkMark())
        add(drags())
        add(snappingDrag())
        add(pinchRotatePan())
        add(UKGESRows.touches())
        add(UKGESRows.dragAndDrop())
        let keys = UKGESRows.focusKeysHover()
        onShortcut = keys.shortcut
        add(keys.row)
        add(UKGESRows.textLoupe())
        add(UKGESRows.systemGestureAreas())
        add(UKGESRows.combined())
        add(UKGESRows.hitTesting())
        add(UKGESRows.swipes())
        let shake = UKGESRows.shake()
        onShake = shake.shaken
        add(shake.row)
        // When a field gives up the keyboard, the page takes the shakes and the shortcut again.
        NotificationCenter.default.addObserver(self, selector: #selector(takeKeys), name: UITextView.textDidEndEditingNotification, object: nil)
    }

    // MARK: - Keys and shakes

    // A shake and a key command go to the first responder and up the responder chain from it. The
    // page is the first responder while nothing else is, so both reach it.
    override var canBecomeFirstResponder: Bool { true }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        takeKeys()
    }

    /// Makes the page the first responder, once the field that gave up the keyboard is done and
    /// only when no other view has become the first responder meanwhile.
    @objc private func takeKeys() {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.view.window != nil, UKGESFirstResponder.current == nil else { return }
            self.becomeFirstResponder()
        }
    }

    override var keyCommands: [UIKeyCommand]? {
        let count = UIKeyCommand(title: "Count", action: #selector(shortcut), input: "k", modifierFlags: .command)
        count.discoverabilityTitle = "Count"
        // Without this, the system gives the key command to a field that has the keyboard first.
        count.wantsPriorityOverSystemBehavior = true
        return [count]
    }

    @objc private func shortcut() {
        onShortcut()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            onShake()
        } else {
            super.motionEnded(motion, with: event)
        }
    }

    // MARK: - GES-01

    private func taps() -> UKElementRow {
        let row = UKElementRow(id: "GES-01", title: "Taps", note: "A button, a tap recognizer on a view that is not a button, and a tap that comes with its place.")

        row.caption("UIButton, touchUpInside")
        var buttonTaps = 0
        let buttonLine = UKReadout("button: 0")
        let button = ukButton("Tap", id: "GES-01-button") {}
        button.addAction(UIAction { _ in
            buttonTaps += 1
            buttonLine.text = "button: \(buttonTaps)"
        }, for: .touchUpInside)
        row.add(button)
        row.add(buttonLine, fullWidth: true)

        row.caption("UITapGestureRecognizer on a plain view")
        var viewTaps = 0
        let viewLine = UKReadout("view: 0")
        let pad = UKGESPad(height: 64)
        pad.label("Tap anywhere in here")
        pad.accessibilityIdentifier = "GES-01-view"
        pad.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { _ in
            viewTaps += 1
            viewLine.text = "view: \(viewTaps)"
        })
        row.add(pad, fullWidth: true)
        row.add(viewLine, fullWidth: true)

        row.caption("location(in:): the dot goes where the finger was")
        let spatial = UKGESPad(height: 120)
        let hint = spatial.label("Tap anywhere in here")
        spatial.accessibilityIdentifier = "GES-01-spatial"
        let dot = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 16))
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 8
        dot.isHidden = true
        dot.isUserInteractionEnabled = false
        spatial.addSubview(dot)
        let spatialLine = UKReadout("at: nothing yet")
        spatial.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { tap in
            // The place is read in the pad's own space, from its top left corner, in every layout direction.
            let point = tap.location(in: tap.view)
            hint.isHidden = true
            dot.isHidden = false
            dot.center = point
            spatialLine.text = "at: x \(Int(point.x)), y \(Int(point.y))"
        })
        row.add(spatial, fullWidth: true)
        row.add(spatialLine, fullWidth: true)
        return row
    }

    // MARK: - GES-02

    private func pressAndDoubleTap() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-02",
            title: "Long press, double tap",
            note: "The long press tells the view while the finger is still down, so the view can show it before the press counts."
        )
        row.caption("UILongPressGestureRecognizer, 0.6 seconds. A second recognizer with no wait shows when the finger is down")
        let long = UKGESPad(height: 72)
        let longLabel = long.label("Press and hold")
        long.accessibilityIdentifier = "GES-02-long"
        let ring = UKGESRing()
        long.addSubview(ring)
        ring.pin(to: long)
        var down = false
        var presses = 0
        let longLine = UKReadout()
        func showLong() {
            longLine.text = "finger down: \(down ? "yes" : "no"), long presses: \(presses)"
            longLabel.text = down ? "Keep holding" : "Press and hold"
            ring.lineWidth = down ? 3 : 0
            UIView.animate(withDuration: 0.15, delay: 0, options: [.curveEaseOut, .beginFromCurrentState]) {
                long.transform = down ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity
            }
        }
        showLong()
        let press = UKGESHandler.on(UILongPressGestureRecognizer()) { press in
            if press.state == .began {
                presses += 1
                showLong()
            }
        }
        press.minimumPressDuration = 0.6
        // A press with no wait sees the finger land and lift; it does not keep the touch from the other.
        let finger = UKGESHandler.on(UILongPressGestureRecognizer()) { finger in
            switch finger.state {
            case .began: down = true
            case .ended, .cancelled, .failed: down = false
            default: return
            }
            showLong()
        }
        finger.minimumPressDuration = 0
        finger.cancelsTouchesInView = false
        let together = UKGESDelegate()
        together.claimsDrags = false
        together.simultaneous = { _, other in other === press || other === finger }
        finger.gesHold(together)
        long.addGestureRecognizer(press)
        long.addGestureRecognizer(finger)
        row.add(long, fullWidth: true)
        row.add(longLine, fullWidth: true)

        row.caption("numberOfTapsRequired 2, and a single tap that waits for it to fail: require(toFail:)")
        let double = UKGESPad(height: 72)
        double.label("Tap once, or twice")
        double.accessibilityIdentifier = "GES-02-double"
        var doubles = 0
        var singles = 0
        let doubleLine = UKReadout("double taps: 0, single taps: 0")
        let twice = UKGESHandler.on(UITapGestureRecognizer()) { _ in
            doubles += 1
            doubleLine.text = "double taps: \(doubles), single taps: \(singles)"
        }
        twice.numberOfTapsRequired = 2
        let once = UKGESHandler.on(UITapGestureRecognizer()) { _ in
            singles += 1
            doubleLine.text = "double taps: \(doubles), single taps: \(singles)"
        }
        once.require(toFail: twice)
        double.addGestureRecognizer(twice)
        double.addGestureRecognizer(once)
        row.add(double, fullWidth: true)
        row.add(doubleLine, fullWidth: true)
        return row
    }

    // MARK: - GES-03

    /// A recognizer of the row's own: it draws every stroke, and recognizes the strokes that are
    /// check marks, a short line down and a longer one up.
    private func checkMark() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-03",
            title: "gesture",
            note: "A UIGestureRecognizer subclass of the app's own. It takes every stroke, so a line starts where the finger lands, "
                + "and it succeeds when the stroke is a check mark: down, then further up."
        )
        let pad = UKGESPad(height: 180, takesDrags: true)
        let hint = pad.label("Draw in here. Try a check mark")
        pad.accessibilityIdentifier = "GES-03-pad"
        let ink = UKGESInkView()
        pad.addSubview(ink)
        ink.pin(to: pad)
        row.add(pad, fullWidth: true)
        let line = UKReadout()
        var marks = 0
        let clear = ukButton("Clear", id: "GES-03-clear") {}
        func show(down: Bool) {
            line.text = "finger down: \(down ? "yes" : "no"), lines: \(ink.strokes.count), check marks: \(marks)"
            hint.isHidden = !ink.strokes.isEmpty
            clear.isEnabled = !ink.strokes.isEmpty
        }
        let recognizer = UKGESCheckMarkRecognizer { stroke, down in
            ink.update(stroke)
            show(down: down)
        }
        UKGESHandler.on(recognizer) { recognizer in
            if recognizer.state == .ended {
                marks += 1
                show(down: false)
            }
        }
        let delegate = UKGESDelegate()
        recognizer.gesHold(delegate)
        pad.addGestureRecognizer(recognizer)
        clear.addAction(UIAction { _ in
            ink.clear()
            show(down: false)
        }, for: .primaryActionTriggered)
        show(down: false)
        row.add(line, fullWidth: true)
        row.add(clear)
        return row
    }

    // MARK: - GES-04

    private func drags() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-04",
            title: "DragGesture",
            note: "The box follows the finger while the drag lasts, and stays where it is let go. It cannot leave its area."
        )
        row.caption("One axis: only the width of the drag is used")
        let one = UKGESDragArea(height: 72, side: 48, reach: CGSize(width: 110, height: 0), id: "GES-04-one")
        row.add(one, fullWidth: true)
        let oneLine = UKReadout("x: 0")
        one.moved = { place in oneLine.text = "x: \(Int(place.x))" }
        row.add(oneLine, fullWidth: true)

        row.caption("Two axes")
        let two = UKGESDragArea(height: 200, side: 56, reach: CGSize(width: 110, height: 64), id: "GES-04-two")
        row.add(two, fullWidth: true)
        let twoLine = UKReadout("x: 0, y: 0")
        two.moved = { place in twoLine.text = "x: \(Int(place.x)), y: \(Int(place.y))" }
        row.add(twoLine, fullWidth: true)
        return row
    }

    // MARK: - GES-05

    private func snappingDrag() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-05",
            title: "A drag that snaps",
            note: "The box rests only on the three rings. When the finger lets go, a spring takes it to the ring nearest "
                + "to where the drag was heading, so a quick flick is enough."
        )
        let track = UKGESSnapTrack()
        track.accessibilityIdentifier = "GES-05-track"
        row.add(track, fullWidth: true)
        let line = UKReadout("rests on ring 2 of 3")
        track.rested = { ring in line.text = "rests on ring \(ring + 1) of 3" }
        row.add(line, fullWidth: true)
        return row
    }

    // MARK: - GES-06

    private func pinchRotatePan() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-06",
            title: "MagnifyGesture, RotateGesture",
            note: "Pinch, turn and move with two fingers, all at once: the three recognizers run simultaneously. "
                + "In the simulator, hold Option for two fingers."
        )
        let pad = UKGESPad(height: 260, takesDrags: true)
        pad.accessibilityIdentifier = "GES-06-pad"
        let swatch = UKGFXSwatch(side: 96)
        swatch.isUserInteractionEnabled = false
        pad.addSubview(swatch)
        NSLayoutConstraint.activate([swatch.centerXAnchor.constraint(equalTo: pad.centerXAnchor), swatch.centerYAnchor.constraint(equalTo: pad.centerYAnchor)])
        row.add(pad, fullWidth: true)
        let line = UKReadout()
        row.add(line, fullWidth: true)

        var scale: CGFloat = 1
        var angle: CGFloat = 0
        var offset = CGPoint.zero
        func limited(_ value: CGFloat) -> CGFloat { min(max(value, 0.4), 3) }
        func apply() {
            swatch.transform = CGAffineTransform(translationX: offset.x, y: offset.y).rotated(by: angle).scaledBy(x: scale, y: scale)
            let degrees = Int((angle * 180 / .pi).rounded())
            line.text = "scale: \(String(format: "%.2f", scale)), turned: \(degrees) degrees, moved: \(Int(offset.x)), \(Int(offset.y))"
        }
        apply()
        let pinch = UKGESHandler.on(UIPinchGestureRecognizer()) { pinch in
            scale = limited(scale * pinch.scale)
            pinch.scale = 1
            apply()
        }
        let rotation = UKGESHandler.on(UIRotationGestureRecognizer()) { rotation in
            angle += rotation.rotation
            rotation.rotation = 0
            apply()
        }
        let pan = UKGESHandler.on(UIPanGestureRecognizer()) { pan in
            let moved = pan.translation(in: pan.view)
            offset.x += moved.x
            offset.y += moved.y
            pan.setTranslation(.zero, in: pan.view)
            apply()
        }
        let delegate = UKGESDelegate()
        let mine: [UIGestureRecognizer] = [pinch, rotation, pan]
        delegate.simultaneous = { _, other in mine.contains { $0 === other } }
        for recognizer in mine {
            recognizer.gesHold(delegate)
            pad.addGestureRecognizer(recognizer)
        }
        row.add(ukButton("Put it back", id: "GES-06-reset") {
            scale = 1
            angle = 0
            offset = .zero
            UIView.animate(springDuration: 0.4, bounce: 0.1) { apply() }
        })
        return row
    }
}

// MARK: - Parts of the rows above

/// Finds the first responder: an action sent to no target goes to it.
enum UKGESFirstResponder {
    fileprivate static weak var found: UIResponder?

    static var current: UIResponder? {
        found = nil
        UIApplication.shared.sendAction(#selector(UIResponder.gesReportFirstResponder(_:)), to: nil, from: nil, for: nil)
        return found
    }
}

extension UIResponder {
    @objc fileprivate func gesReportFirstResponder(_ sender: Any?) {
        UKGESFirstResponder.found = self
    }
}

/// An outline drawn inside a pad while it is held.
final class UKGESRing: UIView {
    var lineWidth: CGFloat = 0 {
        didSet { layer.borderWidth = lineWidth }
    }

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        gfxBorder(UKTheme.accent, width: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A recognizer that sees a check mark: a stroke that goes down and then up, further than it went
/// down. It reports every stroke as it is drawn, whether it turns out to be a check mark or not.
final class UKGESCheckMarkRecognizer: UIGestureRecognizer {
    private let report: ([CGPoint], Bool) -> Void
    private var points: [CGPoint] = []
    private var lowest = CGPoint.zero
    private var wentDown = false

    init(report: @escaping ([CGPoint], Bool) -> Void) {
        self.report = report
        super.init(target: nil, action: nil)
        // The ink is drawn as the finger moves; a check mark is known only when it lifts.
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard touches.count == 1, let touch = touches.first, points.isEmpty else {
            state = .failed
            return
        }
        let point = touch.location(in: view)
        points = [point]
        lowest = point
        wentDown = false
        report(points, true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard state != .failed, let touch = touches.first else { return }
        let point = touch.location(in: view)
        points.append(point)
        report(points, true)
        if point.y > lowest.y {
            lowest = point
            wentDown = lowest.y - points[0].y > 12
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let first = points.first, let last = points.last else {
            state = .failed
            return
        }
        report(points, false)
        // Down, then up further than it went down, and on to the other side of the lowest point.
        let down = lowest.y - first.y
        let up = lowest.y - last.y
        let across = abs(last.x - lowest.x) > 8 && (last.x - lowest.x).sign == (lowest.x - first.x).sign
        state = wentDown && up > down * 1.2 && across ? .ended : .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        report(points, false)
        state = .cancelled
    }

    override func reset() {
        super.reset()
        points = []
    }
}

/// The strokes of GES-03, in one shape layer.
final class UKGESInkView: UIView {
    private(set) var strokes: [[CGPoint]] = []
    private var drawing = false
    private let shape = CAShapeLayer()

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        shape.fillColor = nil
        shape.lineWidth = 3
        shape.lineCap = .round
        shape.lineJoin = .round
        layer.addSublayer(shape)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKGESInkView, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The stroke the finger is drawing. A stroke that has ended is kept, and the next one starts.
    func update(_ stroke: [CGPoint]) {
        if stroke.count == 1 || strokes.isEmpty {
            strokes.append(stroke)
        } else {
            strokes[strokes.count - 1] = stroke
        }
        redraw()
    }

    func clear() {
        strokes = []
        redraw()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        shape.frame = bounds
        shape.strokeColor = UKTheme.accent.resolvedColor(with: traitCollection).cgColor
    }

    private func redraw() {
        let path = UIBezierPath()
        for stroke in strokes {
            guard let first = stroke.first else { continue }
            path.move(to: first)
            if stroke.count == 1 {
                path.addArc(withCenter: first, radius: 1, startAngle: 0, endAngle: 2 * .pi, clockwise: true)
            }
            stroke.dropFirst().forEach { path.addLine(to: $0) }
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.path = path.cgPath
        CATransaction.commit()
    }
}

/// A pad with a box the finger drags. The box stays where it is let go, within `reach` of the
/// middle. A reach of 0 in height keeps it on one line.
final class UKGESDragArea: UKGESPad {
    var moved: (CGPoint) -> Void = { _ in }
    private let box: UKGFXSwatch
    private let reach: CGSize
    private var place = CGPoint.zero

    init(height: CGFloat, side: CGFloat, reach: CGSize, id: String) {
        box = UKGFXSwatch(side: side)
        self.reach = reach
        super.init(height: height, takesDrags: true)
        addSubview(box)
        NSLayoutConstraint.activate([box.centerXAnchor.constraint(equalTo: centerXAnchor), box.centerYAnchor.constraint(equalTo: centerYAnchor)])
        // The box takes the drag, as the SwiftUI row's does. A drag that starts beside it does
        // nothing, and does not scroll the page either.
        box.accessibilityIdentifier = id
        let delegate = UKGESDelegate()
        let pan = UKGESHandler.on(UIPanGestureRecognizer()) { [weak self] pan in
            self?.follow(pan)
        }
        pan.gesHold(delegate)
        box.addGestureRecognizer(pan)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func follow(_ pan: UIPanGestureRecognizer) {
        let moved = pan.translation(in: self)
        let now = CGPoint(
            x: min(max(place.x + moved.x, -reach.width), reach.width),
            y: min(max(place.y + moved.y, -reach.height), reach.height)
        )
        box.transform = CGAffineTransform(translationX: now.x, y: now.y)
        if pan.state == .ended || pan.state == .cancelled {
            place = now
        }
        self.moved(now)
    }
}

/// The track of GES-05: three rings and a box that snaps to the ring nearest to where the drag was
/// heading when the finger let go.
final class UKGESSnapTrack: UKGESPad {
    var rested: (Int) -> Void = { _ in }
    private let stops: [CGFloat] = [-104, 0, 104]
    private var stop = 1
    private let box = UKGFXSwatch(side: 52)

    init() {
        super.init(height: 96, takesDrags: true)
        for place in stops {
            let ring = UKGFXLayerView(width: 64, height: 64) { view in
                view.layer.cornerRadius = 32
                view.layer.borderWidth = 0
                if view.layer.sublayers?.first(where: { $0.name == "ring" }) == nil {
                    let shape = CAShapeLayer()
                    shape.name = "ring"
                    view.layer.addSublayer(shape)
                }
                guard let shape = view.layer.sublayers?.first(where: { $0.name == "ring" }) as? CAShapeLayer else { return }
                shape.frame = view.bounds
                shape.path = UIBezierPath(ovalIn: view.bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
                shape.fillColor = nil
                shape.strokeColor = view.cg(UKTheme.outline)
                shape.lineDashPattern = [4, 3]
            }
            ring.isUserInteractionEnabled = false
            addSubview(ring)
            NSLayoutConstraint.activate([
                ring.centerXAnchor.constraint(equalTo: centerXAnchor, constant: place),
                ring.centerYAnchor.constraint(equalTo: centerYAnchor),
            ])
        }
        box.isUserInteractionEnabled = false
        addSubview(box)
        NSLayoutConstraint.activate([box.centerXAnchor.constraint(equalTo: centerXAnchor), box.centerYAnchor.constraint(equalTo: centerYAnchor)])
        let delegate = UKGESDelegate()
        let pan = UKGESHandler.on(UIPanGestureRecognizer()) { [weak self] pan in
            self?.follow(pan)
        }
        pan.gesHold(delegate)
        addGestureRecognizer(pan)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func follow(_ pan: UIPanGestureRecognizer) {
        // The rings are placed from left to right in every layout direction, as the SwiftUI row's offsets are.
        let drag = pan.translation(in: self).x
        switch pan.state {
        case .changed:
            box.transform = CGAffineTransform(translationX: min(max(stops[stop] + drag, -124), 124), y: 0)
        case .ended, .cancelled:
            // Where the box would stop if it kept going: the distance a flick at this speed covers
            // while it slows down.
            let velocity = pan.velocity(in: self).x
            let heading = stops[stop] + drag + velocity * 0.2
            stop = stops.indices.min { abs(stops[$0] - heading) < abs(stops[$1] - heading) } ?? stop
            UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
                self.box.transform = CGAffineTransform(translationX: self.stops[self.stop], y: 0)
            }
            rested(stop)
        default:
            break
        }
    }

}
