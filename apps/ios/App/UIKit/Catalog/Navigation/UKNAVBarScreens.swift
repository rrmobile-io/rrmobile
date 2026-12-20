import SwiftUI
import UIKit

// The screens that rows of section NAV push onto the UIKit side's own navigation stack. Each
// shows one thing about the bars around a screen. The settings button is on all of them, as a
// trailing item. A screen that changes the stack's shared bar or toolbar puts it back as it
// leaves.

/// A screen of the section that may show a large title. A large title shows only when the
/// navigation bar prefers large titles, and the UIKit side's shared bar does not, so the screen
/// turns the preference on while it shows and puts it back as it leaves.
class UKNAVLargeTitleScreen: UKDemoController {
    private var barPreferredLargeTitles: Bool?

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard let bar = navigationController?.navigationBar else { return }
        if barPreferredLargeTitles == nil { barPreferredLargeTitles = bar.prefersLargeTitles }
        bar.prefersLargeTitles = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if let barPreferredLargeTitles {
            navigationController?.navigationBar.prefersLargeTitles = barPreferredLargeTitles
        }
    }
}

/// The catalog's blue on bar items of the screen's own: the shared bar's tint is the app's ink,
/// which bar items take unless they have a tint of their own.
func ukNAVTinted(_ items: [UIBarButtonItem]) -> [UIBarButtonItem] {
    items.forEach { $0.tintColor = .systemBlue }
    return items
}

// MARK: - NAV-01-bar

/// The navigation bar: a title, inline or large, a leading and a trailing item, the back button
/// that the next screen gets from this one, and appearances of the screen's own.
final class UKNAVBarController: UKNAVLargeTitleScreen {
    private var taps = 0
    private let tapsLine = UKNAVValueLine("Taps on Edit and Add", value: "0", id: "NAV-01-taps")
    private lazy var edit = UIBarButtonItem(title: "Edit", primaryAction: UIAction { [weak self] _ in self?.tap() })
    private lazy var add = UIBarButtonItem(image: UIImage(systemName: "plus"), primaryAction: UIAction { [weak self] _ in self?.tap() })

    init() {
        super.init(title: "Orders", id: "NAV-01-bar")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        edit.accessibilityIdentifier = "NAV-01-edit"
        add.accessibilityIdentifier = "NAV-01-add"
        add.accessibilityLabel = "Add"
        navigationItem.leftItemsSupplementBackButton = true
        _ = ukNAVTinted([edit, add])
        navigationItem.leftBarButtonItem = edit
        navigationItem.rightBarButtonItems = [navigationItem.rightBarButtonItem, add].compactMap { $0 }
        navigationItem.backButtonTitle = "Orders list"

        let large = UKOVLToggleRow("Large title", isOn: false, id: "NAV-01-large") { [weak self] on in
            self?.navigationItem.largeTitleDisplayMode = on ? .always : .never
        }
        let leading = UKOVLToggleRow("A leading item", isOn: true, id: "NAV-01-leading") { [weak self] on in
            guard let self else { return }
            navigationItem.setLeftBarButton(on ? edit : nil, animated: true)
        }
        let back = UISegmentedControl(items: ["Default", "Generic", "Minimal"])
        back.selectedSegmentIndex = 0
        back.accessibilityIdentifier = "NAV-01-back-mode"
        back.addAction(UIAction { [weak self, weak back] _ in
            let modes: [UINavigationItem.BackButtonDisplayMode] = [.default, .generic, .minimal]
            self?.navigationItem.backButtonDisplayMode = modes[back?.selectedSegmentIndex ?? 0]
        }, for: .valueChanged)
        let appearance = UISegmentedControl(items: ["The system's", "The screen's own"])
        appearance.selectedSegmentIndex = 0
        appearance.accessibilityIdentifier = "NAV-01-appearance"
        appearance.addAction(UIAction { [weak self, weak appearance] _ in
            self?.useOwnAppearance(appearance?.selectedSegmentIndex == 1)
        }, for: .valueChanged)

        ukNAVInstall(UKNAVTable([
            .init(
                footer: "The title is the controller's title. Edit is a leading item, beside the back button. Add and the settings button are trailing items. A large title that is turned on here starts collapsed: pull the list down to see it.",
                rows: [.view(large), .view(leading), .view(tapsLine)]
            ),
            .init(
                header: "The back button of the next screen",
                footer: "This screen's backButtonTitle is \"Orders list\". backButtonDisplayMode says how much of it the next screen shows.",
                rows: [.view(back), .link("Open an order", id: "NAV-01-next") { [weak self] in
                    let next = UKController()
                    next.title = "Order RR-10493"
                    next.view.accessibilityIdentifier = "NAV-01-next-screen"
                    next.screenName = "uikit/catalog/NAV/NAV-01-bar/next"
                    next.navigationItem.largeTitleDisplayMode = .never
                    self?.navigationController?.pushViewController(next, animated: true)
                }]
            ),
            .init(
                header: "UINavigationBarAppearance",
                footer: "The screen's own: standardAppearance has the accent's container color once rows are under the bar, and scrollEdgeAppearance is transparent while the list is at its top.",
                rows: [.view(appearance)]
            ),
            .init(header: "Rows to scroll", rows: UKNAVTable.orderRows()),
        ]))
    }

