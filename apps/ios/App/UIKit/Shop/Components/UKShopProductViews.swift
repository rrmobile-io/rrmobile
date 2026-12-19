import Kingfisher
import UIKit

// The parts the screens of the UIKit shop share: network pictures, prices and ratings, the
// wishlist heart, the bag button, section titles, the wordmark and a few layout helpers.

/// A network picture, loaded with Kingfisher into an image view (catalog row GFX-03). The product
/// renders have transparent backgrounds, so they sit on a soft backdrop that also shows while the
/// picture loads or when it fails.
///
/// The recorder never reads pixels. The image view tells it the address the picture came from,
/// as the Android app does.
final class UKShopImageBox: UIView {
    let imageView = UIImageView()
    private var insets: [NSLayoutConstraint] = []

    init(padding: CGFloat = 12) {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        insets = [
            imageView.topAnchor.constraint(equalTo: topAnchor, constant: padding),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -padding),
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: padding),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -padding),
        ]
        NSLayoutConstraint.activate(insets)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = UKTheme.surfaceContainerHigh
        clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
        imageView.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
    }

    var url: URL? {
        didSet {
            guard url != oldValue else { return }
            UKShopImages.load(url, into: imageView)
        }
    }
}

/// Loads network pictures for the UIKit shop, as `ShopImage` does for SwiftUI.
enum UKShopImages {
    static func load(_ url: URL?, into imageView: UIImageView) {
        imageView.recordingImageURL(url)
        imageView.kf.setImage(with: url, options: [.transition(.fade(0.2))])
    }
}

/// A round network picture with no padding, for avatars and category chips.
final class UKShopAvatar: UIImageView {
    init(url: URL, size: CGFloat) {
        super.init(frame: .zero)
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = UKTheme.surfaceContainerHighest
        layer.cornerRadius = size / 2
        isAccessibilityElement = false
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: size),
            heightAnchor.constraint(equalToConstant: size),
        ])
        UKShopImages.load(url, into: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The price, and the old price struck through when the product is on sale.
final class UKShopPriceView: UIStackView {
    private let price: UKLabel
    private let old = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant, lines: 1)

    init(large: Bool = false) {
        price = UKLabel(style: large ? .headlineSmall : .titleSmall, lines: 1)
        super.init(frame: .zero)
        axis = .horizontal
        spacing = 6
        alignment = .lastBaseline
        addArrangedSubview(price)
        addArrangedSubview(old)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        addArrangedSubview(filler)
    }

    required init(coder: NSCoder) {
        price = UKLabel(style: .titleSmall, lines: 1)
        super.init(coder: coder)
        axis = .horizontal
        spacing = 6
        alignment = .lastBaseline
        addArrangedSubview(price)
        addArrangedSubview(old)
        let filler = UIView()
        filler.setContentHuggingPriority(.init(1), for: .horizontal)
        addArrangedSubview(filler)
    }

    func show(_ product: Product) {
        price.text = formatPrice(product.price)
        price.textColor = product.onSale ? UKTheme.accent : UKTheme.onSurface
        if let oldPrice = product.oldPrice {
            old.attributedText = NSAttributedString(string: formatPrice(oldPrice), attributes: [.strikethroughStyle: NSUnderlineStyle.single.rawValue])
            old.accessibilityLabel = "Was \(formatPrice(oldPrice))"
            old.isHidden = false
        } else {
            old.isHidden = true
        }
    }
}

/// A star and the average rating, such as "4.6 (128)".
final class UKShopRatingView: UIStackView {
    private let text = UKLabel(style: .labelMedium, color: UKTheme.onSurfaceVariant, lines: 1)

    init() {
        super.init(frame: .zero)
        setUp()
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        axis = .horizontal
        spacing = 3
        alignment = .center
        let star = UIImageView(image: UIImage(systemName: "star.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11)))
        star.tintColor = UKTheme.accent
        addArrangedSubview(star)
        addArrangedSubview(text)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        text.setContentCompressionResistancePriority(.required, for: .horizontal)
        isAccessibilityElement = true
    }

    func show(rating: Double, count: Int) {
        text.text = String(format: "%.1f", rating) + " (\(count))"
        accessibilityLabel = "Rated \(String(format: "%.1f", rating)) by \(count) people"
    }
}

/// A small label in a box, such as "New" or "Sale".
final class UKShopTag: UIView {
    private let label = UKLabel(style: .labelSmall, lines: 1)

    init(_ text: String = "", accent: Bool = false) {
        super.init(frame: .zero)
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 6))
        UKShopStyle.round(self, Radius.extraSmall)
        set(text, accent: accent)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func set(_ text: String, accent: Bool) {
        label.text = text.uppercased()
        label.textColor = accent ? UKTheme.onAccent : UKTheme.onPrimary
        backgroundColor = accent ? UKTheme.accent : UKTheme.primary
    }
}

/// The "New" and "Sale" tags of a product, side by side.
final class UKShopTagsView: UIStackView {
    private let new = UKShopTag("New")
    private let sale = UKShopTag("Sale", accent: true)

