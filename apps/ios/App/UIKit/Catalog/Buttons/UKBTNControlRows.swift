import AuthenticationServices
import PassKit
import UIKit

// Rows BTN-11 to BTN-54 and BTN-U01 to BTN-U02 of the Buttons section: a touch area larger than
// the drawing, buttons that draw themselves per state, the system's button types, repeated
// taps, and the buttons that Apple's frameworks draw.

extension UKButtonsSectionController {
    // MARK: - BTN-11

    /// A small icon whose button takes touches in a box much larger than the icon.
    func largerTouchAreaRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-11",
            title: "A touch area larger than the drawing",
            note: "The icon is about 14 points wide. The dashed box, 64 points wide, is what takes the tap: the button widens point(inside:with:)."
        )
        let readout = UKReadout("taps: 0")
        let taps = UKBTNCount()
        let button = UKBTNWideTouchButton(area: 64)
        button.addAction(UIAction { [weak readout] _ in
            taps.value += 1
            readout?.text = "taps: \(taps.value)"
        }, for: .primaryActionTriggered)
        let box = UKBTNDashedBox(side: 64)
        box.addSubview(button)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            button.centerYAnchor.constraint(equalTo: box.centerYAnchor),
        ])
        row.add(UIStackView([box, readout], axis: .horizontal, spacing: 24, alignment: .center))
        return row
    }

    // MARK: - BTN-51

    /// A button that restyles itself for each state, and a control of the app's own that runs
    /// its action when the finger touches it, not when it lifts.
    func customButtonsRow() -> UKElementRow {
        let row = UKElementRow(id: "BTN-51", title: "ButtonStyle and PrimitiveButtonStyle")
        row.caption("configurationUpdateHandler: smaller and another color while pressed")
        let released = UKReadout("ran on release: 0 times")
        let releases = UKBTNCount()
        var configuration = UIButton.Configuration.filled()
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        configuration.background.backgroundColorTransformer = nil
        let pressed = UKBTNStyles.button("Press and hold", configuration, id: "BTN-51-pressed") { [weak released] in
            releases.value += 1
            released?.text = "ran on release: \(releases.value) times"
        }
        pressed.configurationUpdateHandler = { button in
            let down = button.isHighlighted
            button.configuration?.baseBackgroundColor = down ? UKTheme.accent : UKTheme.primary
            button.configuration?.baseForegroundColor = down ? UKTheme.onAccent : UKTheme.onPrimary
            UIView.animate(withDuration: 0.15, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                button.transform = down ? CGAffineTransform(scaleX: 0.94, y: 0.94) : .identity
            }
        }
        row.add(pressed)
        row.add(released)
        row.caption("A UIControl of the app's own: the action runs on touch down")
        let touched = UKReadout("ran on touch down: 0 times")
        let touches = UKBTNCount()
        let control = UKBTNTouchDownControl(title: "Touch")
        control.accessibilityIdentifier = "BTN-51-touch-down"
        control.addAction(UIAction { [weak touched] _ in
            touches.value += 1
            touched?.text = "ran on touch down: \(touches.value) times"
        }, for: .primaryActionTriggered)
        row.add(control)
        row.add(touched)
        return row
    }

    // MARK: - BTN-52

    /// Each type of `UIButton(type:)`: the system draws the symbols of most of them.
    func systemButtonsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-52",
            title: "System buttons",
            note: "UIButton(type:) with each type. The system draws the symbol of the info, disclosure, add and close buttons."
        )
        let readout = UKReadout("last tapped: none")
        let types: [(String, UIButton.ButtonType, String?)] = [
            ("system", .system, "System"),
            ("detailDisclosure", .detailDisclosure, nil),
            ("infoLight", .infoLight, nil),
            ("infoDark", .infoDark, nil),
            ("contactAdd", .contactAdd, nil),
            ("close", .close, nil),
            ("custom", .custom, "Custom"),
        ]
        for (name, type, title) in types {
            let button = UIButton(type: type, primaryAction: UIAction { [weak readout] _ in
                readout?.text = "last tapped: \(name)"
            })
            if let title {
                button.setTitle(title, for: .normal)
                button.titleLabel?.font = .preferredFont(forTextStyle: .body)
                button.titleLabel?.adjustsFontForContentSizeCategory = true
            }
            if type == .custom {
                button.setTitleColor(UKTheme.onSurface, for: .normal)
                button.setTitleColor(UKTheme.onSurfaceVariant, for: .highlighted)
            }
            button.accessibilityIdentifier = "BTN-52-\(name)"
            button.setContentHuggingPriority(.required, for: .horizontal)
            let label = UKBTNStyles.name(name)
            label.textColor = UKTheme.onSurfaceVariant
            row.add(UIStackView([button, label], axis: .horizontal, spacing: 16, alignment: .center))
        }
        row.add(readout)
        return row
    }

    // MARK: - BTN-53

    /// Taps that follow each other quickly, reported as one series, and a stepper that keeps
    /// stepping while it is held.
    func repeatRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-53",
            title: "buttonRepeatBehavior",
            note: "UIKit has no repeating button. touchDownRepeat counts taps in quick succession, and a stepper repeats while it is held."
        )
        row.caption("touchDownRepeat: tap quickly")
        row.add(UKBTNRepeatSample(), fullWidth: true)
        row.caption("UIStepper with autorepeat: hold + or −")
        let count = UILabel()
        count.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .monospacedDigitSystemFont(ofSize: 22, weight: .bold))
        count.adjustsFontForContentSizeCategory = true
        count.text = "0"
        count.accessibilityIdentifier = "BTN-53-count"
        count.widthAnchor.constraint(greaterThanOrEqualToConstant: 56).isActive = true
        let stepper = UIStepper()
        stepper.minimumValue = -100
        stepper.maximumValue = 100
        stepper.autorepeat = true
        stepper.accessibilityIdentifier = "BTN-53-stepper"
        stepper.addAction(UIAction { [weak count] action in
            guard let stepper = action.sender as? UIStepper else { return }
            count?.text = "\(Int(stepper.value))"
        }, for: .valueChanged)
        row.add(UIStackView([stepper, count], axis: .horizontal, spacing: 16, alignment: .center))
        row.caption("UIStepper with autorepeat off: one step per tap")
        let single = UILabel()
        single.font = count.font
        single.adjustsFontForContentSizeCategory = true
        single.text = "0"
        let once = UIStepper()
        once.autorepeat = false
        once.minimumValue = -100
        once.maximumValue = 100
        once.accessibilityIdentifier = "BTN-53-stepper-once"
        once.addAction(UIAction { [weak single] action in
            guard let stepper = action.sender as? UIStepper else { return }
            single?.text = "\(Int(stepper.value))"
        }, for: .valueChanged)
        row.add(UIStackView([once, single], axis: .horizontal, spacing: 16, alignment: .center))
        return row
    }

    // MARK: - BTN-54

    /// The Sign in with Apple button in each type and style. AuthenticationServices draws it.
    func signInWithAppleRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-54",
            title: "SignInWithAppleButton",
            note: "AuthenticationServices draws the button. The demo has no Sign in with Apple set up, so a tap ends in an error, and nobody is signed in."
        )
        row.add(UKBTNAppleSample(), fullWidth: true)
        return row
    }

    // MARK: - BTN-U01

    /// Buttons with no configuration: a title, a color, a picture and a background picture for
    /// each state, set one by one, as apps written before iOS 15 do.
    func stateButtonsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-U01",
            title: "Buttons without a configuration",
            note: "Tap Follow: it stays selected. Hold it: its highlighted title and background show."
        )
        let readout = UKReadout()
        row.caption("setTitle, setTitleColor and setBackgroundImage for normal, highlighted and selected")
        let follow = UKBTNStateButton()
        follow.setTitle("Follow", for: .normal)
        follow.setTitle("Pressed", for: .highlighted)
        follow.setTitle("Following", for: .selected)
        follow.setTitle("Pressed", for: [.selected, .highlighted])
        follow.setTitleColor(UKTheme.onPrimary, for: .normal)
        follow.setTitleColor(UKTheme.onAccent, for: .highlighted)
        follow.setTitleColor(UKTheme.onSurface, for: .selected)
        follow.setTitleColor(UKTheme.onAccent, for: [.selected, .highlighted])
        follow.backgrounds = [
            (.normal, UKTheme.primary), (.highlighted, UKTheme.accent),
            (.selected, UKTheme.surfaceContainerHighest), ([.selected, .highlighted], UKTheme.accent),
        ]
        follow.accessibilityIdentifier = "BTN-U01-follow"
        let report = { [weak readout, weak follow] in
            readout?.text = "Follow: \(follow?.isSelected == true ? "selected" : "not selected")"
        }
        follow.addAction(UIAction { [weak follow] _ in
            follow?.isSelected.toggle()
            report()
        }, for: .primaryActionTriggered)
        report()
        row.add(follow)
        row.add(readout)
        row.caption("setImage for normal and selected")
        let save = UIButton(type: .custom)
        let symbol = UIImage.SymbolConfiguration(textStyle: .title2)
        save.setImage(UIImage(systemName: "heart", withConfiguration: symbol)?.withTintColor(UKTheme.onSurface, renderingMode: .alwaysOriginal), for: .normal)
        save.setImage(UIImage(systemName: "heart.fill", withConfiguration: symbol)?.withTintColor(UKTheme.accent, renderingMode: .alwaysOriginal), for: .selected)
        save.accessibilityLabel = "Save"
        save.accessibilityIdentifier = "BTN-U01-save"
        save.addAction(UIAction { [weak save] _ in save?.isSelected.toggle() }, for: .primaryActionTriggered)
        row.add(save)
        row.caption("A title of its own for the disabled state")
        let soldOut = UKBTNStateButton()
        soldOut.setTitle("Add to bag", for: .normal)
        soldOut.setTitle("Sold out", for: .disabled)
        soldOut.setTitleColor(UKTheme.onPrimary, for: .normal)
        soldOut.setTitleColor(UKTheme.onSurfaceVariant, for: .disabled)
        soldOut.backgrounds = [(.normal, UKTheme.primary), (.disabled, UKTheme.surfaceContainerHigh)]
        soldOut.isEnabled = false
        soldOut.accessibilityIdentifier = "BTN-U01-disabled"
        row.add(soldOut)
        row.caption("UIButton(type: .system) with a title only: the tint draws it")
        let plain = UIButton(type: .system)
        plain.setTitle("Show details", for: .normal)
        plain.titleLabel?.font = .preferredFont(forTextStyle: .body)
        plain.titleLabel?.adjustsFontForContentSizeCategory = true
        plain.accessibilityIdentifier = "BTN-U01-system"
        row.add(plain)
        return row
    }

    // MARK: - BTN-U02

    /// The buttons PassKit draws: Apple Pay in every type and style, Add to Apple Wallet, and
    /// the identity button. Tapping one pays, adds or checks nothing.
    func passKitRow() -> UKElementRow {
        let row = UKElementRow(
            id: "BTN-U02",
            title: "PassKit buttons",
            note: "PassKit draws these buttons. A tap only updates the line below: nothing is paid, added or checked."
        )
        let readout = UKReadout("last tapped: none")
        func report(_ control: UIControl, _ name: String) -> UIControl {
            control.addAction(UIAction { [weak readout] _ in readout?.text = "last tapped: \(name)" }, for: .touchUpInside)
            control.accessibilityIdentifier = "BTN-U02-\(name)"
            control.heightAnchor.constraint(equalToConstant: 44).isActive = true
            return control
        }
        let types: [(String, PKPaymentButtonType)] = [
            ("plain", .plain), ("buy", .buy), ("setUp", .setUp), ("inStore", .inStore), ("donate", .donate),
            ("checkout", .checkout), ("book", .book), ("subscribe", .subscribe), ("reload", .reload),
            ("addMoney", .addMoney), ("topUp", .topUp), ("order", .order), ("rent", .rent),
            ("support", .support), ("contribute", .contribute), ("tip", .tip), ("continue", .continue),
        ]
        row.caption("PKPaymentButton plain: the Apple Pay mark only")
        row.add(report(PKPaymentButton(paymentButtonType: .plain, paymentButtonStyle: .automatic), "plain"), fullWidth: true)
        row.caption("PKPaymentButton: every other type, in the automatic style")
        let others = Array(types.dropFirst())
        let grid = stride(from: 0, to: others.count, by: 2).map { start in
            let pair = others[start..<min(start + 2, others.count)].map { name, type in
                report(PKPaymentButton(paymentButtonType: type, paymentButtonStyle: .automatic), name) as UIView
            }
            return UIStackView(pair.count == 2 ? pair : pair + [UIView()], axis: .horizontal, spacing: 12, distribution: .fillEqually) as UIView
        }
        row.add(UIStackView(grid, spacing: 8), fullWidth: true)
        row.caption("PKPaymentButton: the styles black, white, whiteOutline and automatic")
        let styles: [(String, PKPaymentButtonStyle)] = [("black", .black), ("white", .white), ("whiteOutline", .whiteOutline), ("automatic", .automatic)]
        for (name, style) in styles {
            let button = PKPaymentButton(paymentButtonType: .buy, paymentButtonStyle: style)
            button.cornerRadius = name == "automatic" ? 22 : 8
            row.add(report(button, "buy-\(name)"), fullWidth: true)
        }
        row.caption("PKAddPassButton: black and blackOutline")
        for (name, style) in [("black", PKAddPassButtonStyle.black), ("blackOutline", .blackOutline)] {
            row.add(report(PKAddPassButton(addPassButtonStyle: style), "add-pass-\(name)"))
        }
        row.caption("PKIdentityButton: each label, and the blackOutline style")
        let labels: [(String, PKIdentityButton.Label, PKIdentityButton.Style)] = [
            ("verify-identity", .verifyIdentity, .black), ("verify", .verify, .black),
            ("verify-age", .verifyAge, .black), ("continue", .continue, .blackOutline),
        ]
        for (name, label, style) in labels {
            row.add(report(PKIdentityButton(label: label, style: style), "identity-\(name)"), fullWidth: true)
        }
        row.add(readout)
        return row
    }
}

