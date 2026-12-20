import UIKit

/// The frame of one section of the UIKit catalog: the navigation bar and one scrolling column of
/// rows. A section subclasses it, adopts `UKCatalogSection`, and adds its rows in `buildRows()`.
///
/// The column sets no text color, and the page's tint is the system's blue: a sample that says
/// nothing about its color shows the system's own, which is what a row about a system control
/// must show. The settings button keeps the app's ink.
class UKSectionController: UKController {
    let sectionTitle: String
    let code: String

    let scrollView = UIScrollView()
    /// The column the rows go in.
    let column = UIStackView([], spacing: 0)

    init(title: String, code: String) {
        sectionTitle = title
        self.code = code
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = sectionTitle
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/catalog/\(code)"
        view.accessibilityIdentifier = code
        view.tintColor = .systemBlue

        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)
        scrollView.pin(to: view)
        scrollView.addSubview(column)
        column.pin(to: scrollView.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 32, trailing: 24))
        column.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -48).isActive = true
        buildRows()
    }

    /// Adds the section's rows with `add(_:)`.
    func buildRows() {}

    /// Adds a row at the end of the column.
    func add(_ row: UKElementRow) {
        column.addArrangedSubview(row)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // "-startRoute uikit/catalog/INP/INP-09" opens the section on that row.
        guard let target = UKRouter.shared.scrollTarget else { return }
        UKRouter.shared.scrollTarget = nil
        guard let row = column.arrangedSubviews.first(where: { $0.accessibilityIdentifier == target }) else { return }
        view.layoutIfNeeded()
        let top = row.convert(row.bounds, to: scrollView).minY - scrollView.adjustedContentInset.top
        let limit = max(0, scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom)
        scrollView.setContentOffset(CGPoint(x: 0, y: min(max(top, -scrollView.adjustedContentInset.top), limit)), animated: true)
    }
}

/// The frame of a screen that one catalog row opens: a row that needs a navigation bar, a search
/// field or a toolbar of its own. A row's screen subclasses it.
class UKDemoController: UKController {
    /// The ID of the row's screen, such as "INP-12-always".
    let demoID: String

    init(title: String, id: String, largeTitle: Bool = false) {
        demoID = id
        super.init(nibName: nil, bundle: nil)
        self.title = title
        navigationItem.largeTitleDisplayMode = largeTitle ? .always : .never
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/catalog/\(demoID.prefix(3))/\(demoID)"
        view.accessibilityIdentifier = "\(demoID)-screen"
        view.tintColor = .systemBlue
    }
}
