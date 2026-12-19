import UIKit

// Rows LAY-51, LAY-U01, LAY-U02 and LAY-U03 of the Layout section: controllers inside a row,
// views from Interface Builder files, views drawn outside their parent, and margins. The screen
// LAY-U03 opens is at the end of this file.

// MARK: - LAY-51

extension UKLayoutSectionController {
    /// LAY-51: a container controller of the row's own. It swaps two child controllers with
    /// `addChild`, `willMove(toParent:)` and `didMove(toParent:)`, and the readout lists the calls
    /// in the order UIKit makes them.
    func customContainers() -> UKElementRow {
        let row = UKElementRow(id: "LAY-51", title: "Custom containers")
        row.caption("A container that shows one of two child controllers and swaps them with a cross-dissolve")
        let container = UKLAYContainerController()
        addChild(container)
        row.add(container.view, fullWidth: true)
        container.didMove(toParent: self)
        return row
    }
}

/// A container controller with a segmented control and one child controller under it.
final class UKLAYContainerController: UIViewController {
    private let picker = UISegmentedControl(items: ["Delivery", "Collect in store"])
    private let slot = UIView()
    private let log = UKReadout()
    private var events: [String] = []
    private lazy var children_ = [
        UKLAYChildController(name: "Delivery", symbol: "shippingbox", text: "Standard, 3 to 5 working days", log: { [weak self] in self?.record($0) }),
        UKLAYChildController(name: "Collect in store", symbol: "storefront", text: "Ready in 2 hours at Larkfield Row", log: { [weak self] in self?.record($0) }),
    ]
    private var current = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "LAY-51-container"
        picker.selectedSegmentIndex = 0
        picker.accessibilityIdentifier = "LAY-51-switch"
        picker.addAction(UIAction { [weak self] _ in self?.show(self?.picker.selectedSegmentIndex ?? 0) }, for: .valueChanged)
        slot.backgroundColor = UKTheme.surfaceContainerLow
        slot.layer.cornerRadius = Radius.medium
        slot.layer.cornerCurve = .continuous
        slot.clipsToBounds = true
        slot.heightAnchor.constraint(greaterThanOrEqualToConstant: 96).isActive = true
        log.accessibilityIdentifier = "LAY-51-log"
        let column = UIStackView([picker, slot, log], spacing: 8)
        view.addSubview(column)
        column.pin(to: view)

        let first = children_[0]
        addChild(first)
        slot.addSubview(first.view)
        first.view.pin(to: slot)
        first.didMove(toParent: self)
    }

    private func show(_ index: Int) {
        guard index != current else { return }
        let old = children_[current]
        let new = children_[index]
        current = index
        old.willMove(toParent: nil)
        addChild(new)
        new.view.translatesAutoresizingMaskIntoConstraints = false
        transition(from: old, to: new, duration: 0.3, options: [.transitionCrossDissolve]) {
            new.view.pin(to: self.slot)
        } completion: { _ in
            old.removeFromParent()
            new.didMove(toParent: self)
        }
    }

    private func record(_ event: String) {
        events.append(event)
        log.text = events.suffix(4).joined(separator: "\n")
    }
}

/// One child of the container: a symbol and two lines. It reports its containment calls to the
/// container's readout.
final class UKLAYChildController: UIViewController {
    private let name: String
    private let symbol: String
    private let text: String
    private let log: (String) -> Void

    init(name: String, symbol: String, text: String, log: @escaping (String) -> Void) {
        self.name = name
        self.symbol = symbol
        self.text = text
        self.log = log
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "LAY-51-child-\(name == "Delivery" ? "delivery" : "collect")"
        let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(textStyle: .title2)))
        icon.tintColor = UKTheme.accent
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let lines = UIStackView([UKLabel(name, style: .titleMedium, color: UKTheme.onSurface), UKLabel(text, style: .bodySmall, color: UKTheme.onSurfaceVariant)], spacing: 2)
        let row = UIStackView([icon, lines], axis: .horizontal, spacing: 12, alignment: .center)
        view.addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16),
            row.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        if parent == nil { log("willMove(toParent: nil) · \(name)") }
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if parent != nil { log("didMove(toParent:) · \(name)") }
    }
}

// MARK: - LAY-U01