    private func tap() {
        taps += 1
        tapsLine.value = "\(taps)"
    }

    private func useOwnAppearance(_ own: Bool) {
        guard own else {
            navigationItem.standardAppearance = nil
            navigationItem.scrollEdgeAppearance = nil
            navigationItem.compactAppearance = nil
            return
        }
        let standard = UINavigationBarAppearance()
        standard.configureWithOpaqueBackground()
        standard.backgroundColor = UKTheme.accentContainer
        standard.titleTextAttributes = [.foregroundColor: UKTheme.onAccentContainer]
        standard.largeTitleTextAttributes = [.foregroundColor: UKTheme.onAccentContainer]
        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        navigationItem.standardAppearance = standard
        navigationItem.compactAppearance = standard
        navigationItem.scrollEdgeAppearance = edge
    }
}

// MARK: - NAV-02-menu

/// A title with a menu behind it, a subtitle on iOS 26, a prompt above the title and a large title.
final class UKNAVTitleMenuController: UKNAVLargeTitleScreen {
    private var folder = "All orders"
    private let folders = ["All orders", "Delivered", "Returns"]
    private let showing = UKNAVValueLine("Showing", value: "All orders", id: "NAV-02-folder")

    init() {
        super.init(title: "All orders", id: "NAV-02-menu")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(iOS 26, *) {
            navigationItem.subtitle = "12 orders, 3 returned"
        }
        navigationItem.titleMenuProvider = { [weak self] suggested in
            guard let self else { return nil }
            let picker = UIMenu(title: "Folder", options: [.displayInline, .singleSelection], children: folders.map { name in
                UIAction(title: name, state: name == self.folder ? .on : .off) { [weak self] _ in self?.pick(name) }
            })
            let export = UIAction(title: "Export the list", image: UIImage(systemName: "square.and.arrow.up")) { _ in }
            return UIMenu(children: [picker, UIMenu(options: .displayInline, children: [export])] + suggested)
        }
        let prompt = UKOVLToggleRow("A prompt above the title", isOn: false, id: "NAV-02-prompt") { [weak self] on in
            self?.navigationItem.prompt = on ? "Pick a folder from the title" : nil
        }
        let large = UKOVLToggleRow("Large title", isOn: false, id: "NAV-02-large") { [weak self] on in
            self?.navigationItem.largeTitleDisplayMode = on ? .always : .never
        }
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "Tap the title: titleMenuProvider puts a menu behind it. The line under the title is the subtitle, which needs iOS 26. A prompt is a line of its own above the title, and makes the bar taller.",
                rows: [.view(showing), .view(prompt), .view(large)]
            ),
            .init(header: "Rows", rows: UKNAVTable.orderRows(12)),
        ]))
    }

    private func pick(_ name: String) {
        folder = name
        title = name
        showing.value = name
    }
}

// MARK: - NAV-02-principal

/// A view of the app's own as the title: `titleView`, read by VoiceOver as one element.
final class UKNAVTitleViewController: UKDemoController {
    init() {
        super.init(title: "Order RR-10482", id: "NAV-02-principal")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let icon = UIImageView(image: UIImage(systemName: "shippingbox.fill"))
        icon.tintColor = UKTheme.accent
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let name = UILabel()
        name.text = "RR-10482"
        name.font = UIFont.preferredFont(forTextStyle: .headline)
        name.adjustsFontForContentSizeCategory = true
        name.textColor = .label
        let detail = UILabel()
        detail.text = "Arrives today"
        detail.font = UIFont.preferredFont(forTextStyle: .caption1)
        detail.adjustsFontForContentSizeCategory = true
        detail.textColor = .secondaryLabel
        let titleView = UIStackView([icon, UIStackView([name, detail], spacing: 0)], axis: .horizontal, spacing: 8, alignment: .center)
        titleView.isAccessibilityElement = true
        titleView.accessibilityLabel = "RR-10482, arrives today"
        titleView.accessibilityTraits = .header
        titleView.accessibilityIdentifier = "NAV-02-principal-title"
        navigationItem.titleView = titleView
        ukNAVInstall(UKNAVTable([
            .init(rows: [.text("The title of this screen is a view of the app's own, the navigation item's titleView: a symbol, a name and a second line.")]),
            .init(header: "Rows", rows: UKNAVTable.orderRows(12)),
        ]))
    }
}

