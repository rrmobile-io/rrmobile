import UIKit

/// Rows GES-07 to GES-11, GES-51, GES-52, GES-U01 and GES-U02 of the gestures section.
enum UKGESRows {
    // MARK: - GES-07

    static func touches() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-07",
            title: "UIKit touches",
            note: "A view that reads the touches itself, with touchesBegan and the others, and draws a ring under each finger in draw(_:). "
                + "While a finger is on it, the view refuses the page's scroll gesture."
        )
        let pad = UKGESPad(height: 220, takesDrags: true)
        let hint = pad.label("Put three or more fingers in here")
        pad.accessibilityIdentifier = "GES-07-pad"
        let line = UKReadout("fingers down: 0, most at once: 0")
        var most = 0
        let surface = UKGESTouchSurface { count in
            most = max(most, count)
            hint.isHidden = count > 0
            line.text = "fingers down: \(count), most at once: \(most)"
        }
        pad.addSubview(surface)
        surface.pin(to: pad)
        row.add(pad, fullWidth: true)
        row.add(line, fullWidth: true)
        return row
    }

    // MARK: - GES-08

    static func dragAndDrop() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-08",
            title: "Drag and drop",
            note: "Press and hold a chip or a table row until it lifts, then drag it. The system draws the lifted copy, not the app."
        )
        row.caption("UIDragInteraction and UIDropInteraction: move the chips between the two areas")
        let chips = UKGESChipBoard()
        row.add(chips, fullWidth: true)

        row.caption("An item provider: the drop reads the text from it, as from another app")
        let scarf = UKGESScarf()
        row.add(scarf, fullWidth: true)

        row.caption("UITableView with a drag delegate and a drop delegate: move the rows within a table or to the other")
        let tables = UKGESTables()
        row.add(tables, fullWidth: true)
        return row
    }

    // MARK: - GES-09

    static func focusKeysHover() -> (row: UKElementRow, shortcut: () -> Void) {
        let row = UKElementRow(
            id: "GES-09",
            title: "Focus, keys and hover",
            note: "Input that does not come from a finger. It needs a hardware keyboard or a pointer: "
                + "on an iPhone with neither, the lines below stay as they are."
        )
        row.caption("A view that can be the first responder, and pressesBegan: tap it, or Tab to it, then every key is reported")
        let keys = UKGESKeyPad()
        row.add(keys, fullWidth: true)
        let keyLine = UKReadout()
        keys.changed = { focused, key in
            keyLine.text = "focused: \(focused ? "yes" : "no"), last key: \(key)"
        }
        row.add(keyLine, fullWidth: true)

        row.caption("UIKeyCommand: Command-K presses the button")
        var uses = 0
        let useLine = UKReadout("pressed: 0")
        let count = {
            uses += 1
            useLine.text = "pressed: \(uses)"
        }
        row.add(ukButton("Count", id: "GES-09-shortcut", action: count))
        row.add(useLine, fullWidth: true)

        row.caption("UIHoverGestureRecognizer and UIPointerInteraction: a pointer over the view, on an iPad with a trackpad or a mouse")
        let hover = UKGESPad(height: 64)
        let hoverLabel = hover.label("No pointer here")
        hover.accessibilityIdentifier = "GES-09-hover"
        let hoverLine = UKReadout("pointer over: no")
        hover.addGestureRecognizer(UKGESHandler.on(UIHoverGestureRecognizer()) { recognizer in
            let over = recognizer.state == .began || recognizer.state == .changed
            hoverLabel.text = over ? "The pointer is here" : "No pointer here"
            hoverLine.text = "pointer over: \(over ? "yes" : "no")"
        })
        hover.addInteraction(UIPointerInteraction(delegate: nil))
        row.add(hover, fullWidth: true)
        row.add(hoverLine, fullWidth: true)
        return (row, count)
    }

    // MARK: - GES-10

    static func textLoupe() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-10",
            title: "The text loupe",
            note: "Press and hold on text, then drag. The system draws the loupe, the selection handles and the Copy menu "
                + "above the app: they are not views of the app."
        )
        row.caption("A UITextView that can be selected and not edited")
        let text = UITextView()
        text.isEditable = false
        text.isScrollEnabled = false
        text.backgroundColor = .clear
        text.textContainerInset = .zero
        text.textContainer.lineFragmentPadding = 0
        text.font = UKGESFonts.body
        text.adjustsFontForContentSizeCategory = true
        text.textColor = UKTheme.onSurface
        text.text = "Order 1042 leaves the warehouse on Tuesday and arrives two days later."
        text.accessibilityIdentifier = "GES-10-text"
        row.add(text, fullWidth: true)

        row.caption("A UITextView that can be edited")
        let editor = UITextView()
        editor.font = UKGESFonts.body
        editor.adjustsFontForContentSizeCategory = true
        editor.textColor = UKTheme.onSurface
        editor.backgroundColor = UKTheme.surfaceContainerHigh
        editor.layer.cornerRadius = Radius.small
        editor.layer.cornerCurve = .continuous
        editor.textContainerInset = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        editor.text = "Move the caret in this field: press and hold, then drag."
        editor.accessibilityIdentifier = "GES-10-editor"
        editor.gfxSized(nil, 96)
        row.add(editor, fullWidth: true)

        row.caption("UITextLoupeSession: a view of the app's own, not a text view, asks the system for the loupe while it is pressed and dragged")
        let loupe = UKGESLoupeView()
        row.add(loupe, fullWidth: true)
        let line = UKReadout("loupe: not shown")
        loupe.changed = { shown, index in
            line.text = shown ? "loupe: shown, caret after letter \(index)" : "loupe: not shown, caret after letter \(index)"
        }
        row.add(line, fullWidth: true)
        return row
    }

    // MARK: - GES-11

    static func systemGestureAreas() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-11",
            title: "System gesture areas",
            note: "The edges of the screen belong to the system first: back from the leading edge, home from the bottom. "
                + "A screen can ask the system to wait, and to hide the home indicator. Both hold for a whole screen."
        )
        row.add(UKDemoLink("Open the screen", id: "GES-11-edges"), fullWidth: true)
        return row
    }

    // MARK: - GES-51

    static func combined() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-51",
            title: "Gestures put together",
            note: "Two recognizers on one view, and a recognizer on a view around another. The lines say which of them got the touch."
        )
        row.caption("require(toFail:): a double tap is tried first, and a single tap counts only when it fails")
        let exclusive = UKGESPad(height: 64)
        exclusive.label("Tap once, or twice")
        exclusive.accessibilityIdentifier = "GES-51-exclusive"
        let exclusiveLine = UKReadout("double: 0, single: 0")
        twoTaps(on: exclusive, together: false, line: exclusiveLine)
        row.add(exclusive, fullWidth: true)
        row.add(exclusiveLine, fullWidth: true)

        row.caption("shouldRecognizeSimultaneouslyWith: the same two recognizers, and both count")
        let simultaneous = UKGESPad(height: 64)
        simultaneous.label("Tap once, or twice")
        simultaneous.accessibilityIdentifier = "GES-51-simultaneous"
        let simultaneousLine = UKReadout("double: 0, single: 0")
        twoTaps(on: simultaneous, together: true, line: simultaneousLine)
        row.add(simultaneous, fullWidth: true)
        row.add(simultaneousLine, fullWidth: true)

        row.caption("One after the other: a long press, and only then a drag")
        let sequenced = UKGESSequencedArea()
        row.add(sequenced, fullWidth: true)
        let holdLine = UKReadout("now: waiting for a long press")
        sequenced.changed = { now in holdLine.text = "now: \(now)" }
        row.add(holdLine, fullWidth: true)

        row.caption("A tap on the outer view, set up in three ways, around a view with a tap of its own")
        let nest = UKGESNestedTaps()
        row.add(nest.menu)
        row.add(nest, fullWidth: true)
        row.add(nest.line, fullWidth: true)
        row.add(nest.note, fullWidth: true)
        return row
    }

    private static func twoTaps(on pad: UIView, together: Bool, line: UKReadout) {
        var doubles = 0
        var singles = 0
        func show() { line.text = "double: \(doubles), single: \(singles)" }
        let twice = UKGESHandler.on(UITapGestureRecognizer()) { _ in
            doubles += 1
            show()
        }
        twice.numberOfTapsRequired = 2
        let once = UKGESHandler.on(UITapGestureRecognizer()) { _ in
            singles += 1
            show()
        }
        if together {
            let delegate = UKGESDelegate()
            delegate.claimsDrags = false
            delegate.simultaneous = { _, other in other === twice }
            once.gesHold(delegate)
        } else {
            once.require(toFail: twice)
        }
        pad.addGestureRecognizer(twice)
        pad.addGestureRecognizer(once)
    }

    // MARK: - GES-52

    static func hitTesting() -> UKElementRow {
        let row = UKElementRow(
            id: "GES-52",
            title: "Hit testing",
            note: "Where a touch lands is not always where something is drawn: a view can let touches through, "
                + "and the area that counts can have another shape than the view."
        )
        row.caption("isUserInteractionEnabled: a tinted layer over a button")
        let stage = UIView().gfxSized(nil, 76)
        var buttonTaps = 0
        var layerTaps = 0
        let line = UKReadout("button: 0, layer: 0")
        func show() { line.text = "button: \(buttonTaps), layer: \(layerTaps)" }
        let button = ukButton("Under the layer", style: .borderedProminent(), id: "GES-52-button") {
            buttonTaps += 1
            show()
        }
        stage.addSubview(button)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([button.centerXAnchor.constraint(equalTo: stage.centerXAnchor), button.centerYAnchor.constraint(equalTo: stage.centerYAnchor)])
        let cover = UIView()
        cover.backgroundColor = UKTheme.accent.withAlphaComponent(0.18)
        cover.layer.cornerRadius = Radius.small
        cover.layer.cornerCurve = .continuous
        cover.accessibilityIdentifier = "GES-52-layer"
        cover.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { _ in
            layerTaps += 1
            show()
        })
        stage.addSubview(cover)
        cover.pin(to: stage)
        row.add(UKGFXToggle("The layer takes the touches", id: "GES-52-layer-switch", isOn: true) { on in
            cover.isUserInteractionEnabled = on
        }, fullWidth: true)
        row.add(stage, fullWidth: true)
        row.add(line, fullWidth: true)

        row.caption("point(inside:with:): the corners of the square do not count")
        let circle = UKGESCircleTarget()
        circle.accessibilityIdentifier = "GES-52-circle"
        let circleLine = UKReadout("in the circle: 0")
        var circleTaps = 0
        circle.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { _ in
            circleTaps += 1
            circleLine.text = "in the circle: \(circleTaps)"
        })
        row.add(circle)
        row.add(circleLine, fullWidth: true)

        row.caption("hitTest(_:with:): a row with a gap. The first row lets a touch in the gap through; the second takes it")
        var plainTaps = 0
        var shapedTaps = 0
        let rowLine = UKReadout("first row: 0, second row: 0")
        func showRows() { rowLine.text = "first row: \(plainTaps), second row: \(shapedTaps)" }
        let plain = UKGESGapRow("Only the text and the symbol", wholeArea: false)
        plain.accessibilityIdentifier = "GES-52-row-plain"
        plain.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { _ in
            plainTaps += 1
            showRows()
        })
        let shaped = UKGESGapRow("The whole row", wholeArea: true)
        shaped.accessibilityIdentifier = "GES-52-row-shaped"
        shaped.addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { _ in
            shapedTaps += 1
            showRows()
        })
        row.add(UIStackView([plain, shaped], spacing: 8), fullWidth: true)
        row.add(rowLine, fullWidth: true)

        row.caption("A larger touch area: point(inside:with:) adds 16 points around the small button, drawn here as a dashed line")
        var smallTaps = 0
        let smallLine = UKReadout("small button: 0")
        let small = UKGESLargerTarget {
            smallTaps += 1
            smallLine.text = "small button: \(smallTaps)"
        }
        small.accessibilityIdentifier = "GES-52-larger"
        let room = UIView().gfxSized(nil, 64)
        room.addSubview(small)
        small.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([small.centerYAnchor.constraint(equalTo: room.centerYAnchor), small.leadingAnchor.constraint(equalTo: room.leadingAnchor, constant: 24)])
        row.add(room, fullWidth: true)
        row.add(smallLine, fullWidth: true)
        return row
    }

    // MARK: - GES-U01

    static func swipes() -> UKElementRow {
        let row = UKElementRow(id: "GES-U01", title: "Swipes", note: "Four UISwipeGestureRecognizers, one for each direction. A swipe is a quick drag that ends at once; a slow drag is not one.")
        let pad = UKGESPad(height: 140, takesDrags: true)
        let label = pad.label("Swipe in here")
        pad.accessibilityIdentifier = "GES-U01-pad"
        var count = 0
        let line = UKReadout("swipes: 0, last: none")
        let directions: [(UISwipeGestureRecognizer.Direction, String, String)] = [
            (.left, "left", "arrow.left"), (.right, "right", "arrow.right"), (.up, "up", "arrow.up"), (.down, "down", "arrow.down"),
        ]
        let arrow = UIImageView()
        arrow.tintColor = UKTheme.accent
        arrow.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 32, weight: .semibold)
        pad.addSubview(arrow)
        arrow.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([arrow.centerXAnchor.constraint(equalTo: pad.centerXAnchor), arrow.topAnchor.constraint(equalTo: pad.topAnchor, constant: 16)])
        let delegate = UKGESDelegate()
        for (direction, name, symbol) in directions {
            let swipe = UKGESHandler.on(UISwipeGestureRecognizer()) { _ in
                count += 1
                line.text = "swipes: \(count), last: \(name)"
                label.text = "Swiped \(name)"
                arrow.image = UIImage(systemName: symbol)
                arrow.alpha = 1
                UIView.animate(withDuration: 0.6, delay: 0.3, options: .curveEaseOut) { arrow.alpha = 0.25 }
            }
            swipe.direction = direction
            swipe.gesHold(delegate)
            pad.addGestureRecognizer(swipe)
        }
        row.add(pad, fullWidth: true)
        row.add(line, fullWidth: true)
        return row
    }

    // MARK: - GES-U02

    static func shake() -> (row: UKElementRow, shaken: () -> Void) {
        let row = UKElementRow(
            id: "GES-U02",
            title: "Shake",
            note: "motionEnded(_:with:) on the page: UIKit gives a shake to the first responder. In the simulator, Device, Shake."
        )
        var count = 0
        let line = UKReadout("shakes: 0")
        line.accessibilityIdentifier = "GES-U02-readout"
        let phone = UIImageView(image: UIImage(systemName: "iphone.gen3.radiowaves.left.and.right", withConfiguration: UIImage.SymbolConfiguration(pointSize: 36)))
        phone.tintColor = UKTheme.onSurface
        row.add(phone)
        row.add(line, fullWidth: true)
        return (row, {
            count += 1
            line.text = "shakes: \(count)"
            let wiggle = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            wiggle.values = [0, -0.2, 0.2, -0.15, 0.15, 0]
            wiggle.duration = 0.5
            phone.layer.add(wiggle, forKey: "wiggle")
        })
    }
}

