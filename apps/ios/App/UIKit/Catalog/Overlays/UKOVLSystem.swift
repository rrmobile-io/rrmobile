import PhotosUI
import QuickLook
import TipKit
import UIKit
import UniformTypeIdentifiers
import UserNotifications

// Rows OVL-11, OVL-14, OVL-52, OVL-U01 and OVL-U02: tips, the system's own screens, the
// inspector, a second window and a toast in the window. TipKit draws its tips with SwiftUI
// inside the UIKit views it hands out, and imports SwiftUI for the texts a tip is made of.

extension UKOverlaysSectionController {
    // MARK: - OVL-11

    /// `TipUIView`, a tip in the page, and `TipUIPopoverViewController`, a tip that points at a
    /// button. Each shows until its close button is tapped.
    func tipsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-11",
            title: "Tips",
            note: "TipKit shows a tip until its close button is tapped. \"New tips\" makes two tips nobody has closed yet."
        )
        let tips = UKOVLTips(presenter: self)
        keep.append(tips)
        row.caption("TipUIView: a tip in the page")
        row.add(tips.inlineHolder, fullWidth: true)
        row.caption("TipUIPopoverViewController: a tip that points at a button")
        row.add(tips.anchor)
        row.add(ukButton("New tips", id: "OVL-11-reset") { [weak tips] in tips?.newRound() })
        return row
    }

    // MARK: - OVL-14

    /// The permission alert, the share sheet, the photo, file and font pickers, Quick Look and
    /// the keyboard. Another process draws most of them: the app only learns the answer.
    func systemOverlaysRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-14",
            title: "System overlays",
            note: "Each of these is drawn by the system, some of them by another process. The app only learns the answer."
        )
        let overlays = UKOVLSystemOverlays(presenter: self)
        keep.append(overlays)
        overlays.build(into: row)
        return row
    }

    // MARK: - OVL-52

    /// The inspector column of `UISplitViewController`, new in iOS 26. It needs a split view,
    /// so it opens in a cover; on an iPhone the inspector is a sheet.
    func inspectorRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-52",
            title: "inspector",
            note: "On a wide window the inspector is a column at the trailing edge. On an iPhone it is a sheet."
        )
        if #available(iOS 26, *) {
            row.add(UKCoverButton("Open a split view with an inspector", id: "OVL-52-cover") {
                UKOVLInspectorSplitController().ukOVLPresentedInCatalog()
            })
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }
        return row
    }

    // MARK: - OVL-U01

    /// A second `UIWindow` at the alert level, over the whole app: sheets, alerts and the
    /// navigation bar included. It is not the key window, and takes touches only on the banner.
    func secondWindowRow() -> UKElementRow {
        let row = UKElementRow(
            id: "OVL-U01",
            title: "A window of the app's own",
            note: "The banner is in a second UIWindow of the same scene, at windowLevel alert. It stays over the app until it is closed."
        )
        let readout = UKReadout("windows of the scene: 1")
        row.add(ukButton("Show the banner window", id: "OVL-U01-open") { [weak self] in
            guard let scene = self?.view.window?.windowScene else { return }
            UKOVLBannerWindow.show(in: scene) {
                readout.text = "windows of the scene: \(scene.windows.filter { !$0.isHidden }.count)"
            }
            readout.text = "windows of the scene: \(scene.windows.filter { !$0.isHidden }.count)"
        })
        row.add(readout)
        return row
    }

    // MARK: - OVL-U02

    /// A toast: a view added to the key window itself, not to the screen, which leaves after
    /// two seconds. It is in the window's tree beside the screen's, over every screen.
    func toastRow() -> UKElementRow {
        let row = UKElementRow(id: "OVL-U02", title: "A toast in the window")
        let readout = UKReadout("toasts shown: 0")
        var count = 0
        row.add(ukButton("Show a toast", id: "OVL-U02-open") { [weak self] in
            guard let window = self?.view.window else { return }
            count += 1
            readout.text = "toasts shown: \(count)"
            UKOVLToast.show("Saved for later", in: window)
        })
        row.add(readout)
        return row
    }
}

// MARK: - OVL-11

/// One tip. `round` is part of its identity, so a new round is a tip the user has not closed.
private nonisolated struct SavedItemsTip: Tip {
    let place: String
    let round: Int

    var id: String { "uikit-catalog-saved-\(place)-\(round)" }
    var title: Text { Text("Save it for later") }
    var message: Text? { Text("Tap the heart to keep a product in your saved items.") }
    var image: Image? { Image(systemName: "heart") }
}

