import Kingfisher
import UIKit

// The rows of section SCR built on plain scroll views: insets and offsets, pagers, the scroll
// indicators, bounce and fling, scrolling both ways, effects tied to the offset, and zooming.

// MARK: - SCR-06

extension UKListsSectionController {
    /// SCR-06: a plain scroll view. Every row exists at once; only the content offset changes as
    /// it scrolls, and the inset adds room above and below the content.
    func plainScrollView() -> UKElementRow {
        let row = UKElementRow(id: "SCR-06", title: "ScrollView", note: "A stack of 60 rows in a UIScrollView. It is not a list: all 60 exist at once.")
        row.caption("contentInset of 12 at the top and the bottom, so contentOffset starts at -12; isPagingEnabled off")
        let scroll = UKSCRRowsView.scrolling(UKSCRRowsView(count: 60, text: "Line"))
        scroll.contentInset = UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0)
        scroll.accessibilityIdentifier = "SCR-06-scroll"
        let readout = UKReadout("contentOffset y: -12")
        let watcher = UKSCRScrollWatcher()
        watcher.onScroll = { scroll in
            let text = "contentOffset y: \(Int(scroll.contentOffset.y))"
            if readout.text != text { readout.text = text }
        }
        scroll.delegate = watcher
        keep(watcher)
        row.add(UKScrollBox(scroll, height: 220), fullWidth: true)
        row.add(readout)
        return row
    }
}

// MARK: - SCR-08

extension UKListsSectionController {
    /// SCR-08: pagers. A page view controller holds one child controller per page and slides or
    /// curls the next one in; a paging scroll view stops on whole widths.
    func pagers() -> UKElementRow {
        let row = UKElementRow(id: "SCR-08", title: "A pager")

        row.caption("UIPageViewController, scroll style, with the page control it draws")
        let readout = UKReadout("page 1 of 4")
        let scrolling = UKSCRPager(curl: false)
        scrolling.onPage = { readout.text = "page \($0 + 1) of 4" }
        row.add(embed(scrolling.controller, id: "SCR-08-pager", height: 170), fullWidth: true)
        row.add(readout)
        keep(scrolling)

        row.caption("UIPageViewController, page curl style")
        let curling = UKSCRPager(curl: true)
        row.add(embed(curling.controller, id: "SCR-08-curl", height: 150), fullWidth: true)
        keep(curling)

        row.caption("A scroll view with isPagingEnabled, and a UIPageControl under it")
        let paging = UKSCRPagingSample()
        row.add(paging, fullWidth: true)
        return row
    }

    /// Adds a child controller's view in a box of a fixed height.
    private func embed(_ child: UIViewController, id: String, height: CGFloat) -> UIView {
        addChild(child)
        let box = UKSCRPageHost()
        box.backgroundColor = UKTheme.surfaceContainerLow
        box.layer.cornerRadius = Radius.medium
        box.layer.cornerCurve = .continuous
        box.clipsToBounds = true
        box.heightAnchor.constraint(equalToConstant: height).isActive = true
        child.view.accessibilityIdentifier = id
        box.addSubview(child.view)
        child.view.pin(to: box)
        child.didMove(toParent: self)
        return box
    }
}

/// A page view controller over the four pages, and its data source.
final class UKSCRPager: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    let controller: UIPageViewController
    private let pages: [UIViewController]
    var onPage: ((Int) -> Void)?

    init(curl: Bool) {
        controller = UIPageViewController(transitionStyle: curl ? .pageCurl : .scroll, navigationOrientation: .horizontal)
        pages = UKSCRData.pages.indices.map { UKSCRPageCard(index: $0, curl: curl) }
        super.init()
        controller.dataSource = self
        controller.delegate = self
        controller.setViewControllers([pages[0]], direction: .forward, animated: false)
        if !curl {
            let dots = UIPageControl.appearance(whenContainedInInstancesOf: [UKSCRPageHost.self])
            dots.currentPageIndicatorTintColor = UKTheme.onSurface
            dots.pageIndicatorTintColor = UKTheme.outlineVariant
        }
    }

    func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore viewController: UIViewController) -> UIViewController? {
        guard let index = pages.firstIndex(of: viewController), index > 0 else { return nil }
        return pages[index - 1]
    }

    func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter viewController: UIViewController) -> UIViewController? {
        guard let index = pages.firstIndex(of: viewController), index < pages.count - 1 else { return nil }
        return pages[index + 1]
    }

    func presentationCount(for pageViewController: UIPageViewController) -> Int {
        pages.count
    }

    func presentationIndex(for pageViewController: UIPageViewController) -> Int {
        pageViewController.viewControllers?.first.flatMap { pages.firstIndex(of: $0) } ?? 0
    }

    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        guard completed, let page = pageViewController.viewControllers?.first, let index = pages.firstIndex(of: page) else { return }
        onPage?(index)
    }
}

