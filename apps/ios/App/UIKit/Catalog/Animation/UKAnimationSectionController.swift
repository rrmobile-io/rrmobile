import UIKit

/// The UIKit catalog's section "Animation" (ANI): views that change over time, by themselves or
/// because of a tap. Rows ANI-01 to ANI-10 and ANI-51 mirror the SwiftUI rows; ANI-U01 and ANI-U02
/// show keyframes and UIKit Dynamics, which only UIKit has.
///
/// UIKit animates a view's layer: while an animation runs, what is drawn (the presentation layer)
/// differs from the values the app set (the model layer). The rows show both kinds of change:
/// animations of the views' own properties, and changes of the view tree.
final class UKAnimationSectionController: UKSectionController, UKCatalogSection {
    static let code = "ANI"
    static let title = "Animation"
    static let elementCount = 12
    static let built = true

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(transitions())
        add(contentTransitions())
        add(crossFade())
        add(animatedValues())
        add(animatedSize())
        add(UKANIRows.selfRunning())
        add(UKANIRows.matchedGeometry())
        add(UKANIRows.gestureDriven())
        add(UKANIRows.animationsOff())
        add(UKANIRows.appMadeAnimations())
        add(UKANIRows.keyframes())
        add(UKANIRows.dynamics())
    }

    // MARK: - ANI-01

    /// Each box leaves the view tree and comes back; `UIView.transition(with:)` animates the
    /// change of the view that holds it.
    private func transitions() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-01",
            title: "transition",
            note: "Each box leaves the view tree and comes back. UIView.transition(with:) animates the change of the view that holds it."
        )
        let kinds: [(String, UIView.AnimationOptions?)] = [
            ("cross dissolve", .transitionCrossDissolve),
            ("flip from left", .transitionFlipFromLeft),
            ("flip from top", .transitionFlipFromTop),
            ("flip from bottom", .transitionFlipFromBottom),
            ("curl up", .transitionCurlUp),
            ("curl down", .transitionCurlDown),
            ("UIView.animate, alpha and scale", nil),
        ]
        let holders = kinds.map { _ in UIView().gfxSized(100, 64) }
        let boxes = kinds.map { _ in UKGFXSwatch(side: 48) }
        for (holder, box) in zip(holders, boxes) {
            Self.place(box, in: holder)
        }
        var shown = true
        let readout = UKReadout()
        func showCount() {
            readout.text = "boxes in the view tree: \(shown ? kinds.count : 0)"
        }
        let toggle = UIButton(configuration: .bordered())
        toggle.configuration?.title = "Hide the boxes"
        toggle.accessibilityIdentifier = "ANI-01-toggle"
        toggle.addAction(UIAction { [weak toggle] _ in
            shown.toggle()
            toggle?.configuration?.title = shown ? "Hide the boxes" : "Show the boxes"
            for (index, kind) in kinds.enumerated() {
                let holder = holders[index]
                let box = boxes[index]
                if let options = kind.1 {
                    UIView.transition(with: holder, duration: 0.6, options: [options, .curveEaseInOut]) {
                        if shown { Self.place(box, in: holder) } else { box.removeFromSuperview() }
                    }
                } else if shown {
                    Self.place(box, in: holder)
                    box.alpha = 0
                    box.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
                    UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseInOut) {
                        box.alpha = 1
                        box.transform = .identity
                    }
                } else {
                    UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseInOut) {
                        box.alpha = 0
                        box.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
                    } completion: { _ in
                        guard !shown else { return }
                        box.removeFromSuperview()
                        box.alpha = 1
                        box.transform = .identity
                    }
                }
            }
            showCount()
        }, for: .primaryActionTriggered)
        row.add(toggle)
        row.add(UKGFXFlow(zip(kinds, holders).map { UKGFXTile($0.0, width: 100, fills: true, content: $1) }, spacing: 4), fullWidth: true)
        showCount()
        row.add(readout, fullWidth: true)
        return row
    }

    private static func place(_ box: UIView, in holder: UIView) {
        guard box.superview !== holder else { return }
        holder.addSubview(box)
        NSLayoutConstraint.activate([
            box.centerXAnchor.constraint(equalTo: holder.centerXAnchor),
            box.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
        ])
    }

    // MARK: - ANI-02

    /// The view stays and what it shows changes: a `CATransition` on its layer animates the change.
    private func contentTransitions() -> UKElementRow {
        let row = UKElementRow(id: "ANI-02", title: "contentTransition", note: "The view stays; what it shows changes. A CATransition on the label's layer animates the change.")

        row.caption("CATransition, push: the new number pushes the old one out, up when it grows and down when it shrinks")
        var count = 12
        let number = UILabel()
        number.font = UKANIFonts.rounded(size: 28, weight: .semibold, style: .title1)
        number.adjustsFontForContentSizeCategory = true
        number.textColor = UKTheme.onSurface
        number.textAlignment = .center
        number.text = String(count)
        number.accessibilityIdentifier = "ANI-02-count"
        let window = UIView()
        window.clipsToBounds = true
        window.addSubview(number)
        number.pin(to: window, insets: NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
        window.widthAnchor.constraint(greaterThanOrEqualToConstant: 64).isActive = true
        func change(by delta: Int) {
            count += delta
            let push = CATransition()
            push.type = .push
            push.subtype = delta > 0 ? .fromTop : .fromBottom
            push.duration = 0.3
            push.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            number.layer.add(push, forKey: "count")
            number.text = String(count)
        }
        let minus = Self.symbolButton("minus", label: "Minus", id: "ANI-02-minus") { change(by: -1) }
        let plus = Self.symbolButton("plus", label: "Plus", id: "ANI-02-plus") { change(by: 1) }
        let jump = ukButton("Add 99", id: "ANI-02-jump") { change(by: 99) }
        row.add(UIStackView([minus, window, plus, jump], axis: .horizontal, spacing: 12, alignment: .center))

        row.caption("CATransition, fade: tap the text, and the same text changes weight and color")
        var strong = false
        let delivery = UIButton(configuration: .plain())
        delivery.accessibilityIdentifier = "ANI-02-interpolate"
        func styleDelivery() {
            var configuration = delivery.configuration ?? .plain()
            configuration.contentInsets = .zero
            var title = AttributedString("Free delivery")
            title.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .systemFont(ofSize: 20, weight: strong ? .black : .light))
            title.foregroundColor = strong ? UKTheme.accent : UKTheme.onSurface
            configuration.attributedTitle = title
            delivery.configuration = configuration
        }
        styleDelivery()
        delivery.addAction(UIAction { [weak delivery] _ in
            strong.toggle()
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.6
            delivery?.layer.add(fade, forKey: "style")
            styleDelivery()
        }, for: .primaryActionTriggered)
        row.add(delivery)

        row.caption("CATransition, push from the bottom: the next status pushes the old one out")
        let statuses = ["Order placed", "Packed", "On its way", "Delivered"]
        var step = 0
        let status = UKLabel(statuses[0], style: .titleMedium, lines: 1)
        let statusWindow = UIView().gfxSized(140, nil)
        statusWindow.clipsToBounds = true
        statusWindow.addSubview(status)
        status.pin(to: statusWindow)
        status.accessibilityIdentifier = "ANI-02-status"
        let next = ukButton("Next status", id: "ANI-02-next") {
            step = (step + 1) % statuses.count
            let push = CATransition()
            push.type = .push
            push.subtype = .fromTop
            push.duration = 0.35
            push.timingFunction = CAMediaTimingFunction(name: .easeOut)
            status.layer.add(push, forKey: "status")
            status.text = statuses[step]
        }
        row.add(UIStackView([statusWindow, next], axis: .horizontal, spacing: 12, alignment: .center))
        return row
    }

    /// A bordered button with a symbol and no title, the height of a button with one.
    private static func symbolButton(_ symbol: String, label: String, id: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.bordered()
        configuration.image = UIImage(systemName: symbol)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .body)
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityLabel = label
        button.accessibilityIdentifier = id
        return button
    }

    // MARK: - ANI-03

    /// Two layouts of the same products. The first sample fades one into the other: while the
    /// fade runs, both are in the view tree. The second moves the same views from one set of
    /// constraints to another.
    private func crossFade() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-03",
            title: "Cross-fade between two layouts",
            note: "While the fade runs, both layouts are in the view tree, one over the other."
        )
        let layout = UISegmentedControl(items: ["List", "Grid"])
        layout.selectedSegmentIndex = 0
        layout.accessibilityIdentifier = "ANI-03-layout"
        row.add(layout, fullWidth: true)

        let list = UIStackView((1...3).map { number in
            let picture = UKGFXNetworkImage(url: DemoImages.product(number), padding: 4).gfxSized(34, 34)
            picture.layer.cornerRadius = Radius.extraSmall
            picture.layer.cornerCurve = .continuous
            let name = UKLabel(ShopData.products[number - 1].name, style: .bodyMedium, lines: 1)
            return UIStackView([picture, name], axis: .horizontal, spacing: 12, alignment: .center)
        }, spacing: 8)
        list.accessibilityIdentifier = "ANI-03-list"
        let gridRows = [1, 4].map { first in
            UIStackView((first..<first + 3).map { number in
                let picture = UKGFXNetworkImage(url: DemoImages.product(number), padding: 6).gfxSized(nil, 56)
                picture.layer.cornerRadius = Radius.small
                picture.layer.cornerCurve = .continuous
                return picture
            }, axis: .horizontal, spacing: 8, distribution: .fillEqually)
        }
        let grid = UIStackView(gridRows, spacing: 8)
        grid.accessibilityIdentifier = "ANI-03-grid"
        let stage = UIView().gfxSized(nil, 128)
        func show(_ layout: UIView, over other: UIView) {
            if layout.superview == nil {
                stage.addSubview(layout)
                layout.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    layout.topAnchor.constraint(equalTo: stage.topAnchor, constant: 8),
                    layout.leadingAnchor.constraint(equalTo: stage.leadingAnchor),
                    layout.trailingAnchor.constraint(equalTo: stage.trailingAnchor),
                ])
                layout.alpha = 0
                stage.layoutIfNeeded()
            }
            UIView.animate(withDuration: 0.8, delay: 0, options: [.curveEaseInOut, .beginFromCurrentState]) {
                layout.alpha = 1
                other.alpha = 0
            } completion: { _ in
                // A tap during the fade may have chosen the other layout again.
                if other.alpha == 0 { other.removeFromSuperview() }
            }
        }
        show(list, over: grid)
        row.add(stage, fullWidth: true)

        row.caption("Constraints in an animation: the same three pictures in a column or in a row. The control swaps two sets of constraints, and layoutIfNeeded() inside UIView.animate moves them")
        let pictures = (1...3).map { number in
            let picture = UKGFXNetworkImage(url: DemoImages.product(number), padding: 4)
            picture.layer.cornerRadius = Radius.small
            picture.layer.cornerCurve = .continuous
            picture.translatesAutoresizingMaskIntoConstraints = false
            return picture
        }
        let board = UIView()
        board.accessibilityIdentifier = "ANI-03-constraints"
        pictures.forEach(board.addSubview)
        var shared: [NSLayoutConstraint] = []
        var column: [NSLayoutConstraint] = []
        var line: [NSLayoutConstraint] = []
        for (index, picture) in pictures.enumerated() {
            shared += [picture.widthAnchor.constraint(equalToConstant: 48), picture.heightAnchor.constraint(equalToConstant: 48)]
            let offset = CGFloat(index) * 56
            column += [picture.leadingAnchor.constraint(equalTo: board.leadingAnchor), picture.topAnchor.constraint(equalTo: board.topAnchor, constant: offset)]
            line += [picture.leadingAnchor.constraint(equalTo: board.leadingAnchor, constant: offset), picture.topAnchor.constraint(equalTo: board.topAnchor)]
        }
        let height = board.heightAnchor.constraint(equalToConstant: 160)
        NSLayoutConstraint.activate(shared + column + [height])
        row.add(board, fullWidth: true)

        layout.addAction(UIAction { [weak layout] _ in
            let inGrid = layout?.selectedSegmentIndex == 1
            if inGrid {
                show(grid, over: list)
            } else {
                show(list, over: grid)
            }
            NSLayoutConstraint.deactivate(inGrid ? column : line)
            NSLayoutConstraint.activate(inGrid ? line : column)
            height.constant = inGrid ? 48 : 160
            UIView.animate(withDuration: 0.8, delay: 0, options: .curveEaseInOut) {
                board.aniLayoutPage()
            }
        }, for: .valueChanged)
        return row
    }

    // MARK: - ANI-04

    /// The same change with different curves, and one change that animates several properties.
    private func animatedValues() -> UKElementRow {
        let row = UKElementRow(id: "ANI-04", title: "withAnimation, animation")
        row.caption("Five dots get the same change, each with a curve of its own: UIView.animate with linear and easeInOut, a spring with a bounce, a spring with a damping ratio, and a UIViewPropertyAnimator with a cubic curve")
        let names = ["linear", "easeInOut", "spring", "damping", "animator"]
        let lanes = names.map { _ in UKANILane() }
        let rows = zip(names, lanes).map { name, lane -> UIView in
            let label = UKLabel(name, style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1).gfxSized(72, nil)
            return UIStackView([label, lane], axis: .horizontal, spacing: 8, alignment: .center)
        }
        row.add(UIStackView(rows, spacing: 6), fullWidth: true)
        row.add(ukButton("Move the dots", id: "ANI-04-move") {
            let moved = !lanes[0].moved
            lanes.forEach { $0.moved = moved }
            UIView.animate(withDuration: 1, delay: 0, options: .curveLinear) { lanes[0].layoutIfNeeded() }
            UIView.animate(withDuration: 1, delay: 0, options: .curveEaseInOut) { lanes[1].layoutIfNeeded() }
            UIView.animate(springDuration: 1, bounce: 0.3) { lanes[2].layoutIfNeeded() }
            UIView.animate(withDuration: 1, delay: 0, usingSpringWithDamping: 0.4, initialSpringVelocity: 0) { lanes[3].layoutIfNeeded() }
            UIViewPropertyAnimator(duration: 1, controlPoint1: CGPoint(x: 0.2, y: 0.9), controlPoint2: CGPoint(x: 0.3, y: 1)) {
                lanes[4].layoutIfNeeded()
            }.startAnimation()
        })

        row.caption("UIView.animate(springDuration:bounce:): one change animates the size, the place, the color and the corners together")
        let box = UIView()
        box.backgroundColor = UKTheme.primary
        box.layer.cornerRadius = 8
        box.layer.cornerCurve = .continuous
        box.accessibilityIdentifier = "ANI-04-box"
        let field = UIView().gfxSized(nil, 72)
        field.addSubview(box)
        box.translatesAutoresizingMaskIntoConstraints = false
        let width = box.widthAnchor.constraint(equalToConstant: 72)
        let leading = box.leadingAnchor.constraint(equalTo: field.leadingAnchor)
        NSLayoutConstraint.activate([width, leading, box.topAnchor.constraint(equalTo: field.topAnchor), box.bottomAnchor.constraint(equalTo: field.bottomAnchor)])
        row.add(field, fullWidth: true)
        var changed = false
        row.add(ukButton("Change the box", id: "ANI-04-change") {
            changed.toggle()
            width.constant = changed ? 140 : 72
            leading.constant = changed ? 80 : 0
            UIView.animate(springDuration: 0.7, bounce: 0.35) {
                box.backgroundColor = changed ? UKTheme.accent : UKTheme.primary
                box.layer.cornerRadius = changed ? 36 : 8
                field.layoutIfNeeded()
            }
        })
        return row
    }

    // MARK: - ANI-05

    /// A card whose height animates as its details appear, and the rows under it move with it.
    private func animatedSize() -> UKElementRow {
        let row = UKElementRow(
            id: "ANI-05",
            title: "A size that animates",
            note: "The card grows over half a second, and the rows under it move down with it. The stack view animates the details as they stop being hidden."
        )
        let readout = UKReadout()
        let card = UKANIHeightReporter { height in
            readout.text = "card height: \(Int(height.rounded())) pt"
        }
        card.backgroundColor = UKTheme.surfaceContainer
        card.layer.cornerRadius = Radius.medium
        card.layer.cornerCurve = .continuous
        card.accessibilityIdentifier = "ANI-05-card"

        let title = UKLabel("Delivery and returns", style: .titleSmall)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        chevron.tintColor = UKTheme.onSurface
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        let header = UIStackView([title, chevron], axis: .horizontal, spacing: 8, alignment: .center)
        header.isUserInteractionEnabled = false
        let toggle = UKPressableControl()
        toggle.addSubview(header)
        header.pin(to: toggle)
        toggle.accessibilityIdentifier = "ANI-05-toggle"
        toggle.isAccessibilityElement = true
        toggle.accessibilityLabel = "Delivery and returns"
        toggle.accessibilityTraits = .button

        let details = UIStackView([
            Self.detail("Free delivery over 50", symbol: "shippingbox"),
            Self.detail("Returns within 30 days", symbol: "arrow.uturn.backward"),
            Self.detail("Pay when it arrives", symbol: "creditcard"),
        ], spacing: 6)
        details.isHidden = true
        details.alpha = 0
        let column = UIStackView([toggle, details], spacing: 8)
        card.addSubview(column)
        column.pin(to: card, insets: NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        row.add(card, fullWidth: true)
        row.add(readout, fullWidth: true)

        var expanded = false
        toggle.addAction(UIAction { [weak card] _ in
            expanded.toggle()
            UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseInOut) {
                details.isHidden = !expanded
                details.alpha = expanded ? 1 : 0
                chevron.transform = expanded ? CGAffineTransform(rotationAngle: .pi * 0.999) : .identity
                card?.aniLayoutPage()
            }
        }, for: .primaryActionTriggered)
        return row
    }

    /// The symbols have different widths. One width for all of them lines the texts up.
    private static func detail(_ text: String, symbol: String) -> UIView {
        let image = UIImageView(image: UIImage(systemName: symbol))
        image.tintColor = UKTheme.onSurfaceVariant
        image.contentMode = .center
        image.gfxSized(24, nil)
        return UIStackView([image, UKLabel(text, style: .bodyMedium, color: UKTheme.onSurfaceVariant)], axis: .horizontal, spacing: 8, alignment: .center)
    }
}

