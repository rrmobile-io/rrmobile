import UIKit

// The controls the UIKit shop draws itself, as the SwiftUI shop does: its buttons in the app's
// ink, the outlined field, the checkbox, the chip, the eye button of a password field and the
// quantity stepper of the bag.

/// The shop's buttons: filled with ink and as wide as their container (`primary`), an outline
/// (`outlined`), or only their text, for links such as "Forgot password?" (`text`).
///
/// A `UIButton` with a configuration of the shop's own: the system's disabled look is replaced
/// by the shop's, which keeps the colors and fades the whole button.
final class UKShopButton: UIButton {
    enum Kind: String {
        case primary, outlined, text
    }

    var kind: Kind = .primary {
        didSet { kindChanged() }
    }

    /// For the storyboard: "primary", "outlined" or "text".
    @IBInspectable var kindName: String {
        get { kind.rawValue }
        set { kind = Kind(rawValue: newValue) ?? .primary }
    }

    var title: String {
        didSet { setNeedsUpdateConfiguration() }
    }

    /// A symbol before the title, such as "bag".
    var symbolName: String? {
        didSet { setNeedsUpdateConfiguration() }
    }

    /// Puts the symbol after the title, small, as the arrow of "See all".
    var symbolAfterTitle = false {
        didSet { setNeedsUpdateConfiguration() }
    }

    /// Shows a spinner in place of the title.
    var isLoading = false {
        didSet { setNeedsUpdateConfiguration() }
    }

    /// The text color, for a text button on a color of its own. Nil for the shop's ink.
    var foreground: UIColor? {
        didSet { setNeedsUpdateConfiguration() }
    }

    /// The least height of a filled or outlined button.
    var minimumHeight: CGFloat = 56 {
        didSet { heightConstraint?.constant = minimumHeight }
    }

    /// The space at each side of the title of a filled or outlined button.
    var horizontalPadding: CGFloat = 24 {
        didSet { setNeedsUpdateConfiguration() }
    }

    private var heightConstraint: NSLayoutConstraint?

    init(_ title: String, kind: Kind = .primary, symbol: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.kind = kind
        symbolName = symbol
        super.init(frame: .zero)
        setUp()
        if let action {
            addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        }
    }

    required init?(coder: NSCoder) {
        title = ""
        super.init(coder: coder)
        // The storyboard's title is the button's title.
        title = super.title(for: .normal) ?? ""
        setUp()
    }

    private func setUp() {
        // A button without a configuration never asks for one: start it with a plain one.
        configuration = .plain()
        kindChanged()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (button: UKShopButton, _: UITraitCollection) in
            button.setNeedsUpdateConfiguration()
        }
    }

    private func kindChanged() {
        heightConstraint?.isActive = false
        heightConstraint = nil
        if kind != .text {
            let height = heightAnchor.constraint(greaterThanOrEqualToConstant: minimumHeight)
            height.isActive = true
            heightConstraint = height
        }
        setNeedsUpdateConfiguration()
    }

    override var isEnabled: Bool {
        didSet { setNeedsUpdateConfiguration() }
    }

    override func updateConfiguration() {
        var configuration = UIButton.Configuration.plain()
        let ink: UIColor
        switch kind {
        case .primary:
            ink = UKTheme.onPrimary
            configuration.background.backgroundColor = UKTheme.primary
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: horizontalPadding, bottom: 12, trailing: horizontalPadding)
        case .outlined:
            ink = UKTheme.primary
            configuration.background.backgroundColor = isHighlighted ? UKTheme.surfaceContainerHigh : UKTheme.background
            configuration.background.strokeColor = UKTheme.outline
            configuration.background.strokeWidth = 1
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: horizontalPadding, bottom: 12, trailing: horizontalPadding)
        case .text:
            ink = foreground ?? UKTheme.primary
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 4, bottom: 12, trailing: 4)
        }
        configuration.background.cornerRadius = Radius.medium
        configuration.cornerStyle = .fixed
        configuration.baseForegroundColor = ink
        // The shop's colors in every state: the system would grey a disabled button out.
        configuration.background.backgroundColorTransformer = nil
        configuration.imageColorTransformer = UIConfigurationColorTransformer { _ in ink }
        configuration.title = isLoading ? nil : title
        configuration.showsActivityIndicator = isLoading
        configuration.activityIndicatorColorTransformer = UIConfigurationColorTransformer { _ in ink }
        if let symbolName, !isLoading {
            let symbolFont = symbolAfterTitle
                ? UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 12, weight: .semibold), compatibleWith: traitCollection)
                : UKShopStyle.font(.labelLarge, for: traitCollection)
            configuration.image = UIImage(systemName: symbolName, withConfiguration: UIImage.SymbolConfiguration(font: symbolFont))
            configuration.imagePadding = symbolAfterTitle ? 4 : 8
            configuration.imagePlacement = symbolAfterTitle ? .trailing : .leading
        }
        let font = UKShopStyle.font(.labelLarge, for: traitCollection)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = font
            attributes.foregroundColor = ink
            attributes.kern = AppTextStyle.labelLarge.tracking
            return attributes
        }
        configuration.titleLineBreakMode = .byWordWrapping
        self.configuration = configuration

        let pressed = isHighlighted && !isLoading
        switch kind {
        case .primary: alpha = isEnabled ? (pressed ? 0.85 : 1) : 0.4
        case .outlined: alpha = isEnabled ? 1 : 0.4
        case .text: alpha = isEnabled ? (pressed ? 0.5 : 1) : 0.5
        }
        if kind == .primary {
            transform = pressed ? CGAffineTransform(scaleX: 0.985, y: 0.985) : .identity
        }
    }
}