/// A view type only the pagers' page controls are inside, to style them.
final class UKSCRPageHost: UIView {}

/// One page of the pagers: a colored card with the page's title.
final class UKSCRPageCard: UIViewController {
    private let index: Int
    private let curl: Bool

    init(index: Int, curl: Bool) {
        self.index = index
        self.curl = curl
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        // A curling page needs a background of its own: the curl shows its back.
        view.backgroundColor = curl ? UKTheme.surfaceContainerLow : .clear
        let card = UKSCRPageCard.card(index: index)
        view.addSubview(card)
        card.pin(to: view, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: curl ? 12 : 40, trailing: 12))
    }

    /// A card with a page's title and number.
    static func card(index: Int) -> UIView {
        let even = index.isMultiple(of: 2)
        let color = even ? UKTheme.onAccentContainer : UKTheme.onPrimary
        let title = UKLabel(UKSCRData.pages[index], style: .titleLarge, color: color, lines: 1)
        let number = UKLabel("Page \(index + 1)", style: .labelMedium, color: color, lines: 1)
        let column = UIStackView([title, number], spacing: 4, alignment: .center)
        let card = UIView()
        card.backgroundColor = even ? UKTheme.accentContainer : UKTheme.primary
        card.layer.cornerRadius = Radius.small
        card.layer.cornerCurve = .continuous
        card.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            column.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            column.centerYAnchor.constraint(equalTo: card.centerYAnchor),
        ])
        return card
    }
}

/// A paging scroll view of the four cards and a page control that follows it and moves it.
final class UKSCRPagingSample: UIView, UIScrollViewDelegate {
    private let scroll = UKSCRSidewaysScrollView()
    private let dots = UIPageControl()

    init() {
        super.init(frame: .zero)
        scroll.isPagingEnabled = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.delegate = self
        scroll.accessibilityIdentifier = "SCR-08-paging"
        let cards = UIStackView([], axis: .horizontal)
        scroll.addSubview(cards)
        cards.pin(to: scroll.contentLayoutGuide)
        cards.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor).isActive = true
        for index in UKSCRData.pages.indices {
            let page = UKPaddingView(UKSCRPageCard.card(index: index), insets: NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            cards.addArrangedSubview(page)
            page.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true
        }
        scroll.heightAnchor.constraint(equalToConstant: 110).isActive = true
        dots.numberOfPages = UKSCRData.pages.count
        dots.currentPageIndicatorTintColor = UKTheme.onSurface
        dots.pageIndicatorTintColor = UKTheme.outlineVariant
        dots.accessibilityIdentifier = "SCR-08-dots"
        dots.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            scroll.setContentOffset(CGPoint(x: CGFloat(pageIndex(dots.currentPage)) * scroll.bounds.width, y: 0), animated: true)
        }, for: .valueChanged)
        let column = UIStackView([scroll, dots], spacing: 4)
        addSubview(column)
        column.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The scroll view runs left to right even in a right-to-left layout, where the first page
    /// is on the right: this maps a page to its place and back.
    private func pageIndex(_ page: Int) -> Int {
        effectiveUserInterfaceLayoutDirection == .rightToLeft ? UKSCRData.pages.count - 1 - page : page
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView.bounds.width > 0, scrollView.isDragging || scrollView.isDecelerating else { return }
        let place = Int((scrollView.contentOffset.x / scrollView.bounds.width).rounded())
        dots.currentPage = pageIndex(max(0, min(UKSCRData.pages.count - 1, place)))
    }
}