extension UKLayoutSectionController {
    /// LAY-U01: views from Interface Builder. A card from a XIB, made with `UINib`, and a whole
    /// controller from a storyboard, added as a child. Their views are the same classes as views
    /// made in code; only how they are made differs.
    func interfaceBuilderViews() -> UKElementRow {
        let row = UKElementRow(id: "LAY-U01", title: "Views from a XIB and a storyboard")
        row.caption("A card from UKLAYCard.xib")
        row.add(UKLAYCardView.fromNib(), fullWidth: true)

        row.caption("A controller from UKLAYEmbedded.storyboard")
        if let embedded = UIStoryboard(name: "UKLAYEmbedded", bundle: nil).instantiateInitialViewController() {
            addChild(embedded)
            embedded.view.layer.cornerRadius = Radius.medium
            embedded.view.layer.cornerCurve = .continuous
            embedded.view.clipsToBounds = true
            row.add(embedded.view, fullWidth: true)
            embedded.didMove(toParent: self)
        }
        return row
    }
}

/// The card of `UKLAYCard.xib`. The XIB holds its subviews, their constraints, the outlets and
/// the button's action.
final class UKLAYCardView: UIView {
    @IBOutlet private var titleLabel: UILabel!
    @IBOutlet private var detailLabel: UILabel!
    @IBOutlet private var saveButton: UIButton!
    private var saved = false

    /// Makes the card from its XIB and gives it the app's colors, which the XIB leaves out.
    static func fromNib() -> UIView {
        let objects = UINib(nibName: "UKLAYCard", bundle: nil).instantiate(withOwner: nil)
        guard let card = objects.first as? UKLAYCardView else { return UIView() }
        card.style()
        return card
    }

    private func style() {
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        titleLabel.textColor = UKTheme.onSurface
        detailLabel.textColor = UKTheme.onSurfaceVariant
        tintColor = .systemBlue
    }

    @IBAction private func save(_ sender: UIButton) {
        saved.toggle()
        saveButton.configuration?.title = saved ? "Saved" : "Save"
        saveButton.configuration?.image = saved ? UIImage(systemName: "checkmark") : nil
    }
}

/// The controller of `UKLAYEmbedded.storyboard`: a line of text and a quantity with a stepper.
final class UKLAYStoryboardController: UIViewController {
    @IBOutlet private var quantityLabel: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.surfaceContainerHigh
        view.tintColor = .systemBlue
    }

    @IBAction private func quantityChanged(_ sender: UIStepper) {
        quantityLabel.text = "Quantity: \(Int(sender.value))"
    }
}

// MARK: - LAY-U02

extension UKLayoutSectionController {
    /// LAY-U02: subviews outside their parent. Without `clipsToBounds` a parent draws its
    /// subviews where they are, past its own edges; with it, they are cut at the edge. Either
    /// way a touch outside the parent never reaches them.
    func childrenOutside() -> UKElementRow {
        let row = UKElementRow(
            id: "LAY-U02",
            title: "Children outside their parent",
            note: "Tap the parts of the accent blocks that are outside the gray boxes: UIKit sends a touch only to views inside their parent's bounds."
        )
        let readout = UKReadout("taps on the accent blocks: 0")
        var taps = 0
        let count = {
            taps += 1
            readout.text = "taps on the accent blocks: \(taps)"
        }
        let samples = [("clipsToBounds false", false, "LAY-U02-unclipped"), ("clipsToBounds true", true, "LAY-U02-clipped")].map { title, clips, id in
            let parent = UKLAYOverflowBox(clips: clips, onTap: count)
            parent.accessibilityIdentifier = id
            return UIStackView([UKLabel(title, style: .labelSmall, color: UKTheme.onSurfaceVariant), parent], spacing: 16, alignment: .leading) as UIView
        }
        let pair = UIStackView(samples, axis: .horizontal, spacing: 40, alignment: .top)
        pair.isLayoutMarginsRelativeArrangement = true
        pair.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 28, trailing: 0)
        row.add(pair)
        row.add(readout)
        return row
    }
}

/// A gray box with a badge over its top trailing corner and a block that runs out past its
/// bottom edge.
final class UKLAYOverflowBox: UIView {
    private let onTap: () -> Void

