import UIKit

// Rows OVL-04, OVL-05 and OVL-U03: menus. A menu is drawn by UIKit in a window container of
// its own, over the screen; the view it belongs to only says what is in it.

extension UKOverlaysSectionController {
    // MARK: - OVL-04

    /// A button's menu with icons, a titled section, a divider, a submenu and a destructive
    /// item; a context menu with a preview of the row's own, and one that lifts the view itself.
    func menusRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-04", title: "Menu, contextMenu")
        let readout = UKReadout("last action: none")
        let act: (String) -> Void = { readout.text = "last action: \($0)" }
        func item(_ title: String, _ symbol: String, destructive: Bool = false) -> UIAction {
            UIAction(title: title, image: UIImage(systemName: symbol), attributes: destructive ? .destructive : []) { _ in act(title) }
        }

        row.caption("UIButton's menu: icons, a section with a title, a divider, a submenu and a destructive item")
        var configuration = UIButton.Configuration.bordered()
        configuration.title = "Item actions"
        configuration.image = UIImage(systemName: "ellipsis.circle")
        configuration.imagePadding = 6
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = "OVL-04-menu"
        button.showsMenuAsPrimaryAction = true
        button.menu = UIMenu(children: [
            item("Share", "square.and.arrow.up"),
            item("Save for later", "heart"),
            UIMenu(title: "Move to", options: .displayInline, children: [
                item("Wish list", "list.star"),
                item("Gift list", "gift"),
            ]),
            UIMenu(options: .displayInline, children: [
                UIMenu(title: "More", image: UIImage(systemName: "ellipsis"), children: [
                    item("Report a problem", "exclamationmark.bubble"),
                    item("Copy the link", "link"),
                ]),
                item("Remove", "trash", destructive: true),
            ]),
        ])
        row.add(button)

        row.caption("UIContextMenuInteraction with a preview: touch and hold the card")
        let product = ShopData.products[6]
        let photo = UKOVLRemoteImageView(DemoImages.product(7), contentMode: .scaleAspectFit)
        photo.layer.cornerRadius = Radius.small
        photo.layer.cornerCurve = .continuous
        photo.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([photo.widthAnchor.constraint(equalToConstant: 56), photo.heightAnchor.constraint(equalToConstant: 56)])
        let texts = UIStackView([UKLabel(product.name, style: .titleSmall), UKLabel(product.brand, style: .bodySmall, color: UKTheme.onSurfaceVariant)], spacing: 2)
        let card = UKOVLContextCard(
            content: UIStackView([photo, texts], axis: .horizontal, spacing: 12, alignment: .center),
            menu: UIMenu(children: [
                item("Open", "arrow.up.forward.square"),
                item("Save for later", "heart"),
                item("Remove", "trash", destructive: true),
            ]),
            preview: {
                let preview = UIViewController()
                let image = UKOVLRemoteImageView(DemoImages.product(7), contentMode: .scaleAspectFit)
                preview.view = image
                preview.view.accessibilityIdentifier = "OVL-04-preview"
                preview.preferredContentSize = CGSize(width: 260, height: 320)
                return preview
            }
        )
        card.accessibilityIdentifier = "OVL-04-context"
        row.add(card, fullWidth: true)