// MARK: - SCR-12

extension UKListsSectionController {
    /// SCR-12: the scroll indicators. The system draws them over the content, in a style and
    /// with insets the app chooses, and briefly when asked to flash.
    func scrollIndicators() -> UKElementRow {
        let row = UKElementRow(id: "SCR-12", title: "Scroll indicators", note: "The system draws the indicator. Scroll each box to compare.")
        func box(_ title: String, id: String, dark: Bool = false, setUp: (UIScrollView) -> Void) -> (UIView, UIScrollView) {
            let rows = UKSCRRowsView(count: 30, dividers: false, color: dark ? .white : UKTheme.onSurface)
            let scroll = UKSCRRowsView.scrolling(rows)
            scroll.accessibilityIdentifier = id
            setUp(scroll)
            let scrollBox = UKScrollBox(scroll, height: 130)
            if dark { scrollBox.backgroundColor = UIColor(white: 0.16, alpha: 1) }
            let caption = UKLabel(title, style: .labelSmall, color: UKTheme.onSurfaceVariant, lines: 1)
            caption.adjustsFontSizeToFitWidth = true
            caption.minimumScaleFactor = 0.5
            return (UIStackView([caption, scrollBox], spacing: 4), scroll)
        }
        let shown = box("Shown", id: "SCR-12-shown") { $0.showsVerticalScrollIndicator = true }
        let hidden = box("Hidden", id: "SCR-12-hidden") { $0.showsVerticalScrollIndicator = false }
        let flashed = box("Flashed", id: "SCR-12-flashed") { _ in }
        row.add(UIStackView([shown.0, hidden.0, flashed.0], axis: .horizontal, spacing: 8, distribution: .fillEqually), fullWidth: true)
        row.add(ukButton("Flash the indicator of the third box", id: "SCR-12-flash") { [weak scroll = flashed.1] in
            scroll?.flashScrollIndicators()
        })
        row.caption("indicatorStyle white and black, and verticalScrollIndicatorInsets of 24 at both ends")
        let white = box("white", id: "SCR-12-white", dark: true) { $0.indicatorStyle = .white }
        let black = box("black", id: "SCR-12-black") { $0.indicatorStyle = .black }
        let inset = box("Insets", id: "SCR-12-inset") { $0.verticalScrollIndicatorInsets = UIEdgeInsets(top: 24, left: 0, bottom: 24, right: 0) }
        row.add(UIStackView([white.0, black.0, inset.0], axis: .horizontal, spacing: 8, distribution: .fillEqually), fullWidth: true)
        return row
    }
}

// MARK: - SCR-13

extension UKListsSectionController {
    /// SCR-13: bounce and fling. A scroll view can stretch past its ends and spring back, and
    /// keeps moving after the finger lifts; the recorder sees offsets past the content's edges.
    func bounceAndFling() -> UKElementRow {
        let row = UKElementRow(id: "SCR-13", title: "Bounce and fling")
        func rows(_ count: Int, id: String, setUp: (UIScrollView) -> Void) -> UIView {
            let scroll = UKSCRRowsView.scrolling(UKSCRRowsView(count: count, dividers: false))
            scroll.accessibilityIdentifier = id
            setUp(scroll)
            return UKScrollBox(scroll, height: 132)
        }
        row.caption("Three rows that fit, with alwaysBounceVertical off: a drag does not move them")
        row.add(rows(3, id: "SCR-13-based-on-size") { $0.alwaysBounceVertical = false }, fullWidth: true)
        row.caption("The same three rows with alwaysBounceVertical on: a drag pulls them, and they spring back")
        row.add(rows(3, id: "SCR-13-always") { $0.alwaysBounceVertical = true }, fullWidth: true)
        row.caption("Twenty rows with bounces off: they stop hard at either end")
        row.add(rows(20, id: "SCR-13-no-bounce") { $0.bounces = false }, fullWidth: true)

        row.caption("2,000 rows to fling through, with the deceleration rate below")
        let table = UKSCRNumberedTable(count: 2000)
        table.accessibilityIdentifier = "SCR-13-fling"
        let rate = UISegmentedControl(items: ["normal", "fast"])
        rate.selectedSegmentIndex = 0
        rate.accessibilityIdentifier = "SCR-13-rate"
        rate.addAction(UIAction { [weak table, weak rate] _ in
            table?.decelerationRate = rate?.selectedSegmentIndex == 1 ? .fast : .normal
        }, for: .valueChanged)
        row.add(rate)
        row.add(UKScrollBox(table, height: 220), fullWidth: true)
        let readout = UKReadout("top row: 1 · phase: idle")
        var phase = "idle"
        var top = 1
        let show = {
            let text = "top row: \(top) · phase: \(phase)"
            if readout.text != text { readout.text = text }
        }
        table.onScroll = { table in
            top = table.topRow
            show()
        }
        table.onPhase = { new in
            phase = new
            show()
        }
        row.add(readout)
        return row
    }
}