    init() {
        super.init(frame: .zero)
        setUp()
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        axis = .horizontal
        spacing = 4
        alignment = .center
        addArrangedSubview(new)
        addArrangedSubview(sale)
        isUserInteractionEnabled = false
    }

    func show(_ product: Product) {
        new.isHidden = !product.isNew
        sale.isHidden = !product.onSale
        isHidden = !product.isNew && !product.onSale
    }
}

/// The wishlist heart: a button that shows whether the product is saved (catalog row BTN-03).
/// It follows the shop's wishlist, so every heart of one product agrees.
final class UKShopFavoriteButton: UIButton {
    private var shop: ShopState?
    private var number = 0
    private var observer: UKObserver?
    private var saved: Bool?

    init() {
        super.init(frame: .zero)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        configuration = .plain()
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 44),
            heightAnchor.constraint(equalToConstant: 44),
        ])
        addAction(UIAction { [weak self] _ in
            guard let self, let shop = self.shop else { return }
            shop.toggleFavorite(self.number)
        }, for: .primaryActionTriggered)
    }

    /// Shows product `number` of `shop`, with the identifier `id`.
    func show(_ number: Int, in shop: ShopState, id: String) {
        self.shop = shop
        self.number = number
        accessibilityIdentifier = id
        saved = nil
        observer?.cancel()
        observer = UKObserver { [weak self, weak shop] in
            guard let self, let shop else { return }
            self.update(saved: shop.isFavorite(number))
        }
    }

    private func update(saved now: Bool) {
        let changed = saved != nil && saved != now
        saved = now
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: now ? "heart.fill" : "heart", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .medium))
        configuration.baseForegroundColor = now ? UKTheme.accent : UKTheme.onSurface
        self.configuration = configuration
        accessibilityLabel = now ? "Remove from wishlist" : "Add to wishlist"
        accessibilityTraits = now ? [.button, .selected] : [.button]
        if changed, !UIAccessibility.isReduceMotionEnabled {
            imageView?.addSymbolEffect(.bounce)
        }
    }
}

/// The bag button of a navigation bar: the bag icon with the number of things in it
/// (catalog row SRF-07). A tap shows the bag tab.
final class UKShopBagButton: UIButton {
    private let badge = UIView()
    private let count = UILabel()
    private var observer: UKObserver?

    init(shop: ShopState, id: String, action: @escaping () -> Void) {
        super.init(frame: CGRect(x: 0, y: 0, width: 36, height: 36))
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "bag")
        configuration.baseForegroundColor = UKTheme.primary
        configuration.contentInsets = .zero
        self.configuration = configuration
        accessibilityIdentifier = id
        count.font = .systemFont(ofSize: 10, weight: .bold)
        count.textColor = UKTheme.onAccent
        count.textAlignment = .center
        badge.backgroundColor = UKTheme.accent
        badge.layer.cornerRadius = 8
        badge.isUserInteractionEnabled = false
        badge.addSubview(count)
        count.pin(to: badge, insets: NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
        addSubview(badge)
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 36),
            heightAnchor.constraint(equalToConstant: 36),
            badge.heightAnchor.constraint(equalToConstant: 16),
            badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 16),
            badge.centerXAnchor.constraint(equalTo: centerXAnchor, constant: 9),
            badge.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -8),
        ])
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        observer = UKObserver { [weak self, weak shop] in
            guard let self, let shop else { return }
            let number = shop.bagCount
            self.count.text = "\(number)"
            self.badge.isHidden = number == 0
            self.accessibilityLabel = "Bag, \(number) items"
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The button as an item of a navigation bar.
    var item: UIBarButtonItem {
        UIBarButtonItem(customView: self)
    }
}

