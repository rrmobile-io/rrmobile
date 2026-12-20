import UIKit

// Rows OVL-02, OVL-03, OVL-06, OVL-07, OVL-53 and OVL-U05: controllers presented over the
// screen. Each presented controller has a container view of its own in the window, beside the
// screen that presented it, and the presentation style decides how much of that screen shows.

extension UKOverlaysSectionController {
    // MARK: - OVL-02

    /// `.fullScreen` covers the screen and takes the screen under it out of the window;
    /// `.overFullScreen` keeps it there, so it shows through a see-through cover.
    func coversRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-02", title: "fullScreenCover")
        let cover = ukButton("A cover", id: "OVL-02-cover") { [weak self] in
            let controller = UKOVLPromoCover(seeThrough: false)
            controller.modalPresentationStyle = .fullScreen
            self?.ukOVLPresent(controller)
        }
        let clear = ukButton("A see-through cover", id: "OVL-02-clear") { [weak self] in
            let controller = UKOVLPromoCover(seeThrough: true)
            controller.modalPresentationStyle = .overFullScreen
            self?.ukOVLPresent(controller)
        }
        row.add(UKOVLFlowRow([cover, clear]), fullWidth: true)
        return row
    }

    // MARK: - OVL-03

    /// A popover, which an iPhone turns into a sheet unless the presentation controller's
    /// delegate keeps it, and the directions its arrow may point in.
    func popoversRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-03",
            title: "popover",
            note: "On an iPhone a popover turns into a sheet, unless its delegate returns none from adaptivePresentationStyle."
        )
        let directions: [(String, UIPopoverArrowDirection)] = [("Up", .up), ("Down", .down), ("Any", .any)]
        let arrow = UISegmentedControl(items: directions.map(\.0))
        arrow.selectedSegmentIndex = 2
        arrow.accessibilityIdentifier = "OVL-03-arrow"

        var kept = UIButton.Configuration.bordered()
        kept.title = "Kept as a popover"
        kept.image = UIImage(systemName: "ruler")
        kept.imagePadding = 6
        let keptButton = UIButton(configuration: kept)
        keptButton.accessibilityIdentifier = "OVL-03-kept"
        keptButton.addAction(UIAction { [weak self, weak keptButton, weak arrow] _ in
            guard let self, let keptButton else { return }
            let guide = UKOVLSizeGuideController(keepsPopover: true)
            guide.modalPresentationStyle = .popover
            let popover = guide.popoverPresentationController
            popover?.sourceView = keptButton
            popover?.permittedArrowDirections = directions[arrow?.selectedSegmentIndex ?? 2].1
            popover?.delegate = guide
            ukOVLPresent(guide)
        }, for: .primaryActionTriggered)

        var adapted = UIButton.Configuration.bordered()
        adapted.title = "Left to the system"
        adapted.image = UIImage(systemName: "ruler")
        adapted.imagePadding = 6
        let adaptedButton = UIButton(configuration: adapted)
        adaptedButton.accessibilityIdentifier = "OVL-03-adapted"
        adaptedButton.addAction(UIAction { [weak self, weak adaptedButton] _ in
            guard let self, let adaptedButton else { return }
            let guide = UKOVLSizeGuideController(keepsPopover: false)
            guide.modalPresentationStyle = .popover
            guide.popoverPresentationController?.sourceView = adaptedButton
            // On an iPhone the popover becomes this sheet.
            let sheet = guide.popoverPresentationController?.adaptiveSheetPresentationController
            sheet?.detents = [.medium()]
            sheet?.prefersGrabberVisible = true
            ukOVLPresent(guide)
        }, for: .primaryActionTriggered)

        row.caption("permittedArrowDirections of the kept popover")
        row.add(arrow)
        row.add(UKOVLFlowRow([keptButton, adaptedButton]), fullWidth: true)
        return row
    }

    // MARK: - OVL-06

    /// `UISheetPresentationController`: the page sheet and the form sheet, the system's medium
    /// and large detents and two of the app's own, the grabber and a corner radius.
    func sheetsRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-06", title: "sheet", note: "Drag a sheet by its grabber to the next size, or down to dismiss it.")
        let readout = UKReadout("sheets dismissed: 0")
        var dismissals = 0
        let dismissed = {
            dismissals += 1
            readout.text = "sheets dismissed: \(dismissals)"
        }
        func open(_ kind: UKOVLDetentSheetController.Kind, id: String, title: String) -> UIButton {
            ukButton(title, id: id) { [weak self] in
                let sheet = UKOVLDetentSheetController(kind: kind, onDismiss: dismissed)
                self?.ukOVLPresent(sheet)
            }
        }
        row.add(UKOVLFlowRow([
            open(.standard, id: "OVL-06-standard", title: "Medium and large"),
            open(.fraction, id: "OVL-06-fraction", title: "A fraction, 0.3"),
            open(.height, id: "OVL-06-height", title: "A height, 220 points"),
            open(.form, id: "OVL-06-form", title: "A form sheet"),
        ]), fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - OVL-07

    /// A sheet whose smallest detent leaves the screen under it undimmed and working.
    func liveSheetRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-07",
            title: "A sheet the screen stays usable under",
            note: "Open the sheet, then use this page under it: scroll, or tap the counter. The sheet cannot be dragged away."
        )
        let readout = UKReadout("taps: 0")
        var taps = 0
        weak var sheet: UKOVLLiveSheetController?
        let open = ukButton("Open the sheet", id: "OVL-07-open") { [weak self] in
            guard let self, sheet == nil else { return }
            let controller = UKOVLLiveSheetController(taps: taps)
            sheet = controller
            ukOVLPresent(controller)
        }
        let count = ukButton("Count a tap", id: "OVL-07-count") {
            taps += 1
            readout.text = "taps: \(taps)"
            sheet?.show(taps: taps)
        }
        row.add(UKOVLFlowRow([open, count]), fullWidth: true)
        row.add(readout)
        return row
    }

    // MARK: - OVL-53

    /// The four `modalTransitionStyle`s, a sheet that refuses to be dragged away
    /// (`isModalInPresentation`), a presentation controller of the row's own, and a styled
    /// sheet with a second sheet over it.
    func presentationOptionsRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-53", title: "Presentation options")
        let styles: [(String, String, UIModalTransitionStyle)] = [
            ("Cover vertical", "OVL-53-cover-vertical", .coverVertical),
            ("Flip horizontal", "OVL-53-flip", .flipHorizontal),
            ("Cross dissolve", "OVL-53-dissolve", .crossDissolve),
            ("Partial curl", "OVL-53-curl", .partialCurl),
        ]
        row.caption("modalTransitionStyle, on a full screen presentation")
        row.add(UKOVLFlowRow(styles.map { title, id, style in
            ukButton(title, id: id) { [weak self] in
                let controller = UKOVLTransitionStyleController(styleName: title, style: style)
                controller.modalPresentationStyle = .fullScreen
                controller.modalTransitionStyle = style
                self?.ukOVLPresent(controller)
            }
        }), fullWidth: true)

        row.caption("isModalInPresentation, and a UIPresentationController of the row's own")
        let modal = ukButton("A sheet that stays", id: "OVL-53-modal") { [weak self] in
            self?.ukOVLPresent(UKOVLStayingSheetController())
        }
        let custom = ukButton("A card of the row's own", id: "OVL-53-custom") { [weak self] in
            self?.ukOVLPresent(UKOVLCardController())
        }
        row.add(UKOVLFlowRow([modal, custom]), fullWidth: true)

        row.caption("A styled sheet: a corner radius of 12 and a material behind its content")
        row.add(ukButton("A styled sheet", id: "OVL-53-open") { [weak self] in
            self?.ukOVLPresent(UKOVLStyledSheetController())
        })
        return row
    }

    // MARK: - OVL-U05

    /// A popover drawn with `popoverBackgroundViewClass`: the bubble and its arrow are a
    /// shape layer of the row's own, in place of the system's material.
    func popoverBackgroundRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-U05",
            title: "A popover's background",
            note: "UIPopoverBackgroundView draws the popover's bubble and arrow. This one is a shape layer in the accent's color."
        )
        let button = ukButton("Open the drawn popover", id: "OVL-U05-open") {}
        button.addAction(UIAction { [weak self, weak button] _ in
            guard let self, let button else { return }
            let guide = UKOVLSizeGuideController(keepsPopover: true)
            guide.view.accessibilityIdentifier = "OVL-U05-content"
            guide.modalPresentationStyle = .popover
            let popover = guide.popoverPresentationController
            popover?.sourceView = button
            popover?.permittedArrowDirections = [.up, .down]
            popover?.popoverBackgroundViewClass = UKOVLPopoverBackground.self
            popover?.delegate = guide
            ukOVLPresent(guide)
        }, for: .primaryActionTriggered)
        row.add(button)
        return row
    }
}