/// A capsule track with a dot that sits at its leading end, or at its trailing end when moved.
/// The dot's place is set in `layoutSubviews`, so a `layoutIfNeeded()` in an animation block
/// animates it.
final class UKANILane: UIView {
    let dot = UIView(frame: CGRect(x: 0, y: 0, width: 18, height: 18))
    var moved = false {
        didSet { setNeedsLayout() }
    }
    /// The room left free at each end of the track.
    var inset: CGFloat = 0 {
        didSet { setNeedsLayout() }
    }
    private let track = UIView()

    init(height: CGFloat = 22, dotSize: CGFloat = 18, filledTrack: Bool = false) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
        if filledTrack {
            backgroundColor = UKTheme.surfaceContainerLow
            layer.cornerRadius = height / 2
        } else {
            track.backgroundColor = UKTheme.surfaceContainerHighest
            addSubview(track)
        }
        dot.frame.size = CGSize(width: dotSize, height: dotSize)
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = dotSize / 2
        addSubview(dot)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let size = dot.bounds.width
        track.frame = CGRect(x: size / 2, y: bounds.midY - 3, width: max(0, bounds.width - size), height: 6)
        track.layer.cornerRadius = 3
        let start = inset + size / 2
        let end = bounds.width - inset - size / 2
        let leadingEnd = effectiveUserInterfaceLayoutDirection == .rightToLeft ? end : start
        let trailingEnd = effectiveUserInterfaceLayoutDirection == .rightToLeft ? start : end
        dot.center = CGPoint(x: moved ? trailingEnd : leadingEnd, y: bounds.midY)
    }
}

/// A view that reports its height each time it is laid out.
final class UKANIHeightReporter: UIView {
    private let report: (CGFloat) -> Void

    init(report: @escaping (CGFloat) -> Void) {
        self.report = report
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        report(bounds.height)
    }
}

/// The rounded font of the counting samples, with digits of one width, at the text size now on.
enum UKANIFonts {
    static func rounded(size: CGFloat, weight: UIFont.Weight, style: UIFont.TextStyle) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        var descriptor = base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        descriptor = descriptor.addingAttributes([
            .featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType, UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector]],
        ])
        return UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: descriptor, size: size))
    }
}

extension UIView {
    /// Lays out the page this view is on, so that an animation of its size also moves the rows
    /// under it.
    func aniLayoutPage() {
        var page: UIView = self
        var next = superview
        while let view = next {
            page = view
            if view is UIScrollView { break }
            next = view.superview
        }
        page.layoutIfNeeded()
    }
}