/// BTN-11: a button that takes touches in a square around its icon, larger than the icon.
private final class UKBTNWideTouchButton: UIButton {
    private let area: CGFloat

    init(area: CGFloat) {
        self.area = area
        super.init(frame: .zero)
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold))
        configuration.contentInsets = .zero
        configuration.baseForegroundColor = UKTheme.onSurface
        self.configuration = configuration
        accessibilityLabel = "Close"
        accessibilityIdentifier = "BTN-11-button"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let dx = min(0, (bounds.width - area) / 2)
        let dy = min(0, (bounds.height - area) / 2)
        return bounds.insetBy(dx: dx, dy: dy).contains(point)
    }
}

/// BTN-11: the dashed square that shows where the button takes touches. It takes none itself.
private final class UKBTNDashedBox: UIView {
    private let dash = CAShapeLayer()

    init(side: CGFloat) {
        super.init(frame: .zero)
        dash.fillColor = nil
        dash.lineWidth = 1
        dash.lineDashPattern = [4, 3]
        layer.addSublayer(dash)
        NSLayoutConstraint.activate([widthAnchor.constraint(equalToConstant: side), heightAnchor.constraint(equalToConstant: side)])
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKBTNDashedBox, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        dash.frame = bounds
        dash.path = UIBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
        dash.strokeColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
    }
}