/// The text font of GES-10, at the text size now on.
enum UKGESFonts {
    static var body: UIFont { UIFont.preferredFont(forTextStyle: .body) }
}

// MARK: - GES-07

/// Keeps the touches that are down, and draws a ring under each.
final class UKGESTouchSurface: UIView {
    private let onChange: (Int) -> Void
    private var active: Set<UITouch> = []

    init(onChange: @escaping (Int) -> Void) {
        self.onChange = onChange
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.formUnion(touches)
        changed()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.subtract(touches)
        changed()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.subtract(touches)
        changed()
    }

    /// UIKit asks the view a touch landed on before a gesture of a view around it begins.
    /// Saying no to pans keeps the page still while fingers move in here.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        !(gestureRecognizer is UIPanGestureRecognizer)
    }

    private func changed() {
        setNeedsDisplay()
        onChange(active.count)
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let ink = UKTheme.accent.resolvedColor(with: traitCollection)
        context.setLineWidth(3)
        context.setStrokeColor(ink.cgColor)
        context.setFillColor(ink.withAlphaComponent(0.2).cgColor)
        for touch in active {
            let point = touch.location(in: self)
            let ring = CGRect(x: point.x - 30, y: point.y - 30, width: 60, height: 60)
            context.fillEllipse(in: ring)
            context.strokeEllipse(in: ring)
        }
    }
}