/// The frame every text field of the shop sits in: a small label, the field, an optional view at
/// its end, and a line for an error. UIKit's `UITextField` has no outlined style that shows a
/// label, so the shop draws its own (catalog row INP-05).
final class UKShopField: UIView {
    let label: UKLabel
    let errorLabel = UKLabel(style: .bodySmall, color: UKTheme.error)
    /// The box with the outline, which takes the taps of a field that opens something else.
    let box = UIView()

    var error: String? {
        didSet { update() }
    }

    /// True while the field is typed in: the outline turns ink.
    var isTypedIn = false {
        didSet { update() }
    }

    /// `content` is the field itself: a `UITextField`, a `UITextView` or a label. A text field
    /// or text view is followed, so the outline shows when it is typed in.
    init(label text: String, content: UIView, trailing: UIView? = nil) {
        label = UKLabel(text, style: .labelSmall, color: UKTheme.onSurfaceVariant)
        super.init(frame: .zero)
        box.backgroundColor = UKTheme.background
        UKShopStyle.round(box, Radius.medium)

        let column = UIStackView([label, content], spacing: 2)
        var parts: [UIView] = [column]
        if let trailing {
            // The view at the end keeps its own width; the field takes the rest.
            trailing.setContentHuggingPriority(.required, for: .horizontal)
            trailing.setContentCompressionResistancePriority(.required, for: .horizontal)
            parts.append(trailing)
        }
        let row = UIStackView(parts, axis: .horizontal, spacing: 8, alignment: .center)
        box.addSubview(row)
        row.pin(to: box, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: trailing == nil ? 16 : 8))
        box.heightAnchor.constraint(greaterThanOrEqualToConstant: 60).isActive = true

        let errorHolder = UKPaddingView(errorLabel, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        let stack = UIStackView([box, errorHolder], spacing: 4)
        addSubview(stack)
        stack.pin(to: self)

        if let field = content as? UITextField {
            field.font = AppTextStyle.bodyLarge.uiFont
            field.adjustsFontForContentSizeCategory = true
            field.textColor = UKTheme.onSurface
            field.addAction(UIAction { [weak self] _ in self?.isTypedIn = true }, for: .editingDidBegin)
            field.addAction(UIAction { [weak self] _ in self?.isTypedIn = false }, for: .editingDidEnd)
        }
        UKShopStyle.onThemeChange(of: self) { view in
            (view as? UKShopField)?.update()
        }
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func update() {
        errorLabel.text = error
        errorLabel.superview?.isHidden = error == nil
        Self.style(box: box, label: label, focused: isTypedIn, error: error != nil)
    }

    /// The look of a field's box: the outline is ink while the field is typed in, and the outline
    /// and the label are red while the field is wrong. The storyboard's login uses it too.
    static func style(box: UIView, label: UILabel, focused: Bool, error: Bool) {
        if box.layer.cornerRadius == 0 {
            box.backgroundColor = UKTheme.background
            UKShopStyle.round(box, Radius.medium)
        }
        label.textColor = error ? UKTheme.error : UKTheme.onSurfaceVariant
        let color = error ? UKTheme.error : (focused ? UKTheme.primary : UKTheme.outline)
        box.layer.borderColor = color.resolvedColor(with: box.traitCollection).cgColor
        box.layer.borderWidth = focused || error ? 2 : 1
    }
}

/// A checkbox: a box that is empty, ticked, or "mixed" with a dash for a group whose items do not
/// agree (catalog rows SEL-01 and SEL-02). UIKit has no checkbox on iOS, so the shop draws one.
/// A tap turns a two-state checkbox on or off; a three-state one leaves that to its owner.
final class UKShopCheckbox: UIControl {
    enum CheckState {
        case off, mixed, on
    }