/// The two tips of OVL-11. Each follows its tip's `shouldDisplayUpdates`: the inline tip view
/// is in the row while its tip is to be shown, and the popover is presented while its tip is.
final class UKOVLTips {
    let inlineHolder = UIStackView([], spacing: 0)
    let anchor: UIButton
    private weak var presenter: UIViewController?
    private var round = 0
    private var armed = false
    private var inlineTask: Task<Void, Never>?
    private var popoverTask: Task<Void, Never>?
    private weak var popover: UIViewController?

    /// Sets TipKit up once, with a clean store and no waiting time between two tips. When the
    /// SwiftUI side set it up first, both calls fail, and the set-up it made holds.
    private static var ready = false
    private static func prepare() {
        guard !ready else { return }
        ready = true
        try? Tips.resetDatastore()
        try? Tips.configure([.displayFrequency(.immediate)])
    }

    init(presenter: UIViewController) {
        self.presenter = presenter
        var configuration = UIButton.Configuration.bordered()
        configuration.title = "Saved items"
        configuration.image = UIImage(systemName: "heart")
        configuration.imagePadding = 6
        anchor = UIButton(configuration: configuration)
        anchor.accessibilityIdentifier = "OVL-11-anchor"
        anchor.addAction(UIAction { [weak self] _ in self?.arm() }, for: .primaryActionTriggered)
        Self.prepare()
        followInline()
    }

    deinit {
        inlineTask?.cancel()
        popoverTask?.cancel()
    }

    func newRound() {
        round += 1
        armed = false
        popoverTask?.cancel()
        popover?.dismiss(animated: true)
        followInline()
    }

    private func followInline() {
        inlineTask?.cancel()
        let tip = SavedItemsTip(place: "inline", round: round)
        inlineTask = Task { [weak self] in
            for await shouldDisplay in tip.shouldDisplayUpdates {
                guard let self else { return }
                self.inlineHolder.arrangedSubviews.forEach { $0.removeFromSuperview() }
                if shouldDisplay {
                    let view = TipUIView(tip, arrowEdge: .bottom)
                    view.accessibilityIdentifier = "OVL-11-inline"
                    self.inlineHolder.addArrangedSubview(view)
                }
            }
        }
    }

    /// The popover tip opens by itself as soon as it may, so it is followed only after the
    /// button was tapped.
    private func arm() {
        guard !armed else { return }
        armed = true
        let tip = SavedItemsTip(place: "popover", round: round)
        popoverTask = Task { [weak self] in
            for await shouldDisplay in tip.shouldDisplayUpdates {
                guard let self else { return }
                if shouldDisplay, self.popover == nil {
                    let controller = TipUIPopoverViewController(tip, sourceItem: self.anchor)
                    controller.view.accessibilityIdentifier = "OVL-11-popover"
                    self.popover = controller
                    self.presenter?.ukOVLPresent(controller)
                } else if !shouldDisplay {
                    self.popover?.dismiss(animated: true)
                }
            }
        }
    }
}

// MARK: - OVL-14

/// The buttons of OVL-14 and the delegates of the pickers they open.
final class UKOVLSystemOverlays: NSObject, PHPickerViewControllerDelegate, UIDocumentPickerDelegate, UIFontPickerViewControllerDelegate, QLPreviewControllerDataSource {
    private weak var presenter: UIViewController?
    private let permission = UKReadout("notifications: not asked in this run")
    private let photo = UKReadout("photo picked: no")
    private let files = UKReadout("files picked: none")
    private let font = UKReadout("font picked: none")
    private let note = UITextField()