// MARK: - GES-08

/// The shelf and the bag of GES-08, with the chips that move between them.
final class UKGESChipBoard: UIView, UIDragInteractionDelegate, UIDropInteractionDelegate {
    private var shelf = ["Shirt", "Shoes", "Hat"]
    private var bag: [String] = []
    private let shelfZone = UKGESZone("Shelf", id: "GES-08-shelf")
    private let bagZone = UKGESZone("Bag", id: "GES-08-bag")
    private let line = UKReadout()
    private var chips: [String: UKBlock] = [:]

    init() {
        super.init(frame: .zero)
        for name in shelf {
            let chip = UKBlock(name, tone: .strong)
            chip.accessibilityIdentifier = "GES-08-\(name)"
            // Drag interactions are off on an iPhone until the app turns them on.
            let drag = UIDragInteraction(delegate: self)
            drag.isEnabled = true
            chip.addInteraction(drag)
            chip.isUserInteractionEnabled = true
            chips[name] = chip
        }
        shelfZone.addInteraction(UIDropInteraction(delegate: self))
        bagZone.addInteraction(UIDropInteraction(delegate: self))
        let column = UIStackView([shelfZone, bagZone, line], spacing: 8)
        addSubview(column)
        column.pin(to: self)
        show()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func show() {
        shelfZone.setChips(shelf.compactMap { chips[$0] })
        bagZone.setChips(bag.compactMap { chips[$0] })
        line.text = "shelf: \(shelf.count), bag: \(bag.count)"
    }

    func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: UIDragSession) -> [UIDragItem] {
        guard let name = chips.first(where: { $0.value === interaction.view })?.key else { return [] }
        let item = UIDragItem(itemProvider: NSItemProvider(object: name as NSString))
        item.localObject = name
        return [item]
    }

    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
        // Only the chips of this row count. Text dragged in from another app is refused.
        session.localDragSession != nil && session.items.contains { known($0) != nil }
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
        UIDropProposal(operation: .move)
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnter session: UIDropSession) {
        (interaction.view as? UKGESZone)?.targeted = true
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidExit session: UIDropSession) {
        (interaction.view as? UKGESZone)?.targeted = false
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnd session: UIDropSession) {
        (interaction.view as? UKGESZone)?.targeted = false
    }

    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: UIDropSession) {
        let names = session.items.compactMap(known)
        let toBag = interaction.view === bagZone
        shelf.removeAll { names.contains($0) }
        bag.removeAll { names.contains($0) }
        if toBag { bag += names } else { shelf += names }
        UIView.animate(withDuration: 0.25) {
            self.show()
            self.aniLayoutPage()
        }
    }

    private func known(_ item: UIDragItem) -> String? {
        guard let name = item.localObject as? String, chips[name] != nil else { return nil }
        return name
    }
}

