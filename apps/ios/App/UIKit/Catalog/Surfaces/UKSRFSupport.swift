import UIKit

// The views the rows of the Surfaces section share, and that the Layout, Lists and Progress
// sections use too: a view whose layer colors follow the theme, a gradient, the made-up picture
// that materials and glass blur, a table of fixed cells, and what a screen needs when it cannot
// be a `UKController`.

/// A view whose layer colors follow the theme. A layer holds a `CGColor`, which does not change
/// when the theme does, so the view sets the colors again each time the appearance changes.
class UKSRFLayerView: UIView {
    /// The color of `layer.borderColor`.
    var borderColor: UIColor? {
        didSet { applyLayerColors() }
    }

    /// The color of `layer.shadowColor`.
    var shadowColor: UIColor? {
        didSet { applyLayerColors() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKSRFLayerView, _: UITraitCollection) in
            view.applyLayerColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Sets the layer's colors for the current appearance. A subclass with layers of its own
    /// overrides it and calls super.
    func applyLayerColors() {
        layer.borderColor = borderColor?.resolvedColor(with: traitCollection).cgColor
        layer.shadowColor = shadowColor?.resolvedColor(with: traitCollection).cgColor
    }
}

/// A view drawn by a `CAGradientLayer`: its own layer is the gradient, so the recorder finds the
/// gradient on the view itself. It follows the theme and the layout direction.
final class UKSRFGradientView: UKSRFLayerView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradient: CAGradientLayer { layer as! CAGradientLayer }
    private let colors: [UIColor]
    private let diagonal: Bool
    /// True for a gradient from the top to the bottom.
    var isVertical = false {
        didSet { setNeedsLayout() }
    }

    /// True to round the ends into a capsule, whatever the height.
    var isCapsule = false {
        didSet { setNeedsLayout() }
    }

    /// A gradient from the leading edge to the trailing one, or from the top leading corner to
    /// the bottom trailing one.
    init(_ colors: [UIColor], diagonal: Bool = false) {
        self.colors = colors
        self.diagonal = diagonal
        super.init(frame: .zero)
        applyLayerColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func applyLayerColors() {
        super.applyLayerColors()
        gradient.colors = colors.map { $0.resolvedColor(with: traitCollection).cgColor }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let rightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if isVertical {
            gradient.startPoint = CGPoint(x: 0.5, y: 0)
            gradient.endPoint = CGPoint(x: 0.5, y: 1)
        } else {
            gradient.startPoint = CGPoint(x: rightToLeft ? 1 : 0, y: diagonal ? 0 : 0.5)
            gradient.endPoint = CGPoint(x: rightToLeft ? 0 : 1, y: diagonal ? 1 : 0.5)
        }
        if isCapsule {
            layer.cornerRadius = bounds.height / 2
        }
    }
}

/// A made-up picture for materials and glass to blur: a gradient, stripes, two circles and a
/// line of large text. It is built from views and layers, not drawn, so the recorder sees each
/// part. It is the same picture as the SwiftUI side's.
final class UKSRFBackdropView: UIView {
    private let gradient = UKSRFGradientView([.systemOrange, .systemPink, .systemPurple, .systemBlue], diagonal: true)
    private let stripes = UIView()
    private let sun = UIView()
    private let dot = UIView()
    private let word = UILabel()

    init() {
        super.init(frame: .zero)
        clipsToBounds = true
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        addSubview(gradient)
        for _ in 0..<9 {
            let stripe = UIView()
            stripe.backgroundColor = UIColor.white.withAlphaComponent(0.35)
            stripes.addSubview(stripe)
        }
        addSubview(stripes)
        sun.backgroundColor = .systemYellow
        dot.backgroundColor = .black
        addSubview(sun)
        addSubview(dot)
        word.text = "SALE"
        word.font = .systemFont(ofSize: 64, weight: .black)
        word.textColor = .white
        addSubview(word)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        // Nine stripes of 10 points, 18 apart, turned by 24 degrees and made 1.6 times larger.
        let width = CGFloat(9 * 10 + 8 * 18)
        stripes.transform = .identity
        stripes.bounds = CGRect(x: 0, y: 0, width: width, height: max(bounds.height, 1))
        stripes.center = center
        for (index, stripe) in stripes.subviews.enumerated() {
            stripe.frame = CGRect(x: CGFloat(index) * 28, y: 0, width: 10, height: stripes.bounds.height)
        }
        stripes.transform = CGAffineTransform(rotationAngle: 24 * .pi / 180).scaledBy(x: 1.6, y: 1.6)
        sun.bounds = CGRect(x: 0, y: 0, width: 90, height: 90)
        sun.layer.cornerRadius = 45
        sun.center = CGPoint(x: center.x - 90, y: center.y - 30)
        dot.bounds = CGRect(x: 0, y: 0, width: 60, height: 60)
        dot.layer.cornerRadius = 30
        dot.center = CGPoint(x: center.x + 100, y: center.y + 40)
        word.sizeToFit()
        word.center = center
    }
}

/// A table of fixed cells inside a catalog row. Each cell is made once and kept, as the static
/// cells of a storyboard are, so a sample can change a cell it holds.
final class UKSRFStaticTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    struct Section {
        var header: String?
        var footer: String?
        var cells: [UITableViewCell]
    }