    /// A small text file of the app's own, written on first use, for Quick Look to show.
    private lazy var previewFile: URL = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rrmobile-catalog-receipt.txt")
        let text = "Receipt for order RR-10482\n\nWool coat, size M    $189.00\nCashmere scarf       $79.00\n\nTotal                $268.00\n"
        try? text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }()

    init(presenter: UIViewController) {
        self.presenter = presenter
    }

    func build(into row: UKElementRow) {
        row.caption("The permission alert. iOS shows it once; after that the answer comes back with no alert")
        row.add(button("Ask to send notifications", symbol: "bell", id: "OVL-14-permission") { [weak self] _ in
            Task { @MainActor in
                let granted = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
                self?.permission.text = "notifications: \(granted == true ? "allowed" : "not allowed")"
            }
        })
        row.add(permission)

        row.caption("UIActivityViewController: the share sheet")
        row.add(button("Share a product link", symbol: "square.and.arrow.up", id: "OVL-14-share") { [weak self] source in
            let share = UIActivityViewController(activityItems: [URL(string: "https://example.com/products/7")!], applicationActivities: nil)
            share.popoverPresentationController?.sourceView = source
            self?.presenter?.ukOVLPresent(share)
        })

        row.caption("PHPickerViewController. It needs no permission: the app gets only the photo that is picked, and this row does not load it")
        row.add(button("Pick a photo", symbol: "photo", id: "OVL-14-photos") { [weak self] _ in
            var configuration = PHPickerConfiguration()
            configuration.filter = .images
            configuration.selectionLimit = 1
            let picker = PHPickerViewController(configuration: configuration)
            picker.delegate = self
            self?.presenter?.ukOVLPresent(picker)
        })
        row.add(photo)

        row.caption("UIDocumentPickerViewController")
        row.add(button("Pick a file", symbol: "folder", id: "OVL-14-files") { [weak self] _ in
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .plainText, .image])
            picker.delegate = self
            self?.presenter?.ukOVLPresent(picker)
        })
        row.add(files)

        row.caption("UIFontPickerViewController")
        row.add(button("Pick a font", symbol: "textformat", id: "OVL-14-font") { [weak self] _ in
            let picker = UIFontPickerViewController()
            picker.delegate = self
            self?.presenter?.ukOVLPresent(UINavigationController(rootViewController: picker))
        })
        row.add(font)

        row.caption("QLPreviewController: a receipt the app wrote, shown by Quick Look")
        row.add(button("Preview a receipt", symbol: "doc.text.magnifyingglass", id: "OVL-14-preview") { [weak self] _ in
            let preview = QLPreviewController()
            preview.dataSource = self
            self?.presenter?.ukOVLPresent(preview)
        })

        row.caption("The keyboard")
        note.borderStyle = .roundedRect
        note.placeholder = "Tap to open the keyboard"
        note.font = UIFont.preferredFont(forTextStyle: .body)
        note.adjustsFontForContentSizeCategory = true
        note.accessibilityIdentifier = "OVL-14-keyboard"
        row.add(note, fullWidth: true)
    }

    private func button(_ title: String, symbol: String, id: String, action: @escaping (UIView) -> Void) -> UIButton {
        var configuration = UIButton.Configuration.bordered()
        configuration.title = title
        configuration.image = UIImage(systemName: symbol)
        configuration.imagePadding = 6
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = id
        button.addAction(UIAction { [weak button] _ in
            guard let button else { return }
            action(button)
        }, for: .primaryActionTriggered)
        return button
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        if !results.isEmpty { photo.text = "photo picked: yes" }
        picker.dismiss(animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        // Only the number of files is shown: their names are the user's own.
        files.text = "files picked: \(urls.count)"
    }

    func fontPickerViewControllerDidPickFont(_ viewController: UIFontPickerViewController) {
        font.text = "font picked: \(viewController.selectedFontDescriptor?.object(forKey: .family) as? String ?? "unknown")"
        viewController.dismiss(animated: true)
    }

    func fontPickerViewControllerDidCancel(_ viewController: UIFontPickerViewController) {
        viewController.dismiss(animated: true)
    }

    func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem {
        previewFile as NSURL
    }
}

// MARK: - OVL-52

/// A split view of two columns and an inspector: an order line, and the inspector that edits it.
@available(iOS 26, *)
final class UKOVLInspectorSplitController: UISplitViewController {
    private var quantity = 1
    private var gift = false
    private let readout = UKReadout()
    private let page = UKController()