// MARK: - OVL-02

/// The cover of OVL-02: the app's own content over the whole screen, or a material that the
/// screen under it shows through.
final class UKOVLPromoCover: UKController {
    private let seeThrough: Bool

    init(seeThrough: Bool) {
        self.seeThrough = seeThrough
        super.init(nibName: nil, bundle: nil)
        screenName = seeThrough ? "uikit/catalog/OVL/OVL-02-clear" : "uikit/catalog/OVL/OVL-02-cover"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-02-screen"
        if seeThrough {
            view.backgroundColor = .clear
            let material = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
            view.addSubview(material)
            material.pin(to: view)
        } else {
            view.backgroundColor = UKTheme.accentContainer
        }
        let icon = UIImageView(image: UIImage(systemName: "tag.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 56)))
        icon.tintColor = UKTheme.accent
        icon.contentMode = .scaleAspectFit
        let title = UKLabel("20% off outerwear", style: .headlineMedium)
        title.textAlignment = .center
        let text = UKLabel(seeThrough
            ? "This cover has a material for a background: the screen under it shows through, blurred."
            : "This cover is the app's own content over the whole screen, the status bar included.",
            style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        text.textAlignment = .center
        let close = ukButton("Close", style: .borderedProminent(), id: "OVL-02-close") { [weak self] in
            self?.dismiss(animated: true)
        }
        let stack = UIStackView([icon, title, text, close], spacing: 16, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
        ])
    }
}

// MARK: - OVL-03

/// The size guide that the popovers of OVL-03 and OVL-U05 show. As the popover's delegate it
/// decides whether an iPhone keeps it a popover.
final class UKOVLSizeGuideController: UIViewController, UIPopoverPresentationControllerDelegate {
    private let keepsPopover: Bool

    init(keepsPopover: Bool) {
        self.keepsPopover = keepsPopover
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        if view.accessibilityIdentifier == nil { view.accessibilityIdentifier = "OVL-03-content" }
        let sizes = [("S", "86 to 91 cm"), ("M", "94 to 99 cm"), ("L", "102 to 107 cm")]
        let lines: [UIView] = [UKLabel("Size guide", style: .titleMedium)] + sizes.map { size, chest in
            let name = UKLabel(size, style: .labelLarge)
            name.setContentHuggingPriority(.required, for: .horizontal)
            let value = UKLabel(chest, style: .bodyMedium, color: .secondaryLabel)
            value.textAlignment = .right
            return UIStackView([name, value], axis: .horizontal, spacing: 16, alignment: .firstBaseline)
        }
        let stack = UIStackView(lines, spacing: 8)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
        ])
        if keepsPopover {
            let bottom = stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
            bottom.priority = .defaultHigh
            bottom.isActive = true
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Recording.setScreenName("uikit/catalog/OVL/\(view.accessibilityIdentifier ?? "OVL-03-content")")
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard keepsPopover else { return }
        // The popover is 260 points wide and as tall as its content at the text size in force.
        let size = view.systemLayoutSizeFitting(
            CGSize(width: 260, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        let wanted = CGSize(width: 260, height: ceil(size.height))
        if preferredContentSize != wanted { preferredContentSize = wanted }
    }

    func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle {
        keepsPopover ? .none : controller.presentationStyle
    }
}

// MARK: - OVL-06

/// The sheet of OVL-06: says which detent it is at, and counts as dismissed however it goes.
final class UKOVLDetentSheetController: UKController, UISheetPresentationControllerDelegate {
    enum Kind {
        case standard, fraction, height, form
    }

    private let kind: Kind
    private let onDismiss: () -> Void
    private let size = UKReadout()

    private static let fraction = UISheetPresentationController.Detent.Identifier("fraction")
    private static let height = UISheetPresentationController.Detent.Identifier("height")

    init(kind: Kind, onDismiss: @escaping () -> Void) {
        self.kind = kind
        self.onDismiss = onDismiss
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-06-sheet"
        modalPresentationStyle = kind == .form ? .formSheet : .pageSheet
        guard let sheet = sheetPresentationController else { return }
        switch kind {
        case .standard, .form:
            sheet.detents = [.medium(), .large()]
            sheet.selectedDetentIdentifier = .medium
        case .fraction:
            sheet.detents = [.custom(identifier: Self.fraction) { $0.maximumDetentValue * 0.3 }, .large()]
            sheet.selectedDetentIdentifier = Self.fraction
        case .height:
            sheet.detents = [.custom(identifier: Self.height) { _ in 220 }]
            sheet.preferredCornerRadius = 32
        }
        sheet.prefersGrabberVisible = true
        sheet.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-06-sheet"
        let title = UKLabel(kind == .form ? "A form sheet" : "A sheet", style: .titleLarge)
        let text = UKLabel(kind == .height
            ? "The grey bar above is the grabber. This sheet has a corner radius of 32."
            : "The grey bar above is the grabber.", style: .bodyMedium, color: .secondaryLabel)
        text.textAlignment = .center
        let close = ukButton("Close", id: "OVL-06-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([title, size, text, close], spacing: 12, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
        showSize()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed { onDismiss() }
    }

    func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ sheetPresentationController: UISheetPresentationController) {
        showSize()
    }

    private func showSize() {
        let name: String
        switch sheetPresentationController?.selectedDetentIdentifier {
        case .some(.medium): name = "medium"
        case .some(.large): name = "large"
        case .some(Self.fraction): name = "0.3 fraction"
        case .some(Self.height): name = "220 point"
        default: name = kind == .height ? "220 point" : "medium"
        }
        size.text = "at its \(name) size"
    }
}

// MARK: - OVL-07

/// The sheet of OVL-07. Its smallest detent is the largest undimmed one: the screen under it
/// stays bright and takes touches.
final class UKOVLLiveSheetController: UKController {
    private let readout = UKReadout()
    private static let small = UISheetPresentationController.Detent.Identifier("small")

    init(taps: Int) {
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-07-sheet"
        isModalInPresentation = true
        if let sheet = sheetPresentationController {
            sheet.detents = [.custom(identifier: Self.small) { _ in 180 }, .medium()]
            sheet.largestUndimmedDetentIdentifier = Self.small
            sheet.prefersGrabberVisible = true
            sheet.prefersScrollingExpandsWhenScrolledToEdge = false
        }
        show(taps: taps)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(taps: Int) {
        readout.text = "taps on the page under this sheet: \(taps)"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-07-sheet"
        let close = ukButton("Close", id: "OVL-07-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([UKLabel("Now playing", style: .titleMedium), readout, close], spacing: 12, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
    }
}

// MARK: - OVL-53

/// What OVL-53's transition styles present: a screen that says how it came, with a button
/// that sends it back the same way. A partial curl is also dismissed by a tap on the curl.
final class UKOVLTransitionStyleController: UKController {
    private let styleName: String
    private let style: UIModalTransitionStyle

    init(styleName: String, style: UIModalTransitionStyle) {
        self.styleName = styleName
        self.style = style
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-53-transition"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-53-transition-screen"
        view.backgroundColor = style == .partialCurl ? UKTheme.surfaceContainerHigh : UKTheme.accentContainer
        let title = UKLabel(styleName, style: .headlineSmall)
        let text = UKLabel(
            style == .partialCurl
                ? "The screen before this one is curled up at the top. Tap the curl, or Close, to lay it down again."
                : "This screen came with modalTransitionStyle \(styleName.lowercased()), and leaves the same way.",
            style: .bodyMedium, color: UKTheme.onSurfaceVariant
        )
        text.textAlignment = .center
        let close = ukButton("Close", style: .borderedProminent(), id: "OVL-53-transition-close") { [weak self] in
            self?.dismiss(animated: true)
        }
        let stack = UIStackView([title, text, close], spacing: 16, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            // Below the middle: a partial curl covers the top of this screen.
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -48),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
        ])
    }
}

/// A sheet with `isModalInPresentation`: a drag down only tells its delegate that it was tried.
final class UKOVLStayingSheetController: UKController, UIAdaptivePresentationControllerDelegate {
    private let readout = UKReadout("tries to drag it away: 0")
    private var tries = 0

    init() {
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-53-modal"
        isModalInPresentation = true
        sheetPresentationController?.detents = [.medium()]
        sheetPresentationController?.prefersGrabberVisible = true
        presentationController?.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-53-modal-sheet"
        let title = UKLabel("A sheet that stays", style: .titleLarge)
        let text = UKLabel("Drag it down: it springs back, and its delegate hears that it was tried. Only Close dismisses it.", style: .bodyMedium, color: .secondaryLabel)
        text.textAlignment = .center
        let close = ukButton("Close", id: "OVL-53-modal-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([title, text, readout, close], spacing: 12, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
    }

    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        tries += 1
        readout.text = "tries to drag it away: \(tries)"
    }
}

/// A card at the bottom of the screen, shown by a presentation controller of the row's own:
/// it sizes the card, dims the screen behind it, and dismisses the card on a tap outside it.
final class UKOVLCardController: UKController, UIViewControllerTransitioningDelegate {
    init() {
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-53-custom"
        modalPresentationStyle = .custom
        transitioningDelegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-53-custom-card"
        view.backgroundColor = UKTheme.surfaceContainerHigh
        view.layer.cornerRadius = Radius.large
        view.layer.cornerCurve = .continuous
        view.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        let title = UKLabel("A card of the row's own", style: .titleLarge)
        let text = UKLabel("A UIPresentationController subclass gives this card its frame and puts a dimming view behind it. Tap the dimmed screen, or Close.", style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        let close = ukButton("Close", style: .borderedProminent(), id: "OVL-53-custom-close") { [weak self] in
            self?.dismiss(animated: true)
        }
        let stack = UIStackView([title, text, close], spacing: 12, alignment: .leading)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    func presentationController(forPresented presented: UIViewController, presenting: UIViewController?, source: UIViewController) -> UIPresentationController? {
        UKOVLCardPresentation(presentedViewController: presented, presenting: presenting)
    }
}

/// The presentation controller of `UKOVLCardController`.
final class UKOVLCardPresentation: UIPresentationController {
    private let dimming = UIView()

    override init(presentedViewController: UIViewController, presenting presentingViewController: UIViewController?) {
        super.init(presentedViewController: presentedViewController, presenting: presentingViewController)
        dimming.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        dimming.accessibilityIdentifier = "OVL-53-custom-dimming"
        dimming.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }

    @objc private func tapped() {
        presentedViewController.dismiss(animated: true)
    }

    override var frameOfPresentedViewInContainerView: CGRect {
        guard let container = containerView else { return .zero }
        let width = container.bounds.width
        let fitting = presentedViewController.view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        let height = min(container.bounds.height * 0.8, max(240, fitting.height + container.safeAreaInsets.bottom))
        return CGRect(x: 0, y: container.bounds.height - height, width: width, height: height)
    }

    override func presentationTransitionWillBegin() {
        guard let container = containerView else { return }
        dimming.frame = container.bounds
        dimming.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        dimming.alpha = 0
        container.insertSubview(dimming, at: 0)
        presentedViewController.transitionCoordinator?.animate { _ in self.dimming.alpha = 1 }
    }

    override func dismissalTransitionWillBegin() {
        presentedViewController.transitionCoordinator?.animate { _ in self.dimming.alpha = 0 }
    }

    override func containerViewWillLayoutSubviews() {
        super.containerViewWillLayoutSubviews()
        presentedView?.frame = frameOfPresentedViewInContainerView
    }
}

/// The styled sheet of OVL-53: a small corner radius, a material for a background, and a
/// button that opens a second sheet over it.
final class UKOVLStyledSheetController: UKController {
    init() {
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-53-sheet"
        sheetPresentationController?.detents = [.medium(), .large()]
        sheetPresentationController?.preferredCornerRadius = 12
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-53-sheet"
        view.backgroundColor = .clear
        let material = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        view.addSubview(material)
        material.pin(to: view)
        let title = UKLabel("A styled sheet", style: .titleLarge)
        let text = UKLabel("preferredCornerRadius of 12, and an ultra-thin material behind the content.", style: .bodyMedium, color: .secondaryLabel)
        text.textAlignment = .center
        let second = ukButton("Open a sheet over this sheet", style: .borderedProminent(), id: "OVL-53-second") { [weak self] in
            self?.ukOVLPresent(UKOVLSecondSheetController())
        }
        let close = ukButton("Close", id: "OVL-53-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([title, text, second, close], spacing: 12, alignment: .center)
        material.contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
    }
}

/// The sheet over the styled sheet: one fixed height and a color for a background.
final class UKOVLSecondSheetController: UKController {
    init() {
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        screenName = "uikit/catalog/OVL/OVL-53-second-sheet"
        sheetPresentationController?.detents = [.custom { _ in 300 }]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-53-second-sheet"
        view.backgroundColor = UKTheme.accentContainer
        let title = UKLabel("The second sheet", style: .titleLarge, color: UKTheme.onAccentContainer)
        let text = UKLabel("Two sheets are presented now. The first one steps back while this one is up, and comes forward again when this one closes.", style: .bodyMedium, color: UKTheme.onAccentContainer)
        text.textAlignment = .center
        let close = ukButton("Close", style: .borderedProminent(), id: "OVL-53-second-close") { [weak self] in self?.dismiss(animated: true) }
        let stack = UIStackView([title, text, close], spacing: 12, alignment: .center)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
        ])
    }
}

// MARK: - OVL-U05

/// The background of OVL-U05's popover: a bubble and an arrow in one `CAShapeLayer`. It is a
/// layer, not `draw(_:)`, so the recorder can read its path and color.
final class UKOVLPopoverBackground: UIPopoverBackgroundView {
    private let shape = CAShapeLayer()
    private var offset: CGFloat = 0
    private var direction: UIPopoverArrowDirection = .up

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.addSublayer(shape)
        accessibilityIdentifier = "OVL-U05-background"
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _: UITraitCollection) in
            self.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override static func arrowBase() -> CGFloat { 24 }
    override static func arrowHeight() -> CGFloat { 12 }
    override static func contentViewInsets() -> UIEdgeInsets { UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4) }
    override static var wantsDefaultContentAppearance: Bool { false }

    override var arrowOffset: CGFloat {
        get { offset }
        set { offset = newValue; setNeedsLayout() }
    }

    override var arrowDirection: UIPopoverArrowDirection {
        get { direction }
        set { direction = newValue; setNeedsLayout() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let arrow = Self.arrowHeight()
        let base = Self.arrowBase()
        var bubble = bounds
        let path = UIBezierPath()
        switch direction {
        case .down:
            bubble.size.height -= arrow
            path.append(UIBezierPath(roundedRect: bubble, cornerRadius: Radius.medium))
            let x = bounds.midX + offset
            path.move(to: CGPoint(x: x - base / 2, y: bubble.maxY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
            path.addLine(to: CGPoint(x: x + base / 2, y: bubble.maxY))
        default:
            bubble.origin.y += arrow
            bubble.size.height -= arrow
            path.append(UIBezierPath(roundedRect: bubble, cornerRadius: Radius.medium))
            let x = bounds.midX + offset
            path.move(to: CGPoint(x: x - base / 2, y: bubble.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x + base / 2, y: bubble.minY))
        }
        path.close()
        shape.frame = bounds
        shape.path = path.cgPath
        shape.fillColor = UKTheme.accentContainer.resolvedColor(with: traitCollection).cgColor
        shape.strokeColor = UKTheme.accent.resolvedColor(with: traitCollection).cgColor
        shape.lineWidth = 1
    }
}
