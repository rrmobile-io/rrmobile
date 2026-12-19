import UIKit

// What the rows of the Text input section share: fields that grow with the text size and put
// the keyboard away on return, a label beside a control, a table of fixed cells, and a thin
// outline that follows the theme.

enum UKINPFields {
    /// A text field in a system text style that grows with the text size. Return ends editing
    /// and puts the keyboard away.
    static func make(
        _ text: String = "",
        placeholder: String? = nil,
        border: UITextField.BorderStyle = .roundedRect,
        style: UIFont.TextStyle = .body,
        id: String? = nil
    ) -> UITextField {
        let field = UITextField()
        field.text = text
        field.placeholder = placeholder
        field.borderStyle = border
        field.font = .preferredFont(forTextStyle: style)
        field.adjustsFontForContentSizeCategory = true
        field.accessibilityIdentifier = id
        // A field with an action for this event resigns when return is pressed.
        field.addAction(UIAction { _ in }, for: .editingDidEndOnExit)
        return field
    }

    /// A field with no correction and no capitals, for addresses, codes and names of things.
    static func literal(_ field: UITextField) -> UITextField {
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        return field
    }
}

enum UKINPLayout {
    /// A label and a control side by side, as SwiftUI's `LabeledContent` puts them. At the
    /// accessibility text sizes the label goes above the control.
    static func labeled(_ title: String, _ control: UIView, labelWidth: CGFloat? = nil, style: UIFont.TextStyle = .body) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        var width: NSLayoutConstraint?
        if let labelWidth {
            label.textColor = UKTheme.onSurfaceVariant
            width = label.widthAnchor.constraint(equalToConstant: labelWidth)
        } else {
            label.setContentHuggingPriority(.required, for: .horizontal)
            label.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        let stack = UIStackView([label, control], axis: .horizontal, spacing: 12, alignment: .center)
        let arrange = { (stack: UIStackView, traits: UITraitCollection) in
            let stacked = traits.preferredContentSizeCategory.isAccessibilityCategory
            stack.axis = stacked ? .vertical : .horizontal
            stack.alignment = stacked ? .fill : .center
            stack.spacing = stacked ? 4 : 12
            width?.isActive = !stacked
        }
        arrange(stack, stack.traitCollection)
        stack.registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (stack: UIStackView, _: UITraitCollection) in
            arrange(stack, stack.traitCollection)
        }
        return stack
    }

    /// Views in a grid of two columns of the same width.
    static func twoColumns(_ views: [UIView]) -> UIStackView {
        var rows: [UIView] = []
        for start in stride(from: 0, to: views.count, by: 2) {
            var pair = Array(views[start..<min(start + 2, views.count)])
            if pair.count == 1 { pair.append(UIView()) }
            rows.append(UIStackView(pair, axis: .horizontal, spacing: 12, distribution: .fillEqually))
        }
        return UIStackView(rows, spacing: 8)
    }
}

enum UKINPOutline {
    /// Draws a thin outline around the view in a color of the theme. A layer's border color is a
    /// fixed color, so it is set again when the theme changes.
    static func apply(to view: UIView, color: UIColor = UKTheme.outline, width: CGFloat = 1, radius: CGFloat = Radius.small) {
        view.layer.borderWidth = width
        view.layer.cornerRadius = radius
        view.layer.cornerCurve = .continuous
        view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, _: UITraitCollection) in
            view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        }
    }
}

/// A grouped table of fixed cells inside a catalog row, as SwiftUI's `Form` in a box.
/// Put it in a `UKEmbedded`, which gives it the height of its cells.
final class UKINPStaticTable: UITableView, UITableViewDataSource {
    private let cells: [UITableViewCell]

    init(_ cells: [UITableViewCell]) {
        self.cells = cells
        super.init(frame: .zero, style: .insetGrouped)
        dataSource = self
        sectionHeaderTopPadding = 0
        sectionHeaderHeight = 12
        sectionFooterHeight = 12
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { cells.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { cells[indexPath.row] }

    /// A cell that holds one control, such as a field, across its width.
    static func cell(holding control: UIView) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none
        cell.contentView.addSubview(control)
        control.pin(to: cell.contentView.layoutMarginsGuide)
        return cell
    }
}

/// A count that an action's closure can change: a closure cannot change a variable it captured.
final class UKINPCount {
    var value = 0
}
