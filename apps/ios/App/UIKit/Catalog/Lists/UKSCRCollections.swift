import UIKit

// The rows of section SCR built on collection views: strips that scroll sideways, grids, a
// carousel, headers and decorations, and a layout of the app's own.

// MARK: - SCR-03

extension UKListsSectionController {
    /// SCR-03: a list inside a list. Each strip scrolls sideways inside a page that scrolls up
    /// and down: the recorder must keep each one's own offset.
    func nestedScrolling() -> UKElementRow {
        let row = UKElementRow(
            id: "SCR-03",
            title: "A horizontal list in a vertical list",
            note: "This page scrolls up and down; each strip scrolls sideways."
        )
        row.caption("A compositional layout whose two sections scroll sideways, with orthogonalScrollingBehavior")
        let strips = UKSCRStrips()
        strips.accessibilityIdentifier = "SCR-03-first"
        row.add(UKEmbedded(strips, minimumHeight: 160), fullWidth: true)
        row.caption("A table whose cells each hold a collection view that scrolls sideways")
        let table = UKSCRStripTable()
        table.accessibilityIdentifier = "SCR-03-second"
        row.add(UKEmbedded(table, minimumHeight: 160), fullWidth: true)
        return row
    }
}

/// The height of a product card: a square photo of 120 and a line of text.
@MainActor private var ukSCRCardHeight: CGFloat {
    120 + 6 + ceil(AppTextStyle.labelMedium.uiFont.lineHeight) + 2
}

/// Two sections of products, each a strip that scrolls sideways.
final class UKSCRStrips: UICollectionView, UICollectionViewDataSource {
    private let sections = [Array(ShopData.products.prefix(12)), Array(ShopData.products.suffix(12))]

    init() {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let size = NSCollectionLayoutSize(widthDimension: .absolute(120), heightDimension: .estimated(150))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
            let section = NSCollectionLayoutSection(group: group)
            section.orthogonalScrollingBehavior = .continuous
            section.interGroupSpacing = 12
            section.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
            return section
        }
        super.init(frame: .zero, collectionViewLayout: layout)
        dataSource = self
        register(UKSCRProductCell.self, forCellWithReuseIdentifier: "product")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "product", for: indexPath) as! UKSCRProductCell
        cell.show(sections[indexPath.section][indexPath.item])
        return cell
    }
}

/// A table of two rows, each holding a strip of products that scrolls sideways.
final class UKSCRStripTable: UITableView, UITableViewDataSource {
    init() {
        super.init(frame: .zero, style: .plain)
        dataSource = self
        backgroundColor = .clear
        separatorInset = .zero
        register(UKSCRStripCell.self, forCellReuseIdentifier: "strip")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        2
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "strip", for: indexPath) as! UKSCRStripCell
        cell.show(indexPath.row == 0 ? Array(ShopData.products.prefix(12)) : Array(ShopData.products.suffix(12).reversed()))
        return cell
    }
}

/// A table cell with a horizontal collection view of products.
final class UKSCRStripCell: UITableViewCell, UICollectionViewDataSource {
    private var products: [Product] = []
    private let strip: UICollectionView
    private let height: NSLayoutConstraint

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        strip = UICollectionView(frame: .zero, collectionViewLayout: layout)
        height = strip.heightAnchor.constraint(equalToConstant: 150)
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        strip.backgroundColor = .clear
        strip.showsHorizontalScrollIndicator = false
        strip.dataSource = self
        strip.register(UKSCRProductCell.self, forCellWithReuseIdentifier: "product")
        contentView.addSubview(strip)
        strip.translatesAutoresizingMaskIntoConstraints = false
        height.priority = .defaultHigh
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            strip.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            strip.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            height,
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ products: [Product]) {
        self.products = products
        let cardHeight = ukSCRCardHeight
        height.constant = cardHeight
        (strip.collectionViewLayout as? UICollectionViewFlowLayout)?.itemSize = CGSize(width: 120, height: cardHeight)
        strip.reloadData()
        strip.contentOffset = .zero
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        products.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "product", for: indexPath) as! UKSCRProductCell
        cell.show(products[indexPath.item])
        return cell
    }
}