// MARK: - NAV-03-bars

/// Bars that react to scrolling: the bar's background at the scroll edge and under rows, a bar
/// that hides, bars that hide on a swipe, and on iOS 26 the scroll edge effect.
final class UKNAVReactingBarsController: UKNAVLargeTitleScreen {
    private let table = UKNAVTable([])

    init() {
        super.init(title: "Bars", id: "NAV-03-bars", largeTitle: true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let background = UISegmentedControl(items: ["Automatic", "Shown", "Hidden"])
        background.selectedSegmentIndex = 0
        background.accessibilityIdentifier = "NAV-03-background"
        background.addAction(UIAction { [weak self, weak background] _ in
            self?.setBackground(background?.selectedSegmentIndex ?? 0)
        }, for: .valueChanged)
        let hide = UKOVLToggleRow("Hide the navigation bar", isOn: false, id: "NAV-03-hide") { [weak self] on in
            self?.navigationController?.setNavigationBarHidden(on, animated: true)
        }
        let swipe = UKOVLToggleRow("Hide the bars on a swipe", isOn: false, id: "NAV-03-swipe") { [weak self] on in
            self?.navigationController?.hidesBarsOnSwipe = on
            if !on { self?.navigationController?.setNavigationBarHidden(false, animated: true) }
        }
        var rows: [UKNAVTable.Row] = [.view(background), .view(hide), .view(swipe)]
        if #available(iOS 26, *) {
            let edge = UISegmentedControl(items: ["Automatic", "Soft", "Hard", "Hidden"])
            edge.selectedSegmentIndex = 0
            edge.accessibilityIdentifier = "NAV-03-edge"
            edge.addAction(UIAction { [weak self, weak edge] _ in
                guard let self, let edge else { return }
                let effect = table.topEdgeEffect
                effect.isHidden = edge.selectedSegmentIndex == 3
                switch edge.selectedSegmentIndex {
                case 1: effect.style = .soft
                case 2: effect.style = .hard
                default: effect.style = .automatic
                }
            }, for: .valueChanged)
            rows.append(.view(UIStackView([UKLabel("Scroll edge effect", style: .bodyMedium, color: .secondaryLabel), edge], spacing: 6, alignment: .leading)))
        }
        table.sections = [
            .init(
                footer: "Scroll: the large title shrinks into the bar. The bar's background has the accent's container color, shown once rows are under it, always shown, or never. hidesBarsOnSwipe hides the bar while a swipe goes up the list. On iOS 26 the scroll edge effect fades or cuts the rows under the bar.",
                rows: rows
            ),
            .init(header: "Rows to scroll", rows: UKNAVTable.orderRows(40)),
        ]
        ukNAVInstall(table)
        setBackground(0)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // The bar belongs to the whole stack: the next screen gets it back as it was.
        navigationController?.hidesBarsOnSwipe = false
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    private func setBackground(_ index: Int) {
        let colored = UINavigationBarAppearance()
        colored.configureWithOpaqueBackground()
        colored.backgroundColor = UKTheme.accentContainer
        colored.titleTextAttributes = [.foregroundColor: UKTheme.onAccentContainer]
        colored.largeTitleTextAttributes = [.foregroundColor: UKTheme.onAccentContainer]
        let clear = UINavigationBarAppearance()
        clear.configureWithTransparentBackground()
        switch index {
        case 1:
            navigationItem.standardAppearance = colored
            navigationItem.scrollEdgeAppearance = colored
        case 2:
            navigationItem.standardAppearance = clear
            navigationItem.scrollEdgeAppearance = clear
        default:
            navigationItem.standardAppearance = colored
            navigationItem.scrollEdgeAppearance = clear
        }
        navigationItem.compactAppearance = navigationItem.standardAppearance
    }
}

// MARK: - NAV-04-overflow

/// More bar items than fit: a group of two, a fixed space, and items in the overflow menu.
final class UKNAVOverflowController: UKDemoController {
    private let last = UKNAVValueLine("Last action", value: "none", id: "NAV-04-last")