    var checkState = CheckState.off {
        didSet { update() }
    }

    var isOn: Bool {
        get { checkState == .on }
        set { checkState = newValue ? .on : .off }
    }

    /// False for "Agree to all", whose owner sets the state from the boxes below it.
    var togglesItself = true

    @IBInspectable var title: String {
        get { titleLabel.text ?? "" }
        set { titleLabel.text = newValue; accessibilityLabel = newValue }
    }

    let titleLabel: UKLabel
    private let box = UIView()
    private let mark = UIImageView()

    init(_ title: String, style: AppTextStyle = .bodyMedium, color: UIColor = UKTheme.onSurface) {
        titleLabel = UKLabel(title, style: style, color: color)
        super.init(frame: .zero)
        setUp()
        self.title = title
    }

    required init?(coder: NSCoder) {
        titleLabel = UKLabel(style: .bodyMedium)
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        UKShopStyle.round(box, 5)
        box.layer.borderWidth = 2
        mark.contentMode = .center
        mark.tintColor = UKTheme.onPrimary
        box.addSubview(mark)
        mark.pin(to: box)
        box.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: 22),
            box.heightAnchor.constraint(equalToConstant: 22),
        ])
        let row = UIStackView([box, titleLabel], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
        isAccessibilityElement = true
        // A plain UIControl sends no primary action on a tap, as a button does: the tap is the touch up.
        addAction(UIAction { [weak self] _ in
            guard let self, self.togglesItself else { return }
            self.isOn.toggle()
            self.sendActions(for: .valueChanged)
        }, for: .touchUpInside)
        UKShopStyle.onThemeChange(of: self) { view in
            (view as? UKShopCheckbox)?.update()
        }
        update()
    }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1 : 0.6 }
    }

    private func update() {
        let filled = checkState != .off
        box.backgroundColor = filled ? UKTheme.primary : .clear
        box.layer.borderColor = (filled ? UKTheme.primary : UKTheme.outline).resolvedColor(with: traitCollection).cgColor
        mark.image = filled ? UIImage(systemName: checkState == .mixed ? "minus" : "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)) : nil
        accessibilityTraits = isEnabled ? [.button] : [.button, .notEnabled]
        if checkState == .on { accessibilityTraits.insert(.selected) }
        accessibilityValue = togglesItself ? nil : (checkState == .on ? "All" : (checkState == .mixed ? "Some" : "None"))
    }
}

/// A chip that is on or off, such as a category or a filter (catalog row SEL-07).
final class UKShopChip: UIControl {
    var isOn = false {
        didSet { update() }
    }

    private let titleLabel: UKLabel
    private let check = UIImageView(image: UIImage(systemName: "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)))
    private let showsCheck: Bool
    private let action: () -> Void

    /// `leading` is shown before the title, such as a category's picture.
    init(_ title: String, isOn: Bool = false, showsCheck: Bool = false, leading: UIView? = nil, action: @escaping () -> Void) {
        self.isOn = isOn
        self.showsCheck = showsCheck
        self.action = action
        titleLabel = UKLabel(title, style: .labelLarge, lines: 1)
        super.init(frame: .zero)
        var parts: [UIView] = [check]
        if let leading { parts.append(leading) }
        parts.append(titleLabel)
        let row = UIStackView(parts, axis: .horizontal, spacing: 6, alignment: .center)
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.pin(to: self, insets: NSDirectionalEdgeInsets(top: 6, leading: leading == nil ? 14 : 8, bottom: 6, trailing: 14))
        heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
        layer.borderWidth = 1
        isAccessibilityElement = true
        accessibilityLabel = title
        // A plain UIControl sends no primary action on a tap, as a button does: the tap is the touch up.
        addAction(UIAction { [weak self] _ in self?.action() }, for: .touchUpInside)
        UKShopStyle.onThemeChange(of: self) { view in
            (view as? UKShopChip)?.update()
        }
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.7 : 1 }
    }

    private func update() {
        let content = isOn ? UKTheme.onPrimary : UKTheme.onSurface
        titleLabel.textColor = content
        check.tintColor = content
        let hidden = !(showsCheck && isOn)
        if check.isHidden != hidden {
            check.isHidden = hidden
            // The chip's width changes: a flow or a row around it lays out again.
            invalidateIntrinsicContentSize()
            superview?.setNeedsLayout()
        }
        backgroundColor = isOn ? UKTheme.primary : UKTheme.background
        layer.borderColor = (isOn ? UKTheme.primary : UKTheme.outline).resolvedColor(with: traitCollection).cgColor
        accessibilityTraits = isOn ? [.button, .selected] : [.button]
    }
}

/// The eye button beside a password field, which shows or hides what was typed
/// (catalog row INP-08). UIKit keeps one field and flips its `isSecureTextEntry`.
final class UKShopEyeButton: UIButton {
    private let field: UITextField