// MARK: - SCR-04

extension UKListsSectionController {
    /// SCR-04: grids. A flow layout fills rows with cells of a fixed size; a compositional layout
    /// splits the width into columns. Both make only the cells on screen.
    func grids() -> UKElementRow {
        let row = UKElementRow(id: "SCR-04", title: "LazyVGrid, LazyHGrid")

        row.caption("UICollectionViewFlowLayout: cells of 64 by 44 in a box three cells wide")
        let fixedLayout = UICollectionViewFlowLayout()
        fixedLayout.itemSize = CGSize(width: 64, height: 44)
        fixedLayout.minimumInteritemSpacing = 8
        fixedLayout.minimumLineSpacing = 8
        let fixed = UKSCRGrid(count: 6, layout: fixedLayout)
        fixed.accessibilityIdentifier = "SCR-04-fixed"
        let fixedBox = UKEmbedded(fixed)
        fixedBox.backgroundColor = .clear
        fixedBox.widthAnchor.constraint(equalToConstant: 64 * 3 + 16).isActive = true
        row.add(fixedBox)

        row.caption("A compositional layout: three columns that share the width")
        let flexible = UKSCRGrid(count: 6, layout: UICollectionViewCompositionalLayout { _, environment in
            UKSCRGrid.columns(3, width: environment.container.effectiveContentSize.width)
        })
        flexible.accessibilityIdentifier = "SCR-04-flexible"
        let flexibleBox = UKEmbedded(flexible)
        flexibleBox.backgroundColor = .clear
        row.add(flexibleBox, fullWidth: true)

        row.caption("Columns of at least 56 points, as many as fit, and a header as wide as the grid")
        let adaptive = UKSCRGrid(count: 9, header: "A cell as wide as the grid", layout: UICollectionViewCompositionalLayout { _, environment in
            let width = environment.container.effectiveContentSize.width
            let section = UKSCRGrid.columns(max(1, Int((width + 8) / (56 + 8))), width: width)
            let header = NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(36)),
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )
            header.contentInsets.bottom = 8
            section.boundarySupplementaryItems = [header]
            return section
        })
        adaptive.accessibilityIdentifier = "SCR-04-adaptive"
        let adaptiveBox = UKEmbedded(adaptive)
        adaptiveBox.backgroundColor = .clear
        row.add(adaptiveBox, fullWidth: true)

        row.caption("A flow layout that scrolls sideways: two rows of 44")
        let sideLayout = UICollectionViewFlowLayout()
        sideLayout.scrollDirection = .horizontal
        sideLayout.itemSize = CGSize(width: 64, height: 44)
        sideLayout.minimumInteritemSpacing = 8
        sideLayout.minimumLineSpacing = 8
        let sideways = UKSCRGrid(count: 30, layout: sideLayout)
        sideways.showsHorizontalScrollIndicator = false
        sideways.accessibilityIdentifier = "SCR-04-horizontal"
        let sideBox = UKScrollBox(sideways, height: 96)
        sideBox.backgroundColor = .clear
        row.add(sideBox, fullWidth: true)
        return row
    }
}

/// A collection view of numbered cells, with an optional header, in the layout it is given.
final class UKSCRGrid: UICollectionView, UICollectionViewDataSource {
    private let count: Int
    private let header: String?

    init(count: Int, header: String? = nil, layout: UICollectionViewLayout) {
        self.count = count
        self.header = header
        super.init(frame: .zero, collectionViewLayout: layout)
        dataSource = self
        backgroundColor = .clear
        register(UKSCRNumberCell.self, forCellWithReuseIdentifier: "number")
        register(UKSCRHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "header")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// A section of `count` columns that share `width`, 8 points apart, in rows of 44.
    static func columns(_ count: Int, width: CGFloat) -> NSCollectionLayoutSection {
        let side = max(1, floor((width - 8 * CGFloat(count - 1)) / CGFloat(count)))
        let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(side), heightDimension: .fractionalHeight(1)))
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(44)),
            subitems: [item]
        )
        group.interItemSpacing = .fixed(8)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 8
        return section
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "number", for: indexPath) as! UKSCRNumberCell
        cell.show("\(indexPath.item + 1)")
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "header", for: indexPath) as! UKSCRHeaderView
        view.label.text = header
        return view
    }
}