    init() {
        super.init(title: "Items", id: "NAV-04-overflow")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        func item(_ title: String, _ symbol: String, id: String) -> UIBarButtonItem {
            let item = UIBarButtonItem(title: title, image: UIImage(systemName: symbol), primaryAction: UIAction { [weak self] _ in self?.last.value = title })
            item.accessibilityIdentifier = id
            item.tintColor = .systemBlue
            return item
        }
        let settings = navigationItem.rightBarButtonItem
        let share = item("Share", "square.and.arrow.up", id: "NAV-04-share")
        let favorite = item("Favorite", "heart", id: "NAV-04-favorite")
        let add = item("Add", "plus", id: "NAV-04-add")
        // Share and Favorite are one group; when the bar is short of room, the group folds
        // into its representative item, a button with a menu of both.
        let group = UIBarButtonItemGroup(barButtonItems: [share, favorite], representativeItem: UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle")))
        var groups = [group]
        if #available(iOS 26, *) {
            groups.append(UIBarButtonItemGroup(barButtonItems: [.fixedSpace()], representativeItem: nil))
        }
        groups.append(UIBarButtonItemGroup(barButtonItems: [add], representativeItem: nil))
        if let settings {
            // On an iPhone the bar has no room for this group: it goes to the overflow menu,
            // where an item shows its title.
            settings.title = "Settings"
            groups.append(UIBarButtonItemGroup(barButtonItems: [settings], representativeItem: nil))
        }
        navigationItem.trailingItemGroups = groups
        // Sort, Filter and Select are in the overflow menu, behind the button the bar adds.
        navigationItem.additionalOverflowItems = UIDeferredMenuElement.uncached { [weak self] completion in
            completion(["Sort", "Filter", "Select"].enumerated().map { index, title in
                UIAction(title: title, image: UIImage(systemName: ["arrow.up.arrow.down", "line.3.horizontal.decrease", "checkmark.circle"][index])) { [weak self] _ in
                    self?.last.value = title
                }
            })
        }
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "Share and Favorite are one UIBarButtonItemGroup. From iOS 26 a fixed space sets Add apart from them. Sort, Filter and Select are additionalOverflowItems: they live in the menu behind the last button. The bar is crowded on purpose: the title gives way first.",
                rows: [.view(last)]
            ),
            .init(header: "Rows", rows: UKNAVTable.orderRows(12)),
        ]))
    }
}

// MARK: - NAV-05-bottom

/// The navigation controller's own toolbar, filled from the screen's `toolbarItems`: image
/// items, a text item, a fixed space and flexible spaces.
final class UKNAVBottomBarController: UKDemoController {
    private let last = UKNAVValueLine("Last action", value: "none", id: "NAV-05-last")

    init() {
        super.init(title: "Bottom bar", id: "NAV-05-bottom")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        func item(_ title: String, _ symbol: String?, id: String) -> UIBarButtonItem {
            let action = UIAction { [weak self] _ in self?.last.value = title }
            let item = symbol.map { UIBarButtonItem(image: UIImage(systemName: $0), primaryAction: action) } ?? UIBarButtonItem(title: title, primaryAction: action)
            item.accessibilityLabel = title
            item.accessibilityIdentifier = id
            item.tintColor = .systemBlue
            return item
        }
        toolbarItems = [
            item("Filter", "line.3.horizontal.decrease", id: "NAV-05-filter"),
            .fixedSpace(16),
            item("Sort", nil, id: "NAV-05-sort"),
            .flexibleSpace(),
            item("New order", "square.and.pencil", id: "NAV-05-new"),
        ]
        ukNAVInstall(UKNAVTable([
            .init(
                footer: "The bar below is the navigation controller's toolbar. Filter and New order are image items, Sort is a text item; a fixed space and a flexible space keep them apart. The list scrolls under them.",
                rows: [.view(last)]
            ),
            .init(header: "Rows to scroll", rows: UKNAVTable.orderRows(40)),
        ]))
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setToolbarHidden(false, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setToolbarHidden(true, animated: animated)
    }
}

// MARK: - NAV-20-zoom

/// A grid of photos. A tap pushes the photo's own screen; from iOS 18 the photo grows into it
/// with the zoom transition (`preferredTransition`), and shrinks back when the screen is popped.
final class UKNAVZoomController: UKDemoController {
    private let products = Array(ShopData.products.prefix(8))
    private var tiles: [Int: UIView] = [:]