    init() {
        super.init(style: .doubleColumn)
        modalPresentationStyle = .fullScreen
        preferredDisplayMode = .oneBesideSecondary
        minimumInspectorColumnWidth = 240
        preferredInspectorColumnWidth = 300
        maximumInspectorColumnWidth = 360
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-52-cover-screen"

        let sidebar = UKController()
        sidebar.title = "Order"
        sidebar.navigationItem.leftBarButtonItem = UKCloseButton.item(for: sidebar)
        sidebar.loadViewIfNeeded()
        let sidebarText = UKLabel("The first column. The order line and its inspector are in the second column and beside it.", style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        sidebar.view.addSubview(sidebarText)
        sidebarText.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            sidebarText.topAnchor.constraint(equalTo: sidebar.view.safeAreaLayoutGuide.topAnchor, constant: 16),
            sidebarText.leadingAnchor.constraint(equalTo: sidebar.view.layoutMarginsGuide.leadingAnchor),
            sidebarText.trailingAnchor.constraint(equalTo: sidebar.view.layoutMarginsGuide.trailingAnchor),
        ])

        page.title = "Order line"
        page.screenName = "uikit/catalog/OVL/OVL-52-cover"
        page.navigationItem.leftBarButtonItem = UKCloseButton.item(for: page)
        page.loadViewIfNeeded()
        page.view.accessibilityIdentifier = "OVL-52-page"
        let open = ukButton("Show the inspector", id: "OVL-52-open") { [weak self] in
            guard let self else { return }
            if isShowing(.inspector) { hide(.inspector) } else { show(.inspector) }
        }
        open.configuration?.image = UIImage(systemName: "sidebar.trailing")
        open.configuration?.imagePadding = 6
        let stack = UIStackView([UKLabel("Wool coat, size M", style: .titleMedium), readout, open], spacing: 12, alignment: .leading)
        page.view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: page.view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: page.view.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: page.view.layoutMarginsGuide.trailingAnchor),
        ])

        let inspector = UKOVLInspectorController(quantity: quantity, gift: gift) { [weak self] quantity, gift in
            self?.quantity = quantity
            self?.gift = gift
            self?.showValues()
        } close: { [weak self] in
            self?.hide(.inspector)
        }

        setViewController(sidebar, for: .primary)
        setViewController(page, for: .secondary)
        setViewController(UINavigationController(rootViewController: inspector), for: .inspector)
        showValues()
    }

    private func showValues() {
        readout.text = "quantity: \(quantity) · gift wrap: \(gift ? "yes" : "no")"
    }
}

/// The inspector of OVL-52: a stepper and a switch for the order line.
final class UKOVLInspectorController: UKController {
    private var quantity: Int
    private var gift: Bool
    private let changed: (Int, Bool) -> Void
    private let close: () -> Void

    init(quantity: Int, gift: Bool, changed: @escaping (Int, Bool) -> Void, close: @escaping () -> Void) {
        self.quantity = quantity
        self.gift = gift
        self.changed = changed
        self.close = close
        super.init(nibName: nil, bundle: nil)
        showsSettingsButton = false
        title = "Inspector"
        screenName = "uikit/catalog/OVL/OVL-52-inspector"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "OVL-52-inspector"
        let label = UKLabel("Quantity: \(quantity)", style: .bodyLarge)
        let stepper = UIStepper()
        stepper.minimumValue = 1
        stepper.maximumValue = 9
        stepper.value = Double(quantity)
        stepper.accessibilityIdentifier = "OVL-52-quantity"
        stepper.addAction(UIAction { [weak self, weak stepper, weak label] _ in
            guard let self, let stepper else { return }
            quantity = Int(stepper.value)
            label?.text = "Quantity: \(quantity)"
            changed(quantity, gift)
        }, for: .valueChanged)
        stepper.setContentHuggingPriority(.required, for: .horizontal)
        let quantityRow = UIStackView([label, stepper], axis: .horizontal, spacing: 12, alignment: .center)
        let giftRow = UKOVLToggleRow("Gift wrap", isOn: gift, id: "OVL-52-gift") { [weak self] on in
            guard let self else { return }
            gift = on
            changed(quantity, gift)
        }
        let closeButton = ukButton("Close", id: "OVL-52-close") { [weak self] in self?.close() }
        let stack = UIStackView([UKLabel("Order line", style: .titleSmall, color: UKTheme.onSurfaceVariant), quantityRow, giftRow, closeButton], spacing: 16, alignment: .fill)
        stack.setCustomSpacing(8, after: stack.arrangedSubviews[0])
        let holder = UIStackView([stack], spacing: 0, alignment: .fill)
        view.addSubview(holder)
        holder.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            holder.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            holder.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            holder.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
        ])
        closeButton.contentHorizontalAlignment = .leading
    }
}

// MARK: - OVL-U01