        row.caption("UIContextMenuInteraction with no preview of its own: the view itself is lifted")
        let chip = UKOVLContextCard(
            content: UKLabel("Order RR-10482", style: .labelLarge),
            menu: UIMenu(children: [
                item("Track the parcel", "shippingbox"),
                item("Copy the order number", "doc.on.doc"),
            ]),
            preview: nil
        )
        chip.accessibilityIdentifier = "OVL-04-context-plain"
        row.add(chip)
        row.add(readout)
        return row
    }

    // MARK: - OVL-05

    /// Items with a state: toggles that keep the menu open, a single choice, subtitles,
    /// a destructive and a disabled item, and items the menu loads after it opens.
    func menuStateRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-05", title: "State inside a menu", note: "The menu draws a check mark beside what is on and what is picked.")
        let readout = UKReadout()
        var onSale = false
        var inStock = true
        var sort = "Newest"
        let sorts = [("Newest", "Added in the last week first"), ("Price", "Lowest first"), ("Rating", "Best rated first")]

        var configuration = UIButton.Configuration.bordered()
        configuration.title = "Filter and sort"
        configuration.image = UIImage(systemName: "line.3.horizontal.decrease.circle")
        configuration.imagePadding = 6
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = "OVL-05-menu"
        button.showsMenuAsPrimaryAction = true

        func show() {
            readout.text = "on sale: \(onSale ? "yes" : "no") · in stock: \(inStock ? "yes" : "no") · sort: \(sort)"
        }
        func makeMenu() -> UIMenu {
            let toggles = UIMenu(title: "Show", options: .displayInline, children: [
                UIAction(title: "On sale", image: UIImage(systemName: "tag"), attributes: .keepsMenuPresented, state: onSale ? .on : .off) { [weak button] _ in
                    onSale.toggle()
                    show()
                    button?.menu = makeMenu()
                },
                UIAction(title: "In stock", image: UIImage(systemName: "shippingbox"), attributes: .keepsMenuPresented, state: inStock ? .on : .off) { [weak button] _ in
                    inStock.toggle()
                    show()
                    button?.menu = makeMenu()
                },
            ])
            let picker = UIMenu(title: "Sort by", options: [.displayInline, .singleSelection], children: sorts.map { name, subtitle in
                UIAction(title: name, subtitle: subtitle, state: sort == name ? .on : .off) { [weak button] _ in
                    sort = name
                    show()
                    button?.menu = makeMenu()
                }
            })
            let late = UIDeferredMenuElement.uncached { completion in
                // Loaded after the menu opens, as a menu that asks a server would.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    completion([
                        UIAction(title: "Recently viewed: Wool coat", image: UIImage(systemName: "clock")) { _ in },
                        UIAction(title: "Recently viewed: Leather boots", image: UIImage(systemName: "clock")) { _ in },
                    ])
                }
            }
            let others = UIMenu(options: .displayInline, children: [
                UIAction(title: "Save these filters", subtitle: "Needs an account", image: UIImage(systemName: "bookmark"), attributes: .disabled) { _ in },
                UIAction(title: "Clear the filters", image: UIImage(systemName: "xmark.circle"), attributes: .destructive) { [weak button] _ in
                    onSale = false
                    inStock = false
                    sort = "Newest"
                    show()
                    button?.menu = makeMenu()
                },
            ])
            return UIMenu(children: [toggles, picker, UIMenu(title: "Loaded late", options: .displayInline, children: [late]), others])
        }
        button.menu = makeMenu()
        show()
        row.add(button)
        row.add(readout)
        return row
    }

    // MARK: - OVL-U03

    /// `UIEditMenuInteraction` on a view that is not text: a long press shows Copy, Paste and
    /// an action of the row's own. Copy and Paste reach the view through the responder chain.
    func editMenuRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-U03",
            title: "The edit menu",
            note: "Touch and hold the code. The menu is the one text views show, here on a view of the row's own."
        )
        let readout = UKReadout("last action: none")
        let code = UKOVLEditMenuView(code: "RR-SAVE20") { readout.text = "last action: \($0)" }
        code.accessibilityIdentifier = "OVL-U03-code"
        row.add(code)
        row.add(readout)
        return row
    }
}

// MARK: - OVL-04

/// A box with a context menu. With a preview controller the menu shows that controller;
/// without one, UIKit lifts the box itself.
final class UKOVLContextCard: UIView, UIContextMenuInteractionDelegate {
    private let menu: UIMenu
    private let preview: (() -> UIViewController)?

    init(content: UIView, menu: UIMenu, preview: (() -> UIViewController)?) {
        self.menu = menu
        self.preview = preview
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainer
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
        addSubview(content)
        content.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        addInteraction(UIContextMenuInteraction(delegate: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
        let menu = menu
        return UIContextMenuConfiguration(identifier: nil, previewProvider: preview.map { make in { make() } }) { _ in menu }
    }

    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configuration: UIContextMenuConfiguration, highlightPreviewForItemWithIdentifier identifier: any NSCopying) -> UITargetedPreview? {
        let parameters = UIPreviewParameters()
        parameters.visiblePath = UIBezierPath(roundedRect: bounds, cornerRadius: Radius.medium)
        return UITargetedPreview(view: self, parameters: parameters)
    }
}

// MARK: - OVL-U03

/// A promo code that is not text: it becomes first responder on a long press and shows the
/// edit menu, whose Copy and Paste it answers itself. Paste only asks whether the pasteboard
/// holds text, so the system never asks to read it.
final class UKOVLEditMenuView: UIView, UIEditMenuInteractionDelegate {
    private let code: String
    private let report: (String) -> Void
    private lazy var interaction = UIEditMenuInteraction(delegate: self)

    init(code: String, report: @escaping (String) -> Void) {
        self.code = code
        self.report = report
        super.init(frame: .zero)
        backgroundColor = UKTheme.accentContainer
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        let icon = UIImageView(image: UIImage(systemName: "ticket"))
        icon.tintColor = UKTheme.onAccentContainer
        let label = UKLabel(code, style: .titleMedium, color: UKTheme.onAccentContainer)
        let stack = UIStackView([icon, label], axis: .horizontal, spacing: 8, alignment: .center)
        addSubview(stack)
        stack.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
        addInteraction(interaction)
        addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(pressed(_:))))
        isAccessibilityElement = true
        accessibilityLabel = "Promo code \(code)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func pressed(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began else { return }
        becomeFirstResponder()
        let location = recognizer.location(in: self)
        interaction.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: location))
    }

    override var canBecomeFirstResponder: Bool { true }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        action == #selector(copy(_:)) || action == #selector(paste(_:))
    }

    override func copy(_ sender: Any?) {
        UIPasteboard.general.string = code
        report("Copy, \(code)")
    }

    override func paste(_ sender: Any?) {
        report(UIPasteboard.general.hasStrings ? "Paste, the pasteboard holds text" : "Paste, the pasteboard holds no text")
    }

    func editMenuInteraction(_ interaction: UIEditMenuInteraction, menuFor configuration: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? {
        let apply = UIAction(title: "Apply the code", image: UIImage(systemName: "checkmark.seal")) { [weak self] _ in
            self?.report("Apply the code")
        }
        return UIMenu(children: suggestedActions + [apply])
    }
}