    init(clips: Bool, onTap: @escaping () -> Void) {
        self.onTap = onTap
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHighest
        layer.cornerRadius = Radius.small
        clipsToBounds = clips
        let badge = UKBlock("9", tone: .strong)
        let block = UKBlock("Runs out", tone: .accent)
        for view in [badge, block] {
            view.translatesAutoresizingMaskIntoConstraints = false
            view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 120),
            heightAnchor.constraint(equalToConstant: 80),
            badge.centerXAnchor.constraint(equalTo: trailingAnchor),
            badge.centerYAnchor.constraint(equalTo: topAnchor),
            block.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            block.topAnchor.constraint(equalTo: bottomAnchor, constant: -20),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func tapped() {
        onTap()
    }
}

// MARK: - LAY-U03

extension UKLayoutSectionController {
    /// LAY-U03: layout margins. A view's margins can add to its parent's
    /// (`preservesSuperviewLayoutMargins`), and the keyboard has a layout guide of its own,
    /// which a bar can be pinned to.
    func marginsAndKeyboard() -> UKElementRow {
        let row = UKElementRow(id: "LAY-U03", title: "Margins and the keyboard guide")
        row.caption("An outer box with margins of 24, and an inner box with margins of 8 that runs to the outer box's edges. The block is pinned to the inner box's margins.")
        for (preserves, title) in [(true, "preservesSuperviewLayoutMargins true: the block keeps 24 from the outer edge"), (false, "preservesSuperviewLayoutMargins false: only the inner 8")] {
            let outer = UIView()
            outer.backgroundColor = UKTheme.surfaceContainerHigh
            outer.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
            let inner = UIView()
            inner.backgroundColor = UKTheme.accentContainer.withAlphaComponent(0.5)
            inner.preservesSuperviewLayoutMargins = preserves
            inner.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
            outer.addSubview(inner)
            inner.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                inner.topAnchor.constraint(equalTo: outer.topAnchor, constant: 4),
                inner.bottomAnchor.constraint(equalTo: outer.bottomAnchor, constant: -4),
                inner.leadingAnchor.constraint(equalTo: outer.leadingAnchor),
                inner.trailingAnchor.constraint(equalTo: outer.trailingAnchor),
            ])
            let block = UKBlock(preserves ? "24 in" : "8 in", tone: .strong)
            inner.addSubview(block)
            block.translatesAutoresizingMaskIntoConstraints = false
            let margins = inner.layoutMarginsGuide
            NSLayoutConstraint.activate([
                block.topAnchor.constraint(equalTo: margins.topAnchor),
                block.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
                block.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
                block.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            ])
            row.caption(title)
            row.add(outer, fullWidth: true)
        }
        row.content.setCustomSpacing(12, after: row.content.arrangedSubviews.last!)
        row.add(UKDemoLink("A bar pinned to the keyboard", id: "LAY-U03-keyboard"), fullWidth: true)
        return row
    }
}

/// A text view with a bar pinned to the keyboard's layout guide: the bar sits at the bottom of
/// the screen, and rides on top of the keyboard while it shows.
final class UKLAYKeyboardController: UKDemoController {
    private let readout = UKReadout()
    private let textView = UITextView()

    init() {
        super.init(title: "The keyboard guide", id: "LAY-U03-keyboard")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        textView.text = "Tap here to bring up the keyboard. The bar below is pinned to view.keyboardLayoutGuide, so it moves up with the keyboard, follows it when it is dragged down, and goes back to the bottom of the screen when it is gone."
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.backgroundColor = .clear
        textView.textColor = UKTheme.onSurface
        textView.keyboardDismissMode = .interactive
        textView.accessibilityIdentifier = "LAY-U03-text"
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)

        let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
        bar.accessibilityIdentifier = "LAY-U03-bar"
        // A bar over the content stops growing at a size that leaves the content room.
        bar.maximumContentSizeCategory = .accessibilityMedium
        let done = ukButton("Done", style: .plain(), id: "LAY-U03-done") { [weak self] in self?.textView.resignFirstResponder() }
        done.setContentHuggingPriority(.required, for: .horizontal)
        let line = UIStackView([readout, done], axis: .horizontal, spacing: 12, alignment: .center)
        bar.contentView.addSubview(line)
        line.pin(to: bar.contentView, insets: NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

        for item in [textView, bar] {
            item.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(item)
        }
        view.keyboardLayoutGuide.followsUndockedKeyboard = true
        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: bar.topAnchor),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = Int(view.keyboardLayoutGuide.layoutFrame.height)
        let text = "keyboard guide: \(height) pt high"
        if readout.text != text { readout.text = text }
    }
}