// MARK: - SCR-15

extension UKListsSectionController {
    /// SCR-15: content larger than its box both ways. The offset has an x and a y; with the
    /// directional lock, a drag moves along one of them only.
    func bothWays() -> UKElementRow {
        let row = UKElementRow(id: "SCR-15", title: "Scrolling both ways", note: "A grid of 30 rows and 12 columns in one scroll view.")
        let scroll = UKSCRSidewaysScrollView()
        scroll.accessibilityIdentifier = "SCR-15-scroll"
        let grid = UIStackView([], spacing: 4)
        for line in 1...30 {
            let cells = (1...12).map { column -> UIView in
                let label = UKLabel("\(line) · \(column)", style: .labelSmall, color: UKTheme.onSurface, lines: 1)
                label.textAlignment = .center
                label.adjustsFontSizeToFitWidth = true
                label.minimumScaleFactor = 0.5
                label.backgroundColor = (line + column).isMultiple(of: 2) ? UKTheme.surfaceContainerHighest : UKTheme.accentContainer
                label.layer.cornerRadius = Radius.extraSmall
                label.clipsToBounds = true
                NSLayoutConstraint.activate([
                    label.widthAnchor.constraint(equalToConstant: 64),
                    label.heightAnchor.constraint(equalToConstant: 40),
                ])
                return label
            }
            grid.addArrangedSubview(UIStackView(cells, axis: .horizontal, spacing: 4))
        }
        scroll.addSubview(grid)
        grid.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        let readout = UKReadout("x: 0 · y: 0")
        let watcher = UKSCRScrollWatcher()
        watcher.onScroll = { scroll in
            let text = "x: \(Int(scroll.contentOffset.x)) · y: \(Int(scroll.contentOffset.y))"
            if readout.text != text { readout.text = text }
        }
        scroll.delegate = watcher
        keep(watcher)
        row.add(UKScrollBox(scroll, height: 230), fullWidth: true)
        row.add(readout)
        let lock = UISwitch()
        lock.accessibilityIdentifier = "SCR-15-lock"
        lock.addAction(UIAction { [weak scroll, weak lock] _ in
            scroll?.isDirectionalLockEnabled = lock?.isOn ?? false
        }, for: .valueChanged)
        row.add(UKLAYControlRow("isDirectionalLockEnabled: a drag moves one way at a time", control: lock), fullWidth: true)
        return row
    }
}

// MARK: - SCR-54