/// An area chips are dropped in: a title and the chips, in lines that wrap.
final class UKGESZone: UIView {
    var targeted = false {
        didSet { backgroundColor = targeted ? UKTheme.accentContainer : UKTheme.surfaceContainerHigh }
    }
    private let flow = UKGFXFlow([], spacing: 8)
    private let empty = UKLabel("Empty", style: .labelMedium, color: UKTheme.onSurfaceVariant)

    init(_ title: String, id: String) {
        super.init(frame: .zero)
        accessibilityIdentifier = id
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        let column = UIStackView([UKLabel(title, style: .labelSmall, color: UKTheme.onSurfaceVariant), flow, empty], spacing: 8)
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        heightAnchor.constraint(greaterThanOrEqualToConstant: 84).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func setChips(_ chips: [UIView]) {
        flow.setViews(chips)
        flow.isHidden = chips.isEmpty
        empty.isHidden = !chips.isEmpty
    }
}

/// The older pair of GES-08: a chip whose item provider carries its text, and a target that reads
/// the text from the provider, as it would from another app.
final class UKGESScarf: UIView, UIDragInteractionDelegate, UIDropInteractionDelegate {
    private let target = UKLabel("Drop here", style: .labelMedium, color: UKTheme.onSurfaceVariant)
    private let line = UKReadout("dropped: nothing yet")