    init() {
        super.init(title: "Zoom", id: "NAV-20-zoom")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.pin(to: view)
        let note = UKLabel("Tap a photo. From iOS 18 it grows into the screen it opens, and that screen shrinks back into it; before that the screen is pushed from the side.", style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let buttons: [UIView] = products.map { product in
            let photo = UKOVLRemoteImageView(product.photos[0], contentMode: .scaleAspectFit)
            photo.isUserInteractionEnabled = false
            let button = UKPressableControl()
            button.backgroundColor = UKTheme.surfaceContainerHigh
            button.layer.cornerRadius = Radius.medium
            button.layer.cornerCurve = .continuous
            button.clipsToBounds = true
            button.addSubview(photo)
            photo.pin(to: button)
            button.heightAnchor.constraint(equalTo: button.widthAnchor).isActive = true
            button.isAccessibilityElement = true
            button.accessibilityLabel = product.name
            button.accessibilityTraits = .button
            button.accessibilityIdentifier = "NAV-20-photo-\(product.number)"
            button.addAction(UIAction { [weak self] _ in self?.open(product) }, for: .primaryActionTriggered)
            tiles[product.number] = button
            return button
        }
        let lines = stride(from: 0, to: buttons.count, by: 2).map { index in
            UIStackView(Array(buttons[index..<min(index + 2, buttons.count)]), axis: .horizontal, spacing: 12, distribution: .fillEqually)
        }
        let column = UIStackView([note] + lines, spacing: 12)
        scroll.addSubview(column)
        column.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 24, bottom: 24, trailing: 24))
        column.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48).isActive = true
    }

    private func open(_ product: Product) {
        let screen = UKNAVZoomedPhotoController(product: product)
        if #available(iOS 18, *) {
            screen.preferredTransition = .zoom { [weak self] _ in self?.tiles[product.number] }
        }
        navigationController?.pushViewController(screen, animated: true)
    }
}

/// The screen a photo of NAV-20-zoom opens.
final class UKNAVZoomedPhotoController: UKController {
    private let product: Product

    init(product: Product) {
        self.product = product
        super.init(nibName: nil, bundle: nil)
        title = product.name
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/NAV/NAV-20-zoom/\(product.number)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityIdentifier = "NAV-20-zoomed"
        let photo = UKOVLRemoteImageView(product.photos[0], contentMode: .scaleAspectFit)
        photo.heightAnchor.constraint(equalTo: photo.widthAnchor).isActive = true
        let name = UKLabel(product.name, style: .headlineSmall)
        let brand = UKLabel(product.brand, style: .bodyMedium, color: UKTheme.onSurfaceVariant)
        let texts = UIStackView([name, brand], spacing: 4)
        let column = UIStackView([photo, UKPaddingView(texts, insets: NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))], spacing: 12)
        view.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            column.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }
}

// MARK: - NAV-21

/// A SwiftUI screen pushed onto the UIKit stack in a `UIHostingController`: UIKit draws the
/// navigation bar, SwiftUI everything under it. The recorder is to see a hosting view in a
/// UIKit screen, and the screen's toolkit is SwiftUI while it shows.
final class UKNAVHostingController: UIHostingController<AnyView> {
    init() {
        super.init(rootView: AnyView(
            UKNAVSwiftUIScreen()
                .catalogTint()
                .appEnvironment()
                .environment(AppSettings.shared)
        ))
        title = "A SwiftUI screen"
        navigationItem.largeTitleDisplayMode = .never
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        view.accessibilityIdentifier = "NAV-21-screen"
        navigationItem.rightBarButtonItem = UKSettingsButton.item(for: self)
    }
}

/// The SwiftUI view of NAV-21: the one place in this section where SwiftUI is on the screen.
struct UKNAVSwiftUIScreen: View {
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "swift")
                .font(.largeTitle)
                .foregroundStyle(Theme.accent)
            Text("This screen is a SwiftUI view in a UIHostingController. UIKit pushed it onto its own navigation stack, and UIKit's back button pops it.")
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurface)
                .multilineTextAlignment(.center)
            Button("Count a tap") {
                taps += 1
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("NAV-21-count")
            Text("taps: \(taps)")
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .screenName("uikit/catalog/NAV/NAV-21-swiftui")
    }
}