extension UKListsSectionController {
    /// SCR-54: effects tied to the offset. The app changes alphas, transforms and frames as the
    /// content scrolls; the recorder must catch each change, not only the offset.
    func scrollEffects() -> UKElementRow {
        let row = UKElementRow(id: "SCR-54", title: "Effects tied to scrolling")

        row.caption("layoutSubviews of the scroll view: a row fades and shrinks as it nears the bottom edge of the box")
        let readout = UKReadout("offset: 0 pt")
        let effect = UKSCREffectScroll { offset in
            let text = "offset: \(offset) pt"
            if readout.text != text { readout.text = text }
        }
        effect.accessibilityIdentifier = "SCR-54-effect"
        row.add(UKScrollBox(effect, height: 230), fullWidth: true)
        row.add(readout)

        row.caption("clipsToBounds off: the shadows are not cut off at the scroll view's edge")
        let clip = UKSCRSidewaysScrollView()
        clip.clipsToBounds = false
        clip.showsHorizontalScrollIndicator = false
        clip.accessibilityIdentifier = "SCR-54-clip"
        let cards = UIStackView((1...8).map { number -> UIView in
            let label = UKLabel("Card \(number)", style: .labelLarge, color: UKTheme.onSurface, lines: 1)
            label.textAlignment = .center
            let card = UKSRFLayerView()
            card.backgroundColor = UKTheme.surfaceContainerLowest
            card.layer.cornerRadius = Radius.small
            card.layer.cornerCurve = .continuous
            card.shadowColor = UIColor.black.withAlphaComponent(0.25)
            card.layer.shadowOpacity = 1
            card.layer.shadowRadius = 8
            card.layer.shadowOffset = CGSize(width: 0, height: 6)
            card.addSubview(label)
            label.pin(to: card)
            NSLayoutConstraint.activate([
                card.widthAnchor.constraint(equalToConstant: 110),
                card.heightAnchor.constraint(equalToConstant: 64),
            ])
            return card
        }, axis: .horizontal, spacing: 16)
        clip.addSubview(cards)
        cards.pin(to: clip.contentLayoutGuide)
        cards.heightAnchor.constraint(equalTo: clip.frameLayoutGuide.heightAnchor).isActive = true
        clip.heightAnchor.constraint(equalToConstant: 64).isActive = true
        row.add(UKPaddingView(clip, insets: NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 0)), fullWidth: true)

        row.caption("A header that stretches when the box is pulled down, and a picture that moves at half the speed of the page")
        let stretchy = UKSCRStretchyScroll()
        stretchy.accessibilityIdentifier = "SCR-54-stretchy"
        row.add(UKScrollBox(stretchy, height: 260), fullWidth: true)

        row.caption("topEdgeEffect: how the list fades or cuts under a bar")
        if #available(iOS 26, *) {
            row.add(UKDemoLink("The scroll edge effect", id: "SCR-54-edge"), fullWidth: true)
        } else {
            row.add(UKNeedsNewerSystem(version: "26"), fullWidth: true)
        }
        return row
    }
}

/// A scroll view of 40 rows that fades and shrinks each row by how near it is to the bottom
/// edge. It does so in `layoutSubviews()`, which UIKit calls each time the offset changes.
final class UKSCREffectScroll: UIScrollView {
    private var rows: [UIView] = []
    private let onOffset: (Int) -> Void