/// A header of the accent's container color with a centered label.
final class UKSCRHeaderView: UICollectionReusableView {
    let label = UKLabel(style: .labelMedium, color: UKTheme.onAccentContainer)

    override init(frame: CGRect) {
        super.init(frame: frame)
        let box = UIView()
        box.backgroundColor = UKTheme.accentContainer
        box.layer.cornerRadius = Radius.extraSmall
        box.layer.cornerCurve = .continuous
        label.textAlignment = .center
        box.addSubview(label)
        label.pin(to: box, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        addSubview(box)
        box.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - SCR-09

extension UKListsSectionController {
    /// SCR-09: a carousel. The layout stops each photo in the middle and, while it scrolls,
    /// shrinks and fades the photos at the sides with transforms the recorder must apply.
    func carousel() -> UKElementRow {
        let row = UKElementRow(
            id: "SCR-09",
            title: "A carousel",
            note: "Each photo is 70% of the width, stops in the middle (groupPagingCentered), and shrinks and fades as it leaves (visibleItemsInvalidationHandler)."
        )
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(0.7), heightDimension: .absolute(220)),
                subitems: [item]
            )
            let section = NSCollectionLayoutSection(group: group)
            section.orthogonalScrollingBehavior = .groupPagingCentered
            section.interGroupSpacing = 12
            section.visibleItemsInvalidationHandler = { items, offset, environment in
                let width = environment.container.contentSize.width
                let center = offset.x + width / 2
                let step = width * 0.7 + 12
                for item in items where item.representedElementCategory == .cell {
                    let amount = max(0, 1 - abs(item.center.x - center) / step)
                    let scale = 0.86 + 0.14 * amount
                    item.transform = CGAffineTransform(scaleX: scale, y: scale)
                    item.alpha = 0.5 + 0.5 * amount
                }
            }
            return section
        }
        let carousel = UKSCRPhotoStrip(products: Array(ShopData.products.prefix(10)), layout: layout)
        carousel.accessibilityIdentifier = "SCR-09-carousel"
        let box = UKEmbedded(carousel, minimumHeight: 220)
        box.backgroundColor = .clear
        box.layer.cornerRadius = 0
        row.add(box, fullWidth: true)
        return row
    }
}

/// A collection view of product photos, one to a cell, in the layout it is given.
final class UKSCRPhotoStrip: UICollectionView, UICollectionViewDataSource {
    private let products: [Product]

    init(products: [Product], layout: UICollectionViewLayout) {
        self.products = products
        super.init(frame: .zero, collectionViewLayout: layout)
        dataSource = self
        backgroundColor = .clear
        register(UKSCRPhotoTile.self, forCellWithReuseIdentifier: "photo")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        products.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "photo", for: indexPath) as! UKSCRPhotoTile
        cell.show(products[indexPath.item].photos[0])
        cell.accessibilityIdentifier = "product-\(products[indexPath.item].number)"
        return cell
    }
}

/// A cell filled with a photo with rounded corners.
final class UKSCRPhotoTile: UICollectionViewCell {
    private let photo = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        photo.contentMode = .scaleAspectFill
        photo.backgroundColor = UKTheme.surfaceContainerHigh
        photo.layer.cornerRadius = Radius.medium
        photo.layer.cornerCurve = .continuous
        photo.clipsToBounds = true
        contentView.addSubview(photo)
        photo.pin(to: contentView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func show(_ url: URL) {
        photo.kf.setImage(with: url)
        photo.recordingImageURL(url)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photo.kf.cancelDownloadTask()
        photo.image = nil
    }
}

// MARK: - SCR-U02

extension UKListsSectionController {
    /// SCR-U02: views a layout adds around the cells. Headers that stay at the top while their
    /// section scrolls under them, a footer, a background behind each section that no data
    /// source made (a decoration view), and a badge pinned to the corner of some cells.
    func supplementaryViews() -> UKElementRow {
        let row = UKElementRow(id: "SCR-U02", title: "Headers, footers and decorations")
        row.caption("Scroll the box: each header stays at the top until the next one pushes it away. The \"New\" badges are supplementary items of the cells.")
        let grid = UKSCRDecoratedGrid()
        grid.accessibilityIdentifier = "SCR-U02-grid"
        row.add(UKScrollBox(grid, height: 300), fullWidth: true)
        return row
    }
}

/// Three sections of two columns, with pinned headers, footers, section backgrounds and badges.
final class UKSCRDecoratedGrid: UICollectionView, UICollectionViewDataSource {
    private static let backgroundKind = "background"
    private static let badgeKind = "badge"
    private let sections = ["New in", "Outerwear", "Knitwear"]