    init() {
        super.init(frame: .zero)
        let chip = UKBlock("Scarf", tone: .accent)
        chip.accessibilityIdentifier = "GES-08-old-chip"
        let drag = UIDragInteraction(delegate: self)
        drag.isEnabled = true
        chip.addInteraction(drag)
        chip.setContentHuggingPriority(.required, for: .horizontal)
        target.textAlignment = .center
        target.backgroundColor = UKTheme.surfaceContainerHigh
        target.layer.cornerRadius = Radius.small
        target.layer.cornerCurve = .continuous
        target.clipsToBounds = true
        target.isUserInteractionEnabled = true
        target.accessibilityIdentifier = "GES-08-old-target"
        target.gfxSized(nil, 56)
        target.addInteraction(UIDropInteraction(delegate: self))
        let pair = UIStackView([chip, target], axis: .horizontal, spacing: 12, alignment: .center)
        let column = UIStackView([pair, line], spacing: 8)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: UIDragSession) -> [UIDragItem] {
        [UIDragItem(itemProvider: NSItemProvider(object: "Scarf" as NSString))]
    }

    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
        session.canLoadObjects(ofClass: NSString.self)
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
        UIDropProposal(operation: .copy)
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnter session: UIDropSession) {
        target.backgroundColor = UKTheme.accentContainer
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidExit session: UIDropSession) {
        target.backgroundColor = UKTheme.surfaceContainerHigh
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnd session: UIDropSession) {
        target.backgroundColor = UKTheme.surfaceContainerHigh
    }

    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: UIDropSession) {
        _ = session.loadObjects(ofClass: NSString.self) { [weak self] objects in
            self?.line.text = "dropped: \((objects.first as? String) ?? "not text")"
        }
    }
}

/// Two tables whose rows move by drag and drop, within a table or from one to the other.
final class UKGESTables: UIView, UITableViewDataSource, UITableViewDragDelegate, UITableViewDropDelegate {
    private var lists = [["Socks", "Belt", "Cap"], ["Jacket"]]
    private let tables = [UITableView(frame: .zero, style: .plain), UITableView(frame: .zero, style: .plain)]
    private let line = UKReadout()

    init() {
        super.init(frame: .zero)
        let titles = ["To pack", "Packed"]
        let ids = ["GES-08-to-pack", "GES-08-packed"]
        var columns: [UIView] = []
        for (index, table) in tables.enumerated() {
            table.dataSource = self
            table.dragDelegate = self
            table.dropDelegate = self
            // Drag in a table is off on an iPhone until the app turns it on.
            table.dragInteractionEnabled = true
            table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
            table.accessibilityIdentifier = ids[index]
            table.rowHeight = UITableView.automaticDimension
            table.estimatedRowHeight = 44
            let embedded = UKEmbedded(table, minimumHeight: 132)
            columns.append(UIStackView([UKLabel(titles[index], style: .labelSmall, color: UKTheme.onSurfaceVariant), embedded], spacing: 6))
        }
        let column = UIStackView(columns + [line], spacing: 12)
        addSubview(column)
        column.pin(to: self)
        show()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func show() {
        line.text = "to pack: \(lists[0].count), packed: \(lists[1].count)"
    }

    private func list(of tableView: UITableView) -> Int {
        tableView === tables[0] ? 0 : 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        lists[list(of: tableView)].count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = lists[list(of: tableView)][indexPath.row]
        content.image = UIImage(systemName: "line.3.horizontal")
        content.imageProperties.tintColor = UKTheme.onSurfaceVariant
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.accessibilityIdentifier = "GES-08-row-\(lists[list(of: tableView)][indexPath.row])"
        return cell
    }

    // A move within one table: the table view moves the row, and the app moves its data.
    func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        let index = list(of: tableView)
        let name = lists[index].remove(at: source.row)
        lists[index].insert(name, at: destination.row)
    }