/// The second window of OVL-U01. It covers the scene but takes touches only on its banner, so
/// the app under it goes on working. It follows the settings panel by itself: the app's window
/// gives its settings to the views in it only.
final class UKOVLBannerWindow: UIWindow {
    private static var current: UKOVLBannerWindow?
    private let banner = UIView()
    private var observer: UKObserver?

    static func show(in scene: UIWindowScene, closed: @escaping () -> Void) {
        guard current == nil else { return }
        let window = UKOVLBannerWindow(windowScene: scene)
        window.windowLevel = .alert
        window.tintColor = .systemBlue
        window.build(closed: closed)
        window.isHidden = false
        current = window
    }

    private func build(closed: @escaping () -> Void) {
        let root = UIViewController()
        root.view.backgroundColor = .clear
        rootViewController = root
        accessibilityIdentifier = "OVL-U01-window"

        banner.backgroundColor = UKTheme.inverseSurface
        banner.layer.cornerRadius = Radius.medium
        banner.layer.cornerCurve = .continuous
        banner.accessibilityIdentifier = "OVL-U01-banner"
        let icon = UIImageView(image: UIImage(systemName: "macwindow.on.rectangle"))
        icon.tintColor = UKTheme.accentOnInverse
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let text = UKLabel("This banner is in a second window, over everything the app shows.", style: .bodyMedium, color: UKTheme.inverseOnSurface)
        var close = UIButton.Configuration.plain()
        close.title = "Close"
        close.baseForegroundColor = UKTheme.accentOnInverse
        let closeButton = UIButton(configuration: close, primaryAction: UIAction { [weak self] _ in
            self?.isHidden = true
            Self.current = nil
            closed()
        })
        closeButton.accessibilityIdentifier = "OVL-U01-close"
        closeButton.setContentHuggingPriority(.required, for: .horizontal)
        closeButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        let row = UIStackView([icon, text, closeButton], axis: .horizontal, spacing: 12, alignment: .center).ukOVLStacksAtAccessibilitySizes()
        banner.addSubview(row)
        row.pin(to: banner, insets: NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 8))
        root.view.addSubview(banner)
        banner.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            banner.topAnchor.constraint(equalTo: root.view.safeAreaLayoutGuide.topAnchor, constant: 8),
            banner.leadingAnchor.constraint(equalTo: root.view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            banner.trailingAnchor.constraint(equalTo: root.view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
        ])
        observer = UKObserver { [weak self] in
            guard let self else { return }
            let settings = AppSettings.shared
            switch settings.themeMode {
            case .system: overrideUserInterfaceStyle = .unspecified
            case .light: overrideUserInterfaceStyle = .light
            case .dark: overrideUserInterfaceStyle = .dark
            }
            if let size = settings.textSize {
                traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(size)
            } else {
                traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
            }
            let attribute: UISemanticContentAttribute = settings.rightToLeft ? .forceRightToLeft : .unspecified
            func update(_ view: UIView) {
                view.semanticContentAttribute = attribute
                view.subviews.forEach(update)
                view.setNeedsLayout()
            }
            update(banner)
        }
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let view = super.hitTest(point, with: event)
        return view?.isDescendant(of: banner) == true ? view : nil
    }
}

// MARK: - OVL-U02

/// The toast of OVL-U02: a label in a capsule, added to the window over every screen. It
/// fades in, stays two seconds and fades out.
enum UKOVLToast {
    static func show(_ text: String, in window: UIWindow) {
        let toast = UIView()
        toast.accessibilityIdentifier = "OVL-U02-toast"
        toast.backgroundColor = UKTheme.inverseSurface
        toast.layer.cornerRadius = Radius.large
        toast.layer.cornerCurve = .continuous
        let label = UKLabel(text, style: .labelLarge, color: UKTheme.inverseOnSurface)
        label.textAlignment = .center
        toast.addSubview(label)
        label.pin(to: toast, insets: NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
        window.addSubview(toast)
        toast.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            toast.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            toast.bottomAnchor.constraint(equalTo: window.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            toast.leadingAnchor.constraint(greaterThanOrEqualTo: window.leadingAnchor, constant: 24),
        ])
        toast.alpha = 0
        UIView.animate(withDuration: 0.2) {
            toast.alpha = 1
        } completion: { _ in
            UIView.animate(withDuration: 0.3, delay: 2) {
                toast.alpha = 0
            } completion: { _ in
                toast.removeFromSuperview()
            }
        }
    }
}