    init(onOffset: @escaping (Int) -> Void) {
        self.onOffset = onOffset
        super.init(frame: .zero)
        let stack = UIStackView([], spacing: 8)
        for number in 1...40 {
            let label = UKLabel("Row \(number)", style: .bodyMedium, color: UKTheme.onSurface, lines: 1)
            label.textAlignment = .center
            let box = UKPaddingView(label, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
            box.backgroundColor = UKTheme.surfaceContainerHighest
            box.layer.cornerRadius = Radius.small
            box.layer.cornerCurve = .continuous
            rows.append(box)
            stack.addArrangedSubview(box)
        }
        addSubview(stack)
        stack.pin(to: contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        stack.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor, constant: -24).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The rows' frames must be current before they are measured.
        rows.first?.superview?.layoutIfNeeded()
        let height = bounds.height
        for row in rows {
            guard let stack = row.superview else { continue }
            let top = stack.convert(CGPoint(x: 0, y: row.center.y - row.bounds.height / 2), to: self).y - contentOffset.y
            let amount = max(0, min(1, (height - top) / 90))
            row.alpha = 0.25 + 0.75 * amount
            let scale = 0.86 + 0.14 * amount
            row.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
        onOffset(Int(contentOffset.y + adjustedContentInset.top))
    }
}

/// A photo over 12 rows. Pulled down, the photo stretches to fill the gap; scrolled up, it
/// moves at half the speed of the rows. A title stays on the photo's bottom edge.
final class UKSCRStretchyScroll: UIScrollView {
    private let header = UIView()
    private let photo = UIImageView()
    private let headerHeight: CGFloat = 140

    init() {
        super.init(frame: .zero)
        alwaysBounceVertical = true
        photo.contentMode = .scaleAspectFill
        photo.clipsToBounds = true
        photo.backgroundColor = UKTheme.accentContainer
        let url = ShopData.products[3].photos[0]
        photo.kf.setImage(with: url)
        photo.recordingImageURL(url)
        photo.accessibilityIdentifier = "SCR-54-photo"
        header.addSubview(photo)
        let title = UKLabel("Outerwear", style: .titleLarge, color: .white, lines: 1)
        let titleBox = UKPaddingView(title, insets: NSDirectionalEdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10))
        titleBox.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        titleBox.layer.cornerRadius = Radius.extraSmall
        header.addSubview(titleBox)
        titleBox.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            header.heightAnchor.constraint(equalToConstant: headerHeight),
            titleBox.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 12),
            titleBox.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12),
        ])
        let column = UIStackView([header, UKSCRRowsView(count: 12)], spacing: 0)
        addSubview(column)
        column.pin(to: contentLayoutGuide)
        column.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The header's width must be current before the photo is placed.
        header.superview?.layoutIfNeeded()
        let pulled = contentOffset.y + adjustedContentInset.top
        let width = header.bounds.width
        if pulled < 0 {
            header.clipsToBounds = false
            photo.frame = CGRect(x: 0, y: pulled, width: width, height: headerHeight - pulled)
        } else {
            header.clipsToBounds = true
            photo.frame = CGRect(x: 0, y: pulled / 2, width: width, height: headerHeight)
        }
    }
}

// MARK: - SCR-U01

extension UKListsSectionController {
    /// SCR-U01: zooming. The scroll view scales one view with a transform; the content size and
    /// offset grow with it.
    func zooming() -> UKElementRow {
        let row = UKElementRow(id: "SCR-U01", title: "Zooming")
        row.caption("Pinch the photo, from 1× to 4×, or double tap it to zoom in and out")
        let zoom = UKSCRZoomScroll()
        zoom.accessibilityIdentifier = "SCR-U01-zoom"
        let readout = UKReadout("zoom: 1.0×")
        zoom.onZoom = { scale in
            let text = "zoom: \(String(format: "%.1f", scale))×"
            if readout.text != text { readout.text = text }
        }
        row.add(UKScrollBox(zoom, height: 260), fullWidth: true)
        row.add(readout)
        return row
    }
}

/// A scroll view that zooms a product photo between 1× and 4×, with a double tap that zooms in
/// at the tap or back out.
final class UKSCRZoomScroll: UIScrollView, UIScrollViewDelegate {
    private let photo = UIImageView()
    var onZoom: ((CGFloat) -> Void)?

    init() {
        super.init(frame: .zero)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 4
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        photo.contentMode = .scaleAspectFit
        photo.isUserInteractionEnabled = true
        let url = ShopData.products[0].photos[1]
        photo.kf.setImage(with: url)
        photo.recordingImageURL(url)
        photo.accessibilityIdentifier = "SCR-U01-photo"
        addSubview(photo)
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped(_:)))
        doubleTap.numberOfTapsRequired = 2
        photo.addGestureRecognizer(doubleTap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // At 1× the photo is the size of the box; zooming scales it with a transform.
        if zoomScale == 1, photo.bounds.size != bounds.size {
            photo.frame = CGRect(origin: .zero, size: bounds.size)
            contentSize = bounds.size
        }
    }

    @objc private func doubleTapped(_ gesture: UITapGestureRecognizer) {
        if zoomScale > 1 {
            setZoomScale(1, animated: true)
        } else {
            let point = gesture.location(in: photo)
            let size = CGSize(width: bounds.width / 2.5, height: bounds.height / 2.5)
            zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
        }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        photo
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        onZoom?(zoomScale)
    }
}
