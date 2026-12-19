import UIKit

/// The search's filters, in a sheet that opens at half height and can be pulled to full height
/// (catalog row OVL-02). It works on a copy: nothing changes until Show is tapped.
final class UKShopFilterController: UIViewController {
    private var draft: SearchFilters
    private let query: String
    private let apply: (SearchFilters) -> Void

    private let priceLabel = UKLabel(style: .bodyMedium, color: UKTheme.onSurfaceVariant, lines: 1)
    private lazy var slider = UKShopRangeSlider(range: draft.price, limits: SearchFilters.priceBounds, step: 5)
    private var sizeChips: [(size: String, chip: UKShopChip)] = []
    private var swatches: [(group: ColorGroup, view: UKShopSwatch)] = []
    private let saleSwitch = UISwitch()
    private let newSwitch = UISwitch()

    init(filters: SearchFilters, query: String, apply: @escaping (SearchFilters) -> Void) {
        draft = filters
        self.query = query
        self.apply = apply
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private var matchCount: Int {
        ShopData.products.filter { $0.matches(query: query) && draft.matches($0) }.count
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        UKShopStyle.settleDirection(in: view)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        view.accessibilityIdentifier = "SHP-06-filter-sheet"
        title = "Filters"
        let reset = UIBarButtonItem(title: "Reset", primaryAction: UIAction { [weak self] _ in
            self?.draft = SearchFilters()
            self?.update()
        })
        reset.accessibilityIdentifier = "SHP-06-filter-reset"
        navigationItem.leftBarButtonItem = reset
        let show = UIBarButtonItem(title: "Show", primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            self.apply(self.draft)
            self.dismiss(animated: true)
        })
        show.style = .done
        show.accessibilityIdentifier = "SHP-06-filter-apply"
        navigationItem.rightBarButtonItem = show

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.pin(to: view)
        let stack = UIStackView([priceSection(), sizeSection(), colorSection(), toggles()], spacing: 20)
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 24, bottom: 32, trailing: 24))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48).isActive = true
        update()
    }

    // MARK: Sections

    private func priceSection() -> UIView {
        let title = UKLabel("Price", style: .titleMedium, lines: 1)
        priceLabel.font = UKShopStyle.monospacedDigits(.bodyMedium)
        priceLabel.accessibilityIdentifier = "SHP-06-price-label"
        priceLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        let row = UIStackView([title, filler, priceLabel], axis: .horizontal, alignment: .firstBaseline)
        slider.valueLabel = { "$\(Int($0))" }
        slider.accessibilityIdentifier = "SHP-06-price"
        slider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.draft.price = self.slider.range
            self.update()
        }, for: .valueChanged)
        return UIStackView([row, slider], spacing: 4)
    }

    private func sizeSection() -> UIView {
        let flow = UKShopFlowView(spacing: 8)
        for size in SearchSuggestions.allSizes {
            let chip = UKShopChip(size, showsCheck: true) { [weak self] in
                guard let self else { return }
                if self.draft.sizes.remove(size) == nil {
                    self.draft.sizes.insert(size)
                }
                self.update()
            }
            chip.accessibilityIdentifier = "SHP-06-size-\(size)"
            sizeChips.append((size, chip))
        }
        flow.setViews(sizeChips.map(\.chip))
        return UIStackView([UKLabel("Size", style: .titleMedium, lines: 1), flow], spacing: 8)
    }

    private func colorSection() -> UIView {
        let flow = UKShopFlowView(spacing: 12)
        for group in ColorGroup.allCases {
            let swatch = UKShopSwatch(group) { [weak self] in
                guard let self else { return }
                if self.draft.colors.remove(group) == nil {
                    self.draft.colors.insert(group)
                }
                self.update()
            }
            swatch.accessibilityIdentifier = "SHP-06-color-\(group.rawValue)"
            swatches.append((group, swatch))
        }
        flow.setViews(swatches.map(\.view))
        return UIStackView([UKLabel("Colour", style: .titleMedium, lines: 1), flow], spacing: 8)
    }

    private func toggles() -> UIView {
        saleSwitch.accessibilityIdentifier = "SHP-06-sale"
        saleSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.draft.onSaleOnly = self.saleSwitch.isOn
            self.update()
        }, for: .valueChanged)
        newSwitch.accessibilityIdentifier = "SHP-06-new"
        newSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.draft.newOnly = self.newSwitch.isOn
            self.update()
        }, for: .valueChanged)
        let nearby = UISwitch()
        nearby.isEnabled = false
        nearby.accessibilityIdentifier = "SHP-06-nearby"
        let nearbyText = UIStackView([
            UKLabel("In stock near me", style: .bodyLarge),
            UKLabel("Not available yet", style: .bodySmall, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        nearbyText.alpha = 0.5
        return UIStackView([
            switchRow(UKLabel("On sale only", style: .bodyLarge), saleSwitch),
            UKShopLine(),
            switchRow(UKLabel("New in only", style: .bodyLarge), newSwitch),
            UKShopLine(),
            switchRow(nearbyText, nearby),
        ], spacing: 0)
    }

    private func switchRow(_ text: UIView, _ toggle: UISwitch) -> UIView {
        toggle.onTintColor = UKTheme.accent
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        // The row reads as one: its text names the switch.
        let labels = (text as? UILabel).map { [$0] } ?? text.subviews.compactMap { $0 as? UILabel }
        toggle.accessibilityLabel = labels.compactMap(\.text).joined(separator: ", ")
        text.isAccessibilityElement = false
        text.accessibilityElementsHidden = true
        let row = UIStackView([text, toggle], axis: .horizontal, spacing: 12, alignment: .center)
        return UKPaddingView(row, insets: NSDirectionalEdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
    }

    // MARK: State

    private func update() {
        priceLabel.text = draft.priceLabel
        if slider.range != draft.price { slider.setRange(draft.price) }
        for (size, chip) in sizeChips {
            chip.isOn = draft.sizes.contains(size)
        }
        for (group, swatch) in swatches {
            swatch.isOn = draft.colors.contains(group)
        }
        if saleSwitch.isOn != draft.onSaleOnly { saleSwitch.setOn(draft.onSaleOnly, animated: true) }
        if newSwitch.isOn != draft.newOnly { newSwitch.setOn(draft.newOnly, animated: true) }
        navigationItem.rightBarButtonItem?.title = "Show \(matchCount)"
    }
}

/// A colour to filter by: a round swatch with its name below, ticked when it is on.
private final class UKShopSwatch: UKPressableControl {
    var isOn = false {
        didSet { update() }
    }

    private let group: ColorGroup
    private let ring = UIView()
    private let fill = UIView()
    private let check = UIImageView(image: UIImage(systemName: "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)))

    init(_ group: ColorGroup, action: @escaping () -> Void) {
        self.group = group
        super.init(frame: .zero)
        ring.isUserInteractionEnabled = false
        ring.layer.cornerRadius = 22
        ring.translatesAutoresizingMaskIntoConstraints = false
        fill.backgroundColor = UIColor(hex: group.hex)
        fill.layer.cornerRadius = 18
        ring.addSubview(fill)
        fill.pin(to: ring, insets: NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
        check.tintColor = group.needsDarkCheck ? UIColor(hex: 0x1B1B1B) : .white
        ring.addSubview(check)
        check.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            ring.widthAnchor.constraint(equalToConstant: 44),
            ring.heightAnchor.constraint(equalToConstant: 44),
            check.centerXAnchor.constraint(equalTo: ring.centerXAnchor),
            check.centerYAnchor.constraint(equalTo: ring.centerYAnchor),
        ])
        let name = UKLabel(group.label, style: .labelSmall, lines: 1)
        let stack = UIStackView([ring, name], spacing: 4, alignment: .center)
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.pin(to: self)
        isAccessibilityElement = true
        accessibilityLabel = group.label
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        UKShopStyle.onThemeChange(of: self) { [weak self] _ in self?.update() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        ring.layer.borderWidth = isOn ? 2 : 1
        ring.layer.borderColor = (isOn ? UKTheme.primary : UKTheme.outlineVariant).resolvedColor(with: traitCollection).cgColor
        check.isHidden = !isOn
        accessibilityTraits = isOn ? [.button, .selected] : .button
    }
}