    func tableView(_ tableView: UITableView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        let name = lists[list(of: tableView)][indexPath.row]
        let item = UIDragItem(itemProvider: NSItemProvider(object: name as NSString))
        item.localObject = name
        return [item]
    }

    func tableView(_ tableView: UITableView, canHandle session: UIDropSession) -> Bool {
        session.localDragSession != nil
    }

    func tableView(_ tableView: UITableView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal {
        UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    // A move from the other table. A move within this one went to moveRowAt instead.
    func tableView(_ tableView: UITableView, performDropWith coordinator: UITableViewDropCoordinator) {
        let index = list(of: tableView)
        let other = 1 - index
        for item in coordinator.items {
            guard let name = item.dragItem.localObject as? String, let from = lists[other].firstIndex(of: name) else { continue }
            let row = min(coordinator.destinationIndexPath?.row ?? lists[index].count, lists[index].count)
            lists[other].remove(at: from)
            lists[index].insert(name, at: row)
            tables[other].deleteRows(at: [IndexPath(row: from, section: 0)], with: .automatic)
            tableView.insertRows(at: [IndexPath(row: row, section: 0)], with: .automatic)
            coordinator.drop(item.dragItem, toRowAt: IndexPath(row: row, section: 0))
        }
        show()
    }
}

// MARK: - GES-09

/// A pad that can be the first responder and that the focus can reach. While it is the first
/// responder, it reports each key pressed on a hardware keyboard.
final class UKGESKeyPad: UKGESPad {
    var changed: (Bool, String) -> Void = { _, _ in } {
        didSet { report() }
    }
    private var lastKey = "none"
    private let words: UKLabel
    private let ring = UKGESRing()

    init() {
        words = UKLabel("Not focused", style: .labelMedium, color: UKTheme.onSurfaceVariant)
        super.init(height: 64)
        accessibilityIdentifier = "GES-09-focus"
        words.textAlignment = .center
        addSubview(words)
        words.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            words.centerXAnchor.constraint(equalTo: centerXAnchor),
            words.centerYAnchor.constraint(equalTo: centerYAnchor),
            words.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 12),
            words.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 8),
        ])
        addSubview(ring)
        ring.pin(to: self)
        addGestureRecognizer(UKGESHandler.on(UITapGestureRecognizer()) { recognizer in
            recognizer.view?.becomeFirstResponder()
        })
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var canBecomeFirstResponder: Bool { true }
    override var canBecomeFocused: Bool { true }

    override func becomeFirstResponder() -> Bool {
        let became = super.becomeFirstResponder()
        report()
        return became
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        report()
        return resigned
    }

    // Tab brings the focus here; the pad then takes the keys.
    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        super.didUpdateFocus(in: context, with: coordinator)
        if context.nextFocusedItem === self {
            _ = becomeFirstResponder()
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        // Tab is left alone, so the focus can move on.
        guard let key = presses.first?.key, key.keyCode != .keyboardTab else {
            super.pressesBegan(presses, with: event)
            return
        }
        lastKey = Self.name(of: key)
        report()
    }

    private func report() {
        let focused = isFirstResponder
        words.text = focused ? "Has the focus. Press a key." : "Not focused"
        ring.lineWidth = focused ? 2 : 0
        changed(focused, lastKey)
    }

    private static func name(of key: UIKey) -> String {
        switch key.keyCode {
        case .keyboardUpArrow: "up arrow"
        case .keyboardDownArrow: "down arrow"
        case .keyboardLeftArrow: "left arrow"
        case .keyboardRightArrow: "right arrow"
        case .keyboardReturnOrEnter: "return"
        case .keyboardSpacebar: "space"
        case .keyboardEscape: "escape"
        case .keyboardDeleteOrBackspace: "delete"
        default: key.characters.isEmpty ? "a key with no character" : key.characters
        }
    }

}

// MARK: - GES-10

/// A line of text the app draws itself, with a caret. A press and a drag move the caret, and a
/// `UITextLoupeSession` shows the system's loupe over it while the finger moves.
final class UKGESLoupeView: UIView {
    var changed: (Bool, Int) -> Void = { _, _ in }
    private let label = UKLabel("Linen shirt, size M, in sand", style: .bodyLarge, lines: 1)
    private let caret = UIView()
    private var index = 0
    private var session: UITextLoupeSession?