/// A section title with a "See all" link beside it.
final class UKShopSectionHeader: UIView {
    let titleLabel: UKLabel

    init(_ title: String, id: String, action: @escaping () -> Void) {
        titleLabel = UKLabel(title, style: .titleLarge)
        super.init(frame: .zero)
        let link = UKShopButton("See all", kind: .text, action: action)
        link.accessibilityIdentifier = id
        link.symbolName = "arrow.forward"
        link.symbolAfterTitle = true
        let row = UIStackView([titleLabel, link], axis: .horizontal, spacing: 8, alignment: .firstBaseline)
        link.setContentHuggingPriority(.required, for: .horizontal)
        link.setContentCompressionResistancePriority(.required, for: .horizontal)
        addSubview(row)
        row.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The shop's name, as it is written at the top of its screens: "SHOP" and an accent dot.
final class UKShopWordmark: UIView {
    init() {
        super.init(frame: .zero)
        let name = UKLabel("SHOP", style: .titleMedium, lines: 1)
        let dot = UIView()
        dot.backgroundColor = UKTheme.accent
        dot.layer.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),
        ])
        let row = UIStackView([name, dot], axis: .horizontal, spacing: 2, alignment: .center)
        addSubview(row)
        row.pin(to: self)
        isAccessibilityElement = true
        accessibilityLabel = "Shop"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A thin line, as a divider between parts of a screen.
final class UKShopLine: UIView {
    init(color: UIColor = UKTheme.outlineVariant) {
        super.init(frame: .zero)
        backgroundColor = color
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 1).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// Lays its views out in rows, as many as fit side by side, as `FlowLayout` does for SwiftUI.
/// Each view keeps the size it asks for. Rows run from the leading edge.
final class UKShopFlowView: UIView {
    private let spacing: CGFloat
    private let lineSpacing: CGFloat
    private var height: NSLayoutConstraint!
    private(set) var views: [UIView] = []