    init() {
        let layout = UICollectionViewCompositionalLayout { _, environment in
            let side = max(1, floor((environment.container.effectiveContentSize.width - 40 - 10) / 2))
            let badge = NSCollectionLayoutSupplementaryItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(44), heightDimension: .absolute(22)),
                elementKind: UKSCRDecoratedGrid.badgeKind,
                containerAnchor: NSCollectionLayoutAnchor(edges: [.top, .trailing], absoluteOffset: CGPoint(x: 6, y: -6))
            )
            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(side), heightDimension: .fractionalHeight(1)),
                supplementaryItems: [badge]
            )
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(56)),
                subitems: [item]
            )
            group.interItemSpacing = .fixed(10)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 10
            section.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
            let header = NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(40)),
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )
            header.pinToVisibleBounds = true
            header.zIndex = 2
            let footer = NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(28)),
                elementKind: UICollectionView.elementKindSectionFooter,
                alignment: .bottom
            )
            section.boundarySupplementaryItems = [header, footer]
            let background = NSCollectionLayoutDecorationItem.background(elementKind: UKSCRDecoratedGrid.backgroundKind)
            background.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
            section.decorationItems = [background]
            return section
        }
        layout.register(UKSCRSectionBackground.self, forDecorationViewOfKind: Self.backgroundKind)
        super.init(frame: .zero, collectionViewLayout: layout)
        dataSource = self
        backgroundColor = .clear
        register(UKSCRNumberCell.self, forCellWithReuseIdentifier: "cell")
        register(UKSCRPinnedHeader.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "header")
        register(UKSCRFooterView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter, withReuseIdentifier: "footer")
        register(UKSCRBadgeView.self, forSupplementaryViewOfKind: Self.badgeKind, withReuseIdentifier: "badge")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        6
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath) as! UKSCRNumberCell
        cell.show("\(sections[indexPath.section]) \(indexPath.item + 1)", color: UKTheme.surfaceContainerLowest)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        switch kind {
        case UICollectionView.elementKindSectionHeader:
            let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "header", for: indexPath) as! UKSCRPinnedHeader
            view.label.text = sections[indexPath.section]
            return view
        case UICollectionView.elementKindSectionFooter:
            let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "footer", for: indexPath) as! UKSCRFooterView
            view.label.text = "6 items"
            return view
        default:
            let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "badge", for: indexPath) as! UKSCRBadgeView
            // Only the first cell of each section is new.
            view.isHidden = indexPath.item != 0
            return view
        }
    }
}

/// A section header on a bar's material, so the cells that scroll under it show through.
final class UKSCRPinnedHeader: UICollectionReusableView {
    let label = UKLabel(style: .titleSmall, color: UKTheme.onSurface)

    override init(frame: CGRect) {
        super.init(frame: frame)
        let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
        addSubview(blur)
        blur.pin(to: self)
        blur.contentView.addSubview(label)
        label.pin(to: blur.contentView, insets: NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A short line of quiet text under a section.
final class UKSCRFooterView: UICollectionReusableView {
    let label = UKLabel(style: .labelSmall, color: UKTheme.onSurfaceVariant)

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(label)
        label.pin(to: self, insets: NSDirectionalEdgeInsets(top: 4, leading: 20, bottom: 8, trailing: 20))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// The background of a section: a decoration view, which the layout adds by itself.
final class UKSCRSectionBackground: UICollectionReusableView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.medium
        layer.cornerCurve = .continuous
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A "New" badge in a capsule.
final class UKSCRBadgeView: UICollectionReusableView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UKTheme.accent
        // The badge has a fixed size: the text shrinks to fit it rather than asking for more.
        let label = UKLabel("New", style: .labelSmall, color: UKTheme.onAccent, lines: 1)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.textAlignment = .center
        addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -8),
            label.heightAnchor.constraint(lessThanOrEqualTo: heightAnchor),
        ])
    }

    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        layoutAttributes
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }
}

