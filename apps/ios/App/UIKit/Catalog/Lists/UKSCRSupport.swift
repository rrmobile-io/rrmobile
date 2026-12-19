import Kingfisher
import UIKit

// What the rows and screens of section SCR share: made-up data, a scroll view delegate made of
// closures, rows of plain text, and a cell with a photo.

/// The made-up data of the section.
enum UKSCRData {
    static let orders = ["Order RR-10482", "Order RR-10377", "Order RR-10251"]
    static let pages = ["New in", "Outerwear", "Knitwear", "Shoes"]

    static let words = [
        "Anorak", "Apron", "Ascot", "Beanie", "Belt", "Blazer", "Blouse", "Boots", "Cap", "Cape", "Cardigan",
        "Chinos", "Coat", "Dress", "Duffle coat", "Dungarees", "Espadrilles", "Fedora", "Fleece", "Gilet",
        "Gloves", "Gown", "Hat", "Hoodie", "Jacket", "Jeans", "Jumper", "Kaftan", "Kilt", "Kimono", "Leggings",
        "Loafers", "Mittens", "Moccasins", "Nightgown", "Overalls", "Overcoat", "Parka", "Polo shirt", "Poncho",
        "Pyjamas", "Raincoat", "Robe", "Sandals", "Sari", "Scarf", "Shirt", "Shorts", "Skirt", "Slippers",
        "Sneakers", "Socks", "Suit", "Sweater", "Tie", "Trousers", "Tunic", "Turtleneck", "Umbrella", "Vest",
        "Waistcoat", "Wellies", "Windbreaker",
    ]

    /// The title of one of the 20 sections of 50 rows.
    static func sectionTitle(_ section: Int) -> String {
        "Rows \(section * 50 + 1) to \(section * 50 + 50)"
    }

    /// The content of one of the 1,000 mixed rows that has no photo: one line, two lines or a
    /// value. Rows whose number is a multiple of 4 have a photo, in `UKSCRPhotoCell`.
    static func textContent(_ number: Int, base: UIListContentConfiguration) -> UIListContentConfiguration {
        var content = base
        switch number % 4 {
        case 1:
            content.text = "Row \(number): one line of text"
        case 2:
            content.text = "Row \(number): two lines"
            content.secondaryText = "The second line is smaller and quieter"
        default:
            content.text = "Row \(number): a value"
            content.secondaryText = "$\(number * 3).00"
        }
        return content
    }

    /// The photo of a mixed row.
    static func photo(_ number: Int) -> URL {
        DemoImages.product((number / 4) % 24 + 1)
    }
}

/// A scroll view delegate made of closures, for scroll views whose row has no delegate of its
/// own. A scroll view holds its delegate weakly: whoever makes one keeps it.
final class UKSCRScrollWatcher: NSObject, UIScrollViewDelegate {
    var onScroll: ((UIScrollView) -> Void)?
    var onPhase: ((String) -> Void)?
    var zoomed: UIView?
    var onZoom: ((UIScrollView) -> Void)?

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        onScroll?(scrollView)
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        onPhase?("dragging")
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        onPhase?(decelerate ? "decelerating" : "idle")
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        onPhase?("idle")
    }

    func scrollViewWillBeginDecelerating(_ scrollView: UIScrollView) {
        onPhase?("decelerating")
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        onPhase?("idle")
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        zoomed
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        onZoom?(scrollView)
    }
}

/// A column of numbered rows with dividers, all made at once: the content of a plain scroll
/// view, which is not a list.
final class UKSCRRowsView: UIStackView {
    private(set) var rows: [UIView] = []