    init(for field: UITextField, id: String) {
        self.field = field
        super.init(frame: .zero)
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = UKTheme.onSurfaceVariant
        self.configuration = configuration
        accessibilityIdentifier = id
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 44),
            heightAnchor.constraint(equalToConstant: 44),
        ])
        addAction(UIAction { [weak self] _ in self?.toggle() }, for: .primaryActionTriggered)
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func toggle() {
        Self.toggle(field)
        update()
    }

    /// Shows or hides what was typed in a password field. A field that turns secure again while
    /// it is typed in would empty itself at the next key; putting the same text back through the
    /// keyboard's own path keeps it, with the cursor at the end.
    static func toggle(_ field: UITextField) {
        field.isSecureTextEntry.toggle()
        if field.isSecureTextEntry, field.isFirstResponder, let text = field.text, !text.isEmpty {
            field.text = ""
            field.insertText(text)
        }
    }

    /// The eye's symbol and what VoiceOver says, for a field that shows or hides its text.
    static func look(for field: UITextField) -> (symbol: String, label: String) {
        field.isSecureTextEntry ? ("eye", "Show password") : ("eye.slash", "Hide password")
    }

    private func update() {
        let look = Self.look(for: field)
        configuration?.image = UIImage(systemName: look.symbol)
        accessibilityLabel = look.label
    }
}

/// A minus, a number and a plus, for a row of the bag. The number rolls up or down as it changes
/// (catalog row ANI-02). `id` starts the identifiers of its three parts.
final class UKShopQuantityStepper: UIView {
    var quantity: Int {
        didSet {
            guard quantity != oldValue else { return }
            roll(up: quantity > oldValue)
            update()
        }
    }

    var onChange: (Int) -> Void = { _ in }

    private let value = UKLabel(style: .titleMedium, lines: 1)
    private lazy var minus = button("minus", label: "One less") { [weak self] in
        guard let self else { return }
        self.onChange(self.quantity - 1)
    }
    private lazy var plus = button("plus", label: "One more") { [weak self] in
        guard let self else { return }
        self.onChange(self.quantity + 1)
    }

    init(quantity: Int, id: String) {
        self.quantity = quantity
        super.init(frame: .zero)
        value.textAlignment = .center
        value.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: AppTextStyle.titleMedium.size, weight: .semibold))
        value.widthAnchor.constraint(greaterThanOrEqualToConstant: 28).isActive = true
        minus.accessibilityIdentifier = "\(id)-minus"
        plus.accessibilityIdentifier = "\(id)-plus"
        value.accessibilityIdentifier = "\(id)-value"
        let row = UIStackView([minus, value, plus], axis: .horizontal, spacing: 0, alignment: .center)
        addSubview(row)
        row.pin(to: self)
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func button(_ symbol: String, label: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold))
        configuration.baseForegroundColor = UKTheme.onSurface
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityLabel = label
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 40),
            button.heightAnchor.constraint(equalToConstant: 40),
        ])
        return button
    }

    private func update() {
        value.text = "\(quantity)"
        minus.isEnabled = quantity > 1
        plus.isEnabled = quantity < ShopState.maxQuantity
        minus.alpha = minus.isEnabled ? 1 : 0.35
        plus.alpha = plus.isEnabled ? 1 : 0.35
    }

    private func roll(up: Bool) {
        UKShopRoll.roll(value, up: up)
    }
}

/// A number that rolls in from below when it grows and from above when it shrinks.
enum UKShopRoll {
    static func roll(_ label: UILabel, up: Bool) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let transition = CATransition()
        transition.type = .push
        transition.subtype = up ? .fromTop : .fromBottom
        transition.duration = 0.25
        transition.timingFunction = CAMediaTimingFunction(name: .easeOut)
        label.layer.add(transition, forKey: "roll")
    }
}