// MARK: - SCR-U03

extension UKListsSectionController {
    /// SCR-U03: a layout of the app's own. A `UICollectionViewLayout` subclass works out every
    /// frame itself; the collection view only asks it which cells a rect holds.
    func customLayout() -> UKElementRow {
        let row = UKElementRow(id: "SCR-U03", title: "A layout of the app's own")
        row.caption("A waterfall of two columns: each cell goes under the shorter column. The layout mirrors itself right to left.")
        let layout = UKSCRWaterfallLayout(heights: [120, 80, 160, 100, 140, 90, 70, 130, 110, 150, 85, 125])
        let colors = [UKTheme.surfaceContainerHighest, UKTheme.accentContainer, UKTheme.primary]
        let texts = [UKTheme.onSurface, UKTheme.onAccentContainer, UKTheme.onPrimary]
        let waterfall = UKSCRWaterfall(count: 14, layout: layout) { cell, index in
            cell.show("\(index + 1)", color: colors[index % 3], textColor: texts[index % 3])
        }
        waterfall.accessibilityIdentifier = "SCR-U03-waterfall"
        let box = UKEmbedded(waterfall)
        box.backgroundColor = .clear
        row.add(box, fullWidth: true)
        return row
    }
}

/// A collection view of numbered cells, styled by a closure, in the layout it is given.
final class UKSCRWaterfall: UICollectionView, UICollectionViewDataSource {
    private let count: Int
    private let style: (UKSCRNumberCell, Int) -> Void

    init(count: Int, layout: UICollectionViewLayout, style: @escaping (UKSCRNumberCell, Int) -> Void) {
        self.count = count
        self.style = style
        super.init(frame: .zero, collectionViewLayout: layout)
        dataSource = self
        backgroundColor = .clear
        register(UKSCRNumberCell.self, forCellWithReuseIdentifier: "cell")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath) as! UKSCRNumberCell
        style(cell, indexPath.item)
        return cell
    }
}

/// Two columns of cells of different heights; each cell goes under the shorter column.
final class UKSCRWaterfallLayout: UICollectionViewLayout {
    private let heights: [CGFloat]
    private let spacing: CGFloat = 8
    private var cells: [UICollectionViewLayoutAttributes] = []
    private var contentHeight: CGFloat = 0

    init(heights: [CGFloat]) {
        self.heights = heights
        super.init()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func prepare() {
        super.prepare()
        cells = []
        contentHeight = 0
        guard let collectionView, collectionView.bounds.width > 0, collectionView.numberOfSections > 0 else { return }
        let width = (collectionView.bounds.width - spacing) / 2
        var bottoms: [CGFloat] = [0, 0]
        for item in 0..<collectionView.numberOfItems(inSection: 0) {
            let column = bottoms[0] <= bottoms[1] ? 0 : 1
            let attributes = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: item, section: 0))
            attributes.frame = CGRect(x: CGFloat(column) * (width + spacing), y: bottoms[column], width: width, height: heights[item % heights.count])
            cells.append(attributes)
            bottoms[column] = attributes.frame.maxY + spacing
        }
        contentHeight = max(0, (bottoms.max() ?? 0) - spacing)
    }

    override var collectionViewContentSize: CGSize {
        CGSize(width: collectionView?.bounds.width ?? 0, height: contentHeight)
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        cells.filter { $0.frame.intersects(rect) }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        cells.indices.contains(indexPath.item) ? cells[indexPath.item] : nil
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        newBounds.width != collectionView?.bounds.width
    }

    override var flipsHorizontallyInOppositeLayoutDirection: Bool {
        true
    }
}