    init(count: Int, text: String = "Row", dividers: Bool = true, color: UIColor = UKTheme.onSurface) {
        super.init(frame: .zero)
        axis = .vertical
        for number in 1...count {
            let label = UKLabel("\(text) \(number)", style: .bodyMedium, color: color, lines: 1)
            // In a narrow box at a large text size, the label shrinks rather than break a word.
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.5
            let row = UKPaddingView(label, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            rows.append(row)
            addArrangedSubview(row)
            if dividers {
                let line = UIView()
                line.backgroundColor = .separator
                line.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale).isActive = true
                addArrangedSubview(line)
            }
        }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// Puts the rows in a scroll view, as wide as it, and returns the scroll view.
    static func scrolling(_ rows: UKSCRRowsView, in scroll: UIScrollView = UIScrollView()) -> UIScrollView {
        scroll.addSubview(rows)
        rows.pin(to: scroll.contentLayoutGuide)
        rows.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true
        return scroll
    }
}

/// A table cell with a photo loaded by Kingfisher and a line of text: one of the 1,000 mixed
/// rows, and the rows of the controllers' screens.
final class UKSCRPhotoCell: UITableViewCell {
    static let reuseIdentifier = "photo"
    private let photo = UIImageView()
    private let label = UKLabel(style: .bodyLarge, color: UKTheme.onSurface)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        photo.contentMode = .scaleAspectFit
        photo.backgroundColor = UKTheme.surfaceContainerHigh
        photo.layer.cornerRadius = Radius.extraSmall
        photo.clipsToBounds = true
        NSLayoutConstraint.activate([
            photo.widthAnchor.constraint(equalToConstant: 44),
            photo.heightAnchor.constraint(equalToConstant: 44),
        ])
        let line = UIStackView([photo, label], axis: .horizontal, spacing: 12, alignment: .center)
        contentView.addSubview(line)
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            line.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            line.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ text: String, photo url: URL) {
        label.text = text
        photo.kf.setImage(with: url)
        photo.recordingImageURL(url)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photo.kf.cancelDownloadTask()
        photo.image = nil
    }
}

/// A photo of a product and its name under it: a card in the strips and the carousel.
final class UKSCRProductCell: UICollectionViewCell {
    private let photo = UIImageView()
    private let name = UKLabel(style: .labelMedium, color: UKTheme.onSurface, lines: 1)
    var showsName = true {
        didSet { name.isHidden = !showsName }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        photo.contentMode = .scaleAspectFill
        photo.backgroundColor = UKTheme.surfaceContainerHigh
        photo.layer.cornerRadius = Radius.small
        photo.layer.cornerCurve = .continuous
        photo.clipsToBounds = true
        photo.heightAnchor.constraint(equalTo: photo.widthAnchor).isActive = true
        let column = UIStackView([photo, name], spacing: 6)
        contentView.addSubview(column)
        column.pin(to: contentView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ product: Product) {
        name.text = product.name
        photo.kf.setImage(with: product.photos[0])
        photo.recordingImageURL(product.photos[0])
        accessibilityIdentifier = "product-\(product.number)"
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photo.kf.cancelDownloadTask()
        photo.image = nil
    }
}

/// A cell with a number in a colored box: the cells of the grids.
final class UKSCRNumberCell: UICollectionViewCell {
    let label = UKLabel(style: .labelMedium, color: UKTheme.onSurface, lines: 1)

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UKTheme.surfaceContainerHighest
        contentView.layer.cornerRadius = Radius.extraSmall
        contentView.layer.cornerCurve = .continuous
        label.textAlignment = .center
        contentView.addSubview(label)
        label.pin(to: contentView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ text: String, color: UIColor = UKTheme.surfaceContainerHighest, textColor: UIColor = UKTheme.onSurface) {
        label.text = text
        label.textColor = textColor
        contentView.backgroundColor = color
    }
}

extension UIButton {
    /// Changes the title of a button made by `ukButton`.
    func ukSCRTitle(_ title: String) {
        configuration?.title = title
    }
}

extension UIScrollView {
    /// Moves a sideways scroll view to its leading edge as soon as its content is laid out,
    /// and again if its direction changes before anyone scrolls it. A scroll view's offset
    /// starts at the left; in a right-to-left layout the content starts on the right, so
    /// without this the box would open at the content's end.
    func ukSCRStartAtLeadingEdge(_ placed: inout UIUserInterfaceLayoutDirection?) {
        guard bounds.width > 0, contentSize.width > 0, !isTracking, !isDecelerating else { return }
        let direction = effectiveUserInterfaceLayoutDirection
        guard placed != direction else { return }
        let first = placed == nil
        placed = direction
        if direction == .rightToLeft {
            contentOffset.x = max(-adjustedContentInset.left, contentSize.width - bounds.width + adjustedContentInset.right)
        } else if !first {
            contentOffset.x = -adjustedContentInset.left
        }
    }
}

/// A scroll view whose content runs sideways and that opens at its leading edge, which is the
/// right edge in a right-to-left layout.
final class UKSCRSidewaysScrollView: UIScrollView {
    private var placed: UIUserInterfaceLayoutDirection?

    override func layoutSubviews() {
        super.layoutSubviews()
        ukSCRStartAtLeadingEdge(&placed)
    }
}