/// BTN-51: a control of the app's own, drawn as a capsule, that sends its primary action as
/// soon as a finger touches it.
private final class UKBTNTouchDownControl: UIControl {
    init(title: String) {
        super.init(frame: .zero)
        let label = UKLabel(title, style: .labelLarge, color: UKTheme.onSecondaryContainer)
        label.isUserInteractionEnabled = false
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
        backgroundColor = UKTheme.secondaryContainer
        layer.cornerCurve = .continuous
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        sendActions(for: .primaryActionTriggered)
        return false
    }

    override func accessibilityActivate() -> Bool {
        sendActions(for: .primaryActionTriggered)
        return true
    }
}

/// BTN-53: a button that counts the taps of one quick series, from the touch's tap count.
private final class UKBTNRepeatSample: UIView {
    private let readout = UKReadout("taps in a row: none yet")

    init() {
        super.init(frame: .zero)
        let button = UKBTNStyles.button("Tap quickly", .bordered(), id: "BTN-53-repeat") {}
        button.addTarget(self, action: #selector(repeated(_:event:)), for: .touchDownRepeat)
        button.addTarget(self, action: #selector(first(_:event:)), for: .touchDown)
        let column = UIStackView([button, readout], spacing: 4, alignment: .leading)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    @objc private func first(_ sender: UIButton, event: UIEvent) {
        if event.allTouches?.first?.tapCount == 1 { readout.text = "taps in a row: 1" }
    }

    @objc private func repeated(_ sender: UIButton, event: UIEvent) {
        readout.text = "taps in a row: \(event.allTouches?.first?.tapCount ?? 0)"
    }
}

/// BTN-54: the Sign in with Apple buttons, and the request a tap starts.
private final class UKBTNAppleSample: UIView, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private let readout = UKReadout("result: not tapped")
    private var controller: ASAuthorizationController?

    init() {
        super.init(frame: .zero)
        let column = UIStackView([], spacing: 4)
        let buttons: [(String, ASAuthorizationAppleIDButton.ButtonType, ASAuthorizationAppleIDButton.Style, CGFloat?)] = [
            ("black, signIn", .signIn, .black, nil),
            ("white, continue", .continue, .white, nil),
            ("whiteOutline, signUp", .signUp, .whiteOutline, nil),
            ("black, signIn, cornerRadius 22", .signIn, .black, 22),
        ]
        for (caption, type, style, radius) in buttons {
            let button = ASAuthorizationAppleIDButton(authorizationButtonType: type, authorizationButtonStyle: style)
            if let radius { button.cornerRadius = radius }
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            button.accessibilityIdentifier = "BTN-54-\(caption.split(separator: ",").first ?? "")\(radius == nil ? "" : "-rounded")"
            button.addAction(UIAction { [weak self] _ in self?.request() }, for: .touchUpInside)
            column.addArrangedSubview(UKCaption(caption))
            if style == .white {
                // White on the page's paper would not show: the button sits on a gray band.
                let band = UIView()
                band.backgroundColor = .systemGray
                band.layer.cornerRadius = Radius.small
                band.addSubview(button)
                button.pin(to: band, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                column.addArrangedSubview(band)
            } else {
                column.addArrangedSubview(button)
            }
        }
        column.addArrangedSubview(readout)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Asks for no name and no email. The demo has no Sign in with Apple set up, so the system
    /// answers with an error.
    private func request() {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = []
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        self.controller = controller
        readout.text = "result: waiting for the system"
        controller.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        window ?? UIWindow()
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        readout.text = "result: the system answered"
        self.controller = nil
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        readout.text = "result: an error, as expected in the demo"
        self.controller = nil
    }
}

/// BTN-U01: a button with no configuration, drawn from a background picture for each state.
/// The pictures are plain rounded rectangles in the theme's colors, made again when the theme
/// changes. The space around the title comes from its intrinsic size, not from edge insets,
/// which are deprecated.
private final class UKBTNStateButton: UIButton {
    /// The color of the background picture of each state.
    var backgrounds: [(UIControl.State, UIColor)] = [] {
        didSet { makeBackgrounds() }
    }

    init() {
        super.init(frame: .zero)
        titleLabel?.font = .preferredFont(forTextStyle: .headline)
        titleLabel?.adjustsFontForContentSizeCategory = true
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (button: UKBTNStateButton, _: UITraitCollection) in
            button.makeBackgrounds()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + 40, height: max(44, size.height + 20))
    }

    private func makeBackgrounds() {
        let radius = Radius.small
        let side = radius * 2 + 1
        let format = UIGraphicsImageRendererFormat(for: traitCollection)
        for (state, color) in backgrounds {
            let resolved = color.resolvedColor(with: traitCollection)
            let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
                resolved.setFill()
                UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: side, height: side), cornerRadius: radius).fill()
            }
            setBackgroundImage(image.resizableImage(withCapInsets: UIEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)), for: state)
        }
    }
}
