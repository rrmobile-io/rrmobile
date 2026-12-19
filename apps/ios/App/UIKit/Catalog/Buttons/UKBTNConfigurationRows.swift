import UIKit

// Rows BTN-01 to BTN-10 of the Buttons section: buttons drawn by a configuration, icon-only
// buttons, buttons that stay selected, menus on buttons, and the segmented control.

extension UKButtonsSectionController {
    // MARK: - BTN-01

    /// Every configuration of `UIButton.Configuration`, the button's roles, sizes, corners,
    /// subtitle, image placements, activity indicator, disabled state and tint.
    func configurationsRow() -> UKElementRow {
        let row = UKElementRow(id: "BTN-01", title: "Button and buttonStyle")
        let taps = UKBTNCount()
        let readout = UKReadout("taps: 0")
        let tap = { [weak readout] in
            taps.value += 1
            readout?.text = "taps: \(taps.value)"
        }
        row.caption("UIButton.Configuration")
        let styles: [(String, UIButton.Configuration, String)] = [
            ("Plain", .plain(), "plain"), ("Gray", .gray(), "gray"), ("Tinted", .tinted(), "tinted"),
            ("Filled", .filled(), "filled"), ("Bordered", .bordered(), "bordered"),
            ("Bordered tinted", .borderedTinted(), "bordered-tinted"), ("Prominent", .borderedProminent(), "prominent"),
            ("Borderless", .borderless(), "borderless"),
        ]
        row.add(UKBTNFlow(styles.map { title, configuration, id in
            UKBTNStyles.button(title, configuration, id: "BTN-01-\(id)", action: tap)
        }), fullWidth: true)
        row.add(readout)
        row.caption("Glass, prominent glass, clear glass and prominent clear glass")
        if #available(iOS 26, *) {
            let glass: [(String, UIButton.Configuration, String)] = [
                ("Glass", .glass(), "glass"), ("Glass prominent", .prominentGlass(), "glass-prominent"),
                ("Clear glass", .clearGlass(), "clear-glass"), ("Clear prominent", .prominentClearGlass(), "clear-glass-prominent"),
            ]
            row.add(UKBTNFlow(glass.map { title, configuration, id in
                UKBTNStyles.button(title, configuration, id: "BTN-01-\(id)", action: tap)
            }), fullWidth: true)
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }
        row.caption("role, with the bordered configuration")
        let roles: [(String, UIButton.Role)] = [("Normal", .normal), ("Primary", .primary), ("Cancel", .cancel), ("Destructive", .destructive)]
        row.add(UKBTNFlow(roles.map { title, role in
            let button = UKBTNStyles.button(title, .bordered(), id: "BTN-01-role-\(title.lowercased())", action: tap)
            button.role = role
            return button
        }), fullWidth: true)
        row.caption("buttonSize")
        let sizes: [(String, UIButton.Configuration.Size)] = [("mini", .mini), ("small", .small), ("medium", .medium), ("large", .large)]
        row.add(UKBTNFlow(sizes.map { title, size in
            var configuration = UIButton.Configuration.bordered()
            configuration.buttonSize = size
            return UKBTNStyles.button(title, configuration, action: tap)
        }), fullWidth: true)
        row.caption("cornerStyle")
        let corners: [(String, UIButton.Configuration.CornerStyle)] = [
            ("fixed", .fixed), ("dynamic", .dynamic), ("small", .small), ("medium", .medium), ("large", .large), ("capsule", .capsule),
        ]
        row.add(UKBTNFlow(corners.map { title, corner in
            var configuration = UIButton.Configuration.filled()
            configuration.cornerStyle = corner
            return UKBTNStyles.button(title, configuration, action: tap)
        } + [{
            var configuration = UIButton.Configuration.filled()
            configuration.cornerStyle = .capsule
            let button = UKBTNStyles.button(nil, configuration, symbol: "plus", action: tap)
            button.accessibilityLabel = "Add"
            return button
        }()]), fullWidth: true)
        row.caption("A subtitle")
        var subtitled = UIButton.Configuration.filled()
        subtitled.subtitle = "Ships in 2 days"
        subtitled.titleAlignment = .leading
        row.add(UKBTNStyles.button("Add to bag", subtitled, symbol: "bag", id: "BTN-01-subtitle", action: tap))
        row.caption("imagePlacement: leading, trailing, top, bottom")
        let placements: [(String, NSDirectionalRectEdge)] = [("Leading", .leading), ("Trailing", .trailing), ("Top", .top), ("Bottom", .bottom)]
        row.add(UKBTNFlow(placements.map { title, edge in
            var configuration = UIButton.Configuration.bordered()
            configuration.imagePlacement = edge
            configuration.imagePadding = 6
            return UKBTNStyles.button(title, configuration, symbol: "square.and.arrow.up", action: tap)
        }), fullWidth: true)
        row.caption("showsActivityIndicator: for two seconds after a tap")
        var ordering = UIButton.Configuration.filled()
        ordering.imagePadding = 8
        let order = UKBTNStyles.button("Place order", ordering, id: "BTN-01-activity") {}
        order.addAction(UIAction { [weak order] _ in
            guard let order, order.configuration?.showsActivityIndicator == false else { return }
            order.configuration?.showsActivityIndicator = true
            order.configuration?.title = "Placing the order"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak order] in
                order?.configuration?.showsActivityIndicator = false
                order?.configuration?.title = "Place order"
            }
        }, for: .primaryActionTriggered)
        row.add(order)
        row.caption("Disabled")
        let disabled = [("Filled", UIButton.Configuration.filled()), ("Bordered", .bordered()), ("Plain", .plain())].map { title, configuration in
            let button = UKBTNStyles.button(title, configuration) {}
            button.isEnabled = false
            return button
        }
        row.add(UKBTNFlow(disabled), fullWidth: true)
        row.caption("tintColor: the accent")
        let tinted = [("Filled", UIButton.Configuration.filled()), ("Bordered", .bordered()), ("Plain", .plain())].map { title, configuration in
            let button = UKBTNStyles.button(title, configuration, action: tap)
            button.tintColor = UKTheme.accent
            return button
        }
        row.add(UKBTNFlow(tinted), fullWidth: true)
        return row
    }

    // MARK: - BTN-02

    /// Buttons that show only a symbol. The text is not drawn: it is the accessibility label.
    func iconOnlyRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-02",
            title: "Icon-only buttons",
            note: "Each button sets an accessibility label: the text is not drawn, but a screen reader says it."
        )
        let readout = UKReadout("last tapped: none")
        func icon(_ title: String, _ symbol: String, _ configuration: UIButton.Configuration, tint: UIColor? = nil, wide: Bool = false) -> UIButton {
            var configuration = configuration
            configuration.cornerStyle = .capsule
            if wide { configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20) }
            let button = UKBTNStyles.button(nil, configuration, symbol: symbol, id: "BTN-02-\(title.lowercased())") { [weak readout] in
                readout?.text = "last tapped: \(title)"
            }
            button.accessibilityLabel = title
            if let tint { button.tintColor = tint }
            return button
        }
        row.caption("In a circle")
        row.add(UIStackView([
            icon("Favorite", "heart", .bordered()),
            icon("Share", "square.and.arrow.up", .filled()),
            icon("Delete", "trash", .bordered(), tint: UKTheme.error),
        ], axis: .horizontal, spacing: 12))
        row.caption("In a capsule")
        row.add(UIStackView([
            icon("Previous", "chevron.backward", .bordered(), wide: true),
            icon("Next", "chevron.forward", .bordered(), wide: true),
        ], axis: .horizontal, spacing: 12))
        row.caption("With no border")
        row.add(UIStackView([icon("Edit", "pencil", .plain()), icon("More", "ellipsis", .plain())], axis: .horizontal, spacing: 20))
        row.add(readout)
        return row
    }

    // MARK: - BTN-03

    /// Buttons that stay selected after a tap, drawn selected by their configuration.
    func toggleButtonsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-03",
            title: "Toggle as a button",
            note: "changesSelectionAsPrimaryAction: each tap flips isSelected, and the configuration draws the selected state."
        )
        let readout = UKReadout()
        var toggles: [UIButton] = []
        func toggle(_ title: String, symbol: String, configuration: UIButton.Configuration, selected: Bool, id: String) -> UIButton {
            let button = UKBTNStyles.button(title, configuration, symbol: symbol, id: id) {}
            button.changesSelectionAsPrimaryAction = true
            button.isSelected = selected
            button.accessibilityLabel = title
            toggles.append(button)
            return button
        }
        row.caption("The plain configuration, one on and one off")
        row.add(UIStackView([
            toggle("Bold", symbol: "bold", configuration: .plain(), selected: true, id: "BTN-03-bold"),
            toggle("Italic", symbol: "italic", configuration: .plain(), selected: false, id: "BTN-03-italic"),
        ], axis: .horizontal, spacing: 8))
        row.caption("The gray configuration, one on and one off")
        row.add(UIStackView([
            toggle("Underline", symbol: "underline", configuration: .gray(), selected: true, id: "BTN-03-underline"),
            toggle("Strikethrough", symbol: "strikethrough", configuration: .gray(), selected: false, id: "BTN-03-strikethrough"),
        ], axis: .horizontal, spacing: 8))
        row.caption("Icon only, tinted: configurationUpdateHandler swaps the symbol")
        var heart = UIButton.Configuration.tinted()
        heart.cornerStyle = .capsule
        let saved = toggle("Saved", symbol: "heart", configuration: heart, selected: false, id: "BTN-03-saved")
        saved.configuration?.title = nil
        saved.tintColor = UKTheme.accent
        saved.configurationUpdateHandler = { button in
            button.configuration?.image = UIImage(systemName: button.isSelected ? "heart.fill" : "heart")
        }
        row.add(saved)
        row.caption("Disabled, on and off")
        let disabled = [("On", true), ("Off", false)].map { title, selected in
            let button = UKBTNStyles.button(title, .gray()) {}
            button.changesSelectionAsPrimaryAction = true
            button.isSelected = selected
            button.isEnabled = false
            return button
        }
        row.add(UIStackView(disabled, axis: .horizontal, spacing: 8))
        let weakToggles = toggles.map(UKBTNWeak.init)
        let report = { [weak readout] in
            let on = weakToggles.compactMap(\.button).filter(\.isSelected).compactMap(\.accessibilityLabel)
            readout?.text = "selected: \(on.isEmpty ? "none" : on.joined(separator: ", "))"
        }
        for button in toggles {
            button.addAction(UIAction { _ in report() }, for: .primaryActionTriggered)
        }
        report()
        row.add(readout)
        return row
    }

    // MARK: - BTN-08

    /// Menus whose first part is a row of buttons: small icons, medium icons with titles, and a
    /// palette of colors.
    func controlGroupRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-08",
            title: "ControlGroup",
            note: "UIKit has no control group outside a menu. A menu's preferredElementSize puts its first actions in a row at the top."
        )
        let readout = UKReadout("last action: none")
        func edits() -> [UIAction] {
            [("Cut", "scissors"), ("Copy", "doc.on.doc"), ("Paste", "doc.on.clipboard")].map { title, symbol in
                UIAction(title: title, image: UIImage(systemName: symbol)) { [weak readout] _ in readout?.text = "last action: \(title)" }
            }
        }
        func menuButton(_ title: String, id: String, group: UIMenu) -> UIButton {
            let selectAll = UIAction(title: "Select all", image: UIImage(systemName: "checklist")) { [weak readout] _ in
                readout?.text = "last action: Select all"
            }
            let button = UKBTNStyles.button(title, .bordered(), id: id) {}
            button.menu = UIMenu(children: [group, selectAll])
            button.showsMenuAsPrimaryAction = true
            return button
        }
        row.caption("preferredElementSize small: icons only")
        let small = UIMenu(options: .displayInline, children: edits())
        small.preferredElementSize = .small
        row.add(menuButton("Small elements", id: "BTN-08-small", group: small))
        row.caption("preferredElementSize medium: icons with their titles")
        let medium = UIMenu(options: .displayInline, children: edits())
        medium.preferredElementSize = .medium
        row.add(menuButton("Medium elements", id: "BTN-08-medium", group: medium))
        row.caption("displayAsPalette: a palette inside a menu")
        let colors: [(String, UIColor)] = [("Red", .systemRed), ("Orange", .systemOrange), ("Green", .systemGreen), ("Blue", .systemBlue)]
        let palette = UIMenu(title: "Mark with a color", options: [.displayInline, .displayAsPalette], children: colors.map { name, color in
            UIAction(title: name, image: UIImage(systemName: "circle.fill")?.withTintColor(color, renderingMode: .alwaysOriginal)) { [weak readout] _ in
                readout?.text = "last action: \(name)"
            }
        })
        row.add(menuButton("Open the menu", id: "BTN-08-menu", group: palette))
        row.add(readout)
        return row
    }

    // MARK: - BTN-09

    /// A button whose tap runs an action and whose long press opens a menu, a button that opens
    /// its menu on a tap, and a pop-up button that shows its choice.
    func menuButtonsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-09",
            title: "Menu with a primary action",
            note: "A tap runs the action. A long press opens the menu."
        )
        let primary = UKReadout("primary action: 0 times")
        let chosen = UKReadout("chosen from the menu: none")
        let count = UKBTNCount()
        func choice(_ title: String, symbol: String? = nil) -> UIAction {
            UIAction(title: title, image: symbol.map { UIImage(systemName: $0) } ?? nil) { [weak chosen] _ in
                chosen?.text = "chosen from the menu: \(title)"
            }
        }
        let add = UKBTNStyles.button("Add to bag", .filled(), symbol: "bag", id: "BTN-09-menu") { [weak primary] in
            count.value += 1
            primary?.text = "primary action: \(count.value) times"
        }
        add.configuration?.imagePadding = 6
        add.menu = UIMenu(children: [
            choice("Add 1 to the bag", symbol: "plus"),
            choice("Add 2 to the bag", symbol: "plus.square.on.square"),
            UIMenu(options: .displayInline, children: [choice("Save for later", symbol: "heart")]),
        ])
        row.add(add)
        row.add(primary)
        row.add(chosen)
        row.caption("showsMenuAsPrimaryAction: a menu with no primary action")
        let sort = UKBTNStyles.button("Sort by", .bordered(), id: "BTN-09-plain-menu") {}
        sort.menu = UIMenu(children: [choice("Newest"), choice("Price, low to high"), choice("Price, high to low")])
        sort.showsMenuAsPrimaryAction = true
        row.add(sort)
        row.caption("A pop-up button: changesSelectionAsPrimaryAction shows the choice in its title")
        let popUp = UIButton(configuration: .bordered())
        popUp.menu = UIMenu(children: ["Newest", "Price, low to high", "Price, high to low"].enumerated().map { index, title in
            let action = choice(title)
            action.state = index == 0 ? .on : .off
            return action
        })
        popUp.showsMenuAsPrimaryAction = true
        popUp.changesSelectionAsPrimaryAction = true
        popUp.accessibilityIdentifier = "BTN-09-popup"
        row.add(popUp)
        return row
    }

    // MARK: - BTN-10

    /// The segmented control with text and with symbols, sized by content, momentary, tinted,
    /// with a disabled segment, and disabled.
    func segmentedRow() -> UKElementRow {
        let row = UKElementRow(id: "BTN-10", title: "Picker with the segmented style")
        func segmented(_ items: [Any], selected: Int, id: String?, readout: UKReadout?, names: [String]? = nil) -> UISegmentedControl {
            let control = UISegmentedControl(items: items)
            control.selectedSegmentIndex = selected
            control.accessibilityIdentifier = id
            if let readout {
                let report = { [weak readout, weak control] (index: Int) in
                    guard let control else { return }
                    let name = names?[index] ?? control.titleForSegment(at: index) ?? ""
                    readout?.text = control.isMomentary ? "momentary: tapped \(name)" : "selected: \(name)"
                }
                if selected >= 0 { report(selected) }
                control.addAction(UIAction { [weak control] _ in
                    guard let control else { return }
                    report(control.selectedSegmentIndex)
                }, for: .valueChanged)
            }
            return control
        }
        row.caption("With text")
        let sizeReadout = UKReadout()
        row.add(segmented(["XS", "S", "M", "L", "XL"], selected: 2, id: "BTN-10-text", readout: sizeReadout), fullWidth: true)
        row.add(sizeReadout)
        row.caption("With symbols")
        let layouts = [("Grid", "square.grid.2x2"), ("List", "list.bullet"), ("Gallery", "rectangle.grid.1x2")]
        let images: [UIImage] = layouts.map { name, symbol in
            let image = UIImage(systemName: symbol) ?? UIImage()
            image.accessibilityLabel = name
            return image
        }
        let layoutReadout = UKReadout()
        row.add(segmented(images, selected: 0, id: "BTN-10-icons", readout: layoutReadout, names: layouts.map(\.0)), fullWidth: true)
        row.add(layoutReadout)
        row.caption("apportionsSegmentWidthsByContent off, then on")
        for apportions in [false, true] {
            let control = segmented(["All", "New arrivals", "Sale"], selected: 1, id: nil, readout: nil)
            control.apportionsSegmentWidthsByContent = apportions
            row.add(control, fullWidth: true)
        }
        row.caption("isMomentary: no segment stays selected")
        let momentaryReadout = UKReadout("momentary: nothing tapped")
        let momentary = segmented(["Previous", "Today", "Next"], selected: UISegmentedControl.noSegment, id: "BTN-10-momentary", readout: momentaryReadout)
        momentary.isMomentary = true
        row.add(momentary, fullWidth: true)
        row.add(momentaryReadout)
        row.caption("selectedSegmentTintColor: the accent")
        let tinted = segmented(["Women", "Men", "Kids"], selected: 0, id: "BTN-10-tinted", readout: nil)
        tinted.selectedSegmentTintColor = UKTheme.accent
        tinted.setTitleTextAttributes([.foregroundColor: UKTheme.onAccent], for: .selected)
        row.add(tinted, fullWidth: true)
        row.caption("A disabled segment: L is sold out")
        let partly = segmented(["S", "M", "L"], selected: 0, id: "BTN-10-segment-disabled", readout: nil)
        partly.setEnabled(false, forSegmentAt: 2)
        row.add(partly, fullWidth: true)
        row.caption("Disabled")
        let disabled = segmented(["S", "M"], selected: 0, id: nil, readout: nil)
        disabled.isEnabled = false
        row.add(disabled, fullWidth: true)
        return row
    }
}

/// A button held without keeping it alive, for an action that reads the buttons around it.
private struct UKBTNWeak {
    weak var button: UIButton?

    init(_ button: UIButton) {
        self.button = button
    }
}