    init() {
        super.init(frame: .zero)
        accessibilityIdentifier = "GES-10-loupe"
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        gfxBorder(UKTheme.outlineVariant, width: 1)
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 14, leading: 12, bottom: 14, trailing: 12))
        caret.backgroundColor = .systemBlue
        caret.isUserInteractionEnabled = false
        addSubview(caret)
        let press = UKGESHandler.on(UILongPressGestureRecognizer()) { [weak self] press in
            self?.follow(press)
        }
        press.minimumPressDuration = 0.3
        let delegate = UKGESDelegate()
        press.gesHold(delegate)
        addGestureRecognizer(press)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        caret.frame = caretRect
    }

    private func follow(_ press: UILongPressGestureRecognizer) {
        let point = press.location(in: self)
        index = letterIndex(at: point)
        caret.frame = caretRect
        switch press.state {
        case .began:
            session = UITextLoupeSession.begin(at: point, fromSelectionWidgetView: caret, in: self)
            changed(session != nil, index)
        case .changed:
            session?.move(to: point, withCaretRect: caretRect, trackingCaret: true)
            changed(session != nil, index)
        default:
            session?.invalidate()
            session = nil
            changed(false, index)
        }
    }

    /// The letter the point is nearest to the end of, from the label's text layout.
    private func letterIndex(at point: CGPoint) -> Int {
        let text = label.text ?? ""
        let font = label.font ?? UIFont.preferredFont(forTextStyle: .body)
        let local = point.x - label.frame.minX
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let along = rightToLeft ? label.bounds.width - local : local
        var best = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for count in 0...text.count {
            let width = (String(text.prefix(count)) as NSString).size(withAttributes: [.font: font]).width
            let distance = abs(width - along)
            if distance < bestDistance {
                best = count
                bestDistance = distance
            }
        }
        return best
    }

    private var caretRect: CGRect {
        let text = label.text ?? ""
        let font = label.font ?? UIFont.preferredFont(forTextStyle: .body)
        let width = (String(text.prefix(index)) as NSString).size(withAttributes: [.font: font]).width
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let x = rightToLeft ? label.frame.maxX - width - 2 : label.frame.minX + width
        return CGRect(x: x, y: label.frame.minY, width: 2, height: label.frame.height)
    }
}

// MARK: - GES-51

/// A box that a long press picks up, and only then a drag moves.
final class UKGESSequencedArea: UKGESPad {
    var changed: (String) -> Void = { _ in }
    private let box = UKGFXSwatch(side: 56)
    private var place = CGPoint.zero
    private var start = CGPoint.zero

    init() {
        super.init(height: 160, takesDrags: true)
        box.accessibilityIdentifier = "GES-51-sequenced"
        addSubview(box)
        NSLayoutConstraint.activate([box.centerXAnchor.constraint(equalTo: centerXAnchor), box.centerYAnchor.constraint(equalTo: centerYAnchor)])
        // A long press goes on reporting the finger's moves after it began: the drag is the same recognizer.
        let press = UKGESHandler.on(UILongPressGestureRecognizer()) { [weak self] press in
            self?.follow(press)
        }
        press.minimumPressDuration = 0.4
        press.gesHold(UKGESDelegate())
        box.addGestureRecognizer(press)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func follow(_ press: UILongPressGestureRecognizer) {
        let point = press.location(in: self)
        switch press.state {
        case .began:
            start = point
            changed("held, ready to drag")
            UIView.animate(withDuration: 0.15) { self.show(self.place, lifted: true) }
        case .changed:
            let now = limited(CGPoint(x: place.x + point.x - start.x, y: place.y + point.y - start.y))
            show(now, lifted: true)
            changed("dragging")
        default:
            place = limited(CGPoint(x: place.x + point.x - start.x, y: place.y + point.y - start.y))
            changed("waiting for a long press")
            UIView.animate(withDuration: 0.15) { self.show(self.place, lifted: false) }
        }
    }

    private func show(_ at: CGPoint, lifted: Bool) {
        box.transform = CGAffineTransform(translationX: at.x, y: at.y).scaledBy(x: lifted ? 1.15 : 1, y: lifted ? 1.15 : 1)
    }

    private func limited(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, -110), 110), y: min(max(point.y, -44), 44))
    }
}

/// An inner view with a tap of its own, in an outer view whose tap is set up in one of three ways.
final class UKGESNestedTaps: UKGESPad {
    enum Way: String, CaseIterable {
        case plain = "the outer tap alone"
        case first = "the outer tap first"
        case both = "both taps"
    }

    let menu = UIButton(configuration: .bordered())
    let line = UKReadout("outer: 0, inner: 0")
    let note = UKLabel(nil, style: .bodySmall, color: UKTheme.onSurfaceVariant)
    private var way = Way.plain
    private var outerTaps = 0
    private var innerTaps = 0
    private let inner = UKBlock("Inner view", tone: .strong)
    private var outerTap: UITapGestureRecognizer!
    private var innerTap: UITapGestureRecognizer!