    init(spacing: CGFloat = 8, lineSpacing: CGFloat? = nil) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing ?? spacing
        super.init(frame: .zero)
        height = heightAnchor.constraint(equalToConstant: 0)
        height.priority = .defaultHigh
        height.isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func setViews(_ views: [UIView]) {
        self.views.forEach { $0.removeFromSuperview() }
        self.views = views
        views.forEach {
            $0.translatesAutoresizingMaskIntoConstraints = true
            addSubview($0)
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        guard width > 0 else { return }
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for view in views {
            var size = view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            size.width = min(ceil(size.width), width)
            size.height = ceil(size.height)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            let originX = rightToLeft ? width - x - size.width : x
            view.frame = CGRect(x: originX, y: y, width: size.width, height: size.height)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        let total = views.isEmpty ? 0 : y + rowHeight
        if abs(height.constant - total) > 0.5 {
            height.constant = total
        }
    }
}

/// A collection view that is as tall as its content and does not scroll up and down: a grid or a
/// row inside a screen that scrolls, as a `LazyVGrid` or a sideways `ScrollView` inside a
/// SwiftUI `ScrollView`. A sideways section still scrolls on its own.
final class UKShopSizedCollectionView: UICollectionView {
    override init(frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) {
        super.init(frame: frame, collectionViewLayout: layout)
        isScrollEnabled = false
        backgroundColor = .clear
        clipsToBounds = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var contentSize: CGSize {
        didSet {
            if abs(oldValue.height - contentSize.height) > 0.5 { invalidateIntrinsicContentSize() }
        }
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: max(contentSize.height, 1))
    }
}

/// Subtotal, discount, delivery and total, one under the other. `id` starts the identifiers.
final class UKShopTotalsView: UIView {
    private let subtotal = UKLabel(style: .bodyLarge, lines: 1)
    private let discountTitle = UKLabel(style: .bodyLarge, color: UKTheme.accent)
    private let discount = UKLabel(style: .bodyLarge, color: UKTheme.accent, lines: 1)
    private let delivery = UKLabel(style: .bodyLarge, lines: 1)
    private let total = UKLabel(style: .titleLarge, lines: 1)
    private var discountRow: UIView!

    init(id: String) {
        super.init(frame: .zero)
        accessibilityIdentifier = id
        total.accessibilityIdentifier = "\(id)-total"
        let subtotalRow = Self.row(UKLabel("Subtotal", style: .bodyLarge), subtotal)
        discountRow = Self.row(discountTitle, discount)
        discountRow.accessibilityIdentifier = "\(id)-discount"
        let deliveryRow = Self.row(UKLabel("Delivery", style: .bodyLarge), delivery)
        let totalRow = Self.row(UKLabel("Total", style: .bodyLarge), total)
        for label in [subtotal, discount, delivery, total] {
            label.font = UIFontMetrics(forTextStyle: label === total ? .title2 : .body)
                .scaledFont(for: .monospacedDigitSystemFont(ofSize: label.style.size, weight: label.style.uiWeight))
        }
        let stack = UIStackView([subtotalRow, discountRow, deliveryRow, UKShopLine(), totalRow], spacing: 8)
        addSubview(stack)
        stack.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private static func row(_ title: UILabel, _ value: UILabel) -> UIView {
        value.setContentCompressionResistancePriority(.required, for: .horizontal)
        value.setContentHuggingPriority(.required, for: .horizontal)
        return UIStackView([title, value], axis: .horizontal, spacing: 8, alignment: .firstBaseline)
    }

    func show(_ totals: Totals, discountLabel: String?) {
        subtotal.text = formatPrice(totals.subtotal)
        discountTitle.text = discountLabel.map { "Discount (\($0))" } ?? "Discount"
        discount.text = "−" + formatPrice(totals.discount)
        discountRow.isHidden = totals.discount == 0
        delivery.text = totals.delivery == 0 ? "Free" : formatPrice(totals.delivery)
        total.text = formatPrice(totals.total)
    }
}

/// A product color's swatch as a UIKit color.
extension ProductColor {
    var ukShopColor: UIColor { UIColor(hex: hex) }
}

/// A row that scrolls sideways inside a screen that scrolls down, such as the chips of a filter.
/// It starts at its leading edge, which is its right edge in a right-to-left layout: a
/// `UIScrollView` does not turn round by itself.
final class UKShopSidewaysScroll: UIScrollView {
    private var direction: UIUserInterfaceLayoutDirection?
    private var contentWidth: CGFloat = 0

    init(_ content: UIView, inset: CGFloat = 16, vertical: CGFloat = 0) {
        super.init(frame: .zero)
        showsHorizontalScrollIndicator = false
        alwaysBounceHorizontal = false
        addSubview(content)
        content.pin(to: contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: vertical, leading: inset, bottom: vertical, trailing: inset))
        content.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor, constant: -2 * vertical).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let now = effectiveUserInterfaceLayoutDirection
        guard now != direction || abs(contentSize.width - contentWidth) > 0.5, contentSize.width > 0 else { return }
        let first = direction == nil || now != direction
        direction = now
        contentWidth = contentSize.width
        // Only the first layout and a change of direction move the row; a row the user scrolled stays.
        if first {
            let end = max(contentSize.width - bounds.width, 0)
            contentOffset.x = now == .rightToLeft ? end : 0
        }
    }
}

/// A collection view cell that shows a view its screen keeps, such as a row of filter chips or a
/// toolbar. The view keeps its state when the collection view reloads around it.
final class UKShopHostCell: UICollectionViewCell {
    func host(_ view: UIView) {
        guard view.superview !== contentView else { return }
        contentView.subviews.forEach { $0.removeFromSuperview() }
        contentView.addSubview(view)
        view.pin(to: contentView)
    }
}

/// An empty state in a collection view cell, from UIKit's `UIContentUnavailableConfiguration`:
/// the counterpart of SwiftUI's `ContentUnavailableView`.
enum UKShopEmptyState {
    static func configuration(title: String, text: String, symbol: String? = nil, button: String, action: @escaping () -> Void) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        if let symbol { configuration.image = UIImage(systemName: symbol) }
        configuration.imageProperties.tintColor = UKTheme.onSurfaceVariant
        configuration.text = title
        configuration.textProperties.font = AppTextStyle.headlineSmall.uiFont
        configuration.textProperties.color = UKTheme.onSurface
        configuration.secondaryText = text
        configuration.secondaryTextProperties.font = AppTextStyle.bodyLarge.uiFont
        configuration.secondaryTextProperties.color = UKTheme.onSurfaceVariant
        var bordered = UIButton.Configuration.bordered()
        bordered.title = button
        bordered.baseForegroundColor = UKTheme.primary
        configuration.button = bordered
        configuration.buttonProperties.primaryAction = UIAction { _ in action() }
        return configuration
    }
}