    var sections: [Section]
    /// Called when a row is tapped. The row is deselected again unless `keepsSelection` is true.
    var onSelect: ((IndexPath) -> Void)?
    /// Called when the detail button of a row is tapped.
    var onAccessoryButton: ((IndexPath) -> Void)?
    var keepsSelection = false
    /// Called when a chosen row is tapped again in a table that allows many chosen rows.
    var onDeselect: ((IndexPath) -> Void)?
    /// Says which rows can be chosen. Every row can when it is nil.
    var canSelect: ((IndexPath) -> Bool)?
    /// When set, each header is a `UITableViewHeaderFooterView` with this content configuration,
    /// in place of the one the table makes from a title.
    var headerConfiguration: UIListContentConfiguration?
    /// The same for the footers.
    var footerConfiguration: UIListContentConfiguration?

    init(style: UITableView.Style, sections: [Section]) {
        self.sections = sections
        super.init(frame: .zero, style: style)
        dataSource = self
        delegate = self
        // A plain table adds space above each header; a row of the catalog has its own.
        if style == .plain { sectionHeaderTopPadding = 0 }
        // The cells are made before the table is on screen, and are first measured with the
        // text size they had then. Once they are in the table, and when the text size changes,
        // the table asks them for their heights again.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (table: UKSRFStaticTable, _: UITraitCollection) in
            table.measureAgain()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { measureAgain() }
    }

    private func measureAgain() {
        DispatchQueue.main.async { [weak self] in self?.reloadData() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].cells.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        sections[indexPath.section].cells[indexPath.row]
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].header
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        sections[section].footer
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        headerFooter(sections[section].header, configuration: headerConfiguration)
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        headerFooter(sections[section].footer, configuration: footerConfiguration)
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        sections[section].header == nil ? emptyHeight : UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        sections[section].footer == nil ? emptyHeight : UITableView.automaticDimension
    }

    /// No header: a plain table leaves no space, a grouped one a little between its sections.
    private var emptyHeight: CGFloat {
        style == .plain ? 0 : 12
    }

    private func headerFooter(_ text: String?, configuration: UIListContentConfiguration?) -> UIView? {
        guard let text, var content = configuration else { return nil }
        let view = UITableViewHeaderFooterView(reuseIdentifier: nil)
        content.text = text
        view.contentConfiguration = content
        return view
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        canSelect?(indexPath) ?? true
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        canSelect?(indexPath) ?? true ? indexPath : nil
    }

    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        onDeselect?(indexPath)
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if !keepsSelection {
            tableView.deselectRow(at: indexPath, animated: true)
        }
        onSelect?(indexPath)
    }

    func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        onAccessoryButton?(indexPath)
    }

    /// A cell with a content configuration of the given kind, and no selection unless asked.
    static func cell(
        _ text: String,
        secondary: String? = nil,
        image: String? = nil,
        configuration: UIListContentConfiguration = .cell(),
        selectable: Bool = false
    ) -> UITableViewCell {
        let cell = UITableViewCell()
        var content = configuration
        content.text = text
        content.secondaryText = secondary
        if let image {
            content.image = UIImage(systemName: image)
        }
        cell.contentConfiguration = content
        cell.selectionStyle = selectable ? .default : .none
        return cell
    }
}

/// What `UKController` gives a screen, for the screens of these sections that must subclass
/// another UIKit controller: a table view controller from a storyboard, a collection view
/// controller. The settings button, the catalog's tint, the screen's name for the recorder and
/// the layout direction.
enum UKSRFScreenSupport {
    /// Call from `viewDidLoad`.
    static func prepare(_ controller: UIViewController, id: String) {
        controller.view.accessibilityIdentifier = "\(id)-screen"
        controller.view.tintColor = .systemBlue
        controller.navigationItem.largeTitleDisplayMode = .never
        controller.navigationItem.rightBarButtonItem = UKSettingsButton.item(for: controller)
    }

    /// Call from `viewWillAppear(_:)`: a screen that was covered when right-to-left layout
    /// changed takes the new direction now, as `UKController` does.
    static func willAppear(_ controller: UIViewController) {
        let attribute: UISemanticContentAttribute = UKEnvironment.shared.isRightToLeft ? .forceRightToLeft : .unspecified
        func update(_ view: UIView) {
            if view.semanticContentAttribute == .unspecified || view.semanticContentAttribute == .forceRightToLeft,
               view.semanticContentAttribute != attribute {
                view.semanticContentAttribute = attribute
                view.setNeedsLayout()
            }
            view.subviews.forEach(update)
        }
        update(controller.view)
        if let bar = controller.navigationController?.navigationBar { update(bar) }
    }

    /// Call from `viewDidAppear(_:)`.
    static func didAppear(id: String) {
        Recording.setScreenName("uikit/catalog/\(id.prefix(3))/\(id)")
    }
}