    init() {
        super.init(height: 88)
        accessibilityIdentifier = "GES-51-outer"
        inner.accessibilityIdentifier = "GES-51-inner"
        inner.isUserInteractionEnabled = true
        addSubview(inner)
        inner.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            inner.centerXAnchor.constraint(equalTo: centerXAnchor),
            inner.centerYAnchor.constraint(equalTo: centerYAnchor),
            inner.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 8),
        ])

        innerTap = UKGESHandler.on(UITapGestureRecognizer()) { [weak self] _ in
            self?.innerTaps += 1
            self?.show()
        }
        inner.addGestureRecognizer(innerTap)
        outerTap = UKGESHandler.on(UITapGestureRecognizer()) { [weak self] _ in
            self?.outerTaps += 1
            self?.show()
        }
        let delegate = UKGESDelegate()
        delegate.claimsDrags = false
        // The outer tap first: the inner one waits for it to fail, which it does not on the inner view.
        // Both: the two may recognize together.
        delegate.simultaneous = { [weak self] _, other in self?.way == .both && other === self?.innerTap }
        delegate.waitsFor = { _, _ in false }
        outerTap.gesHold(delegate)
        let innerDelegate = UKGESDelegate()
        innerDelegate.claimsDrags = false
        innerDelegate.waitsFor = { [weak self] _, other in self?.way == .first && other === self?.outerTap }
        innerTap.gesHold(innerDelegate)
        addGestureRecognizer(outerTap)

        menu.accessibilityIdentifier = "GES-51-parent-way"
        menu.showsMenuAsPrimaryAction = true
        menu.changesSelectionAsPrimaryAction = true
        menu.menu = UIMenu(children: Way.allCases.map { way in
            UIAction(title: way.rawValue, state: way == .plain ? .on : .off) { [weak self] _ in
                self?.way = way
                self?.show()
            }
        })
        show()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func show() {
        line.text = "outer: \(outerTaps), inner: \(innerTaps)"
        note.text = switch way {
        case .plain: "The outer tap alone: a tap on the inner view goes to the inner view only. The deepest view's recognizer wins."
        case .first: "The outer tap first: the inner tap waits for the outer one to fail, so the outer view takes the tap, also on the inner view."
        case .both: "Both taps: shouldRecognizeSimultaneouslyWith says yes, so a tap on the inner view counts for both."
        }
    }
}

// MARK: - GES-52

/// A square whose touch area is the circle drawn in it.
final class UKGESCircleTarget: UIView {
    init() {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        gfxSized(168, 168)
        let circle = UIView()
        circle.backgroundColor = UKTheme.accentContainer
        circle.layer.cornerRadius = 84
        circle.isUserInteractionEnabled = false
        addSubview(circle)
        circle.pin(to: self)
        let label = UKLabel("Tap", style: .labelMedium, color: UKTheme.onSurfaceVariant)
        addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([label.centerXAnchor.constraint(equalTo: centerXAnchor), label.centerYAnchor.constraint(equalTo: centerYAnchor)])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let middle = CGPoint(x: bounds.midX, y: bounds.midY)
        return hypot(point.x - middle.x, point.y - middle.y) <= bounds.width / 2
    }
}

/// A row with a text at its leading end, a symbol at its trailing end, and a gap between. With
/// `wholeArea` off, a touch in the gap goes through the row to what is behind it.
final class UKGESGapRow: UIView {
    private let wholeArea: Bool
    private let parts: [UIView]

    init(_ title: String, wholeArea: Bool) {
        self.wholeArea = wholeArea
        let label = UKLabel(title, style: .bodyMedium)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .footnote).applying(UIImage.SymbolConfiguration(weight: .semibold))))
        chevron.tintColor = UKTheme.onSurfaceVariant
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        parts = [label, chevron]
        super.init(frame: .zero)
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        gfxBorder(UKTheme.outlineVariant, width: 1)
        let line = UIStackView([label, UIView(), chevron], axis: .horizontal, spacing: 8, alignment: .center)
        line.isUserInteractionEnabled = false
        addSubview(line)
        line.pin(to: self, insets: NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    // The view that takes a touch is the one hitTest returns. Returning nil sends the touch on to
    // the views behind this one.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        if wholeArea { return hit }
        let onPart = parts.contains { $0.convert($0.bounds, to: self).insetBy(dx: -4, dy: -8).contains(point) }
        return onPart ? hit : nil
    }
}

/// A small button whose touch area reaches 16 points past its edges.
final class UKGESLargerTarget: UIView {
    private let button: UIButton

    init(action: @escaping () -> Void) {
        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: "plus")
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)
        button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityLabel = "Add"
        super.init(frame: .zero)
        addSubview(button)
        button.pin(to: self)
        gfxSized(24, 24)
        let outline = UKGFXDashedOutline()
        outline.isUserInteractionEnabled = false
        addSubview(outline)
        outline.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            outline.topAnchor.constraint(equalTo: topAnchor, constant: -16),
            outline.bottomAnchor.constraint(equalTo: bottomAnchor, constant: 16),
            outline.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -16),
            outline.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -16, dy: -16).contains(point)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        self.point(inside: point, with: event) ? button : nil
    }
}
