import AVKit
import UIKit
import WebKit

/// The photos of a product, one page each, with dots below. Each photo can be pinched, turned and
/// dragged; a double tap puts it back (catalog rows SCR-09 and GES-06). A paging scroll view
/// holds the pages; while a photo is zoomed, a drag moves the photo, not the pager.
final class UKShopPhotoPager: UIView, UIScrollViewDelegate {
    private let product: Product
    private let pager = UIScrollView()
    private let pages = UIStackView([], axis: .horizontal)
    private var photos: [UKShopZoomablePhoto] = []
    private var dots: [UIView] = []
    private var dotWidths: [NSLayoutConstraint] = []
    private let dotRow = UIStackView([], axis: .horizontal, spacing: 6, alignment: .center)
    private var page = 0
    private var direction: UIUserInterfaceLayoutDirection?

    /// The height of the photos, without the dots.
    var photosHeightAnchor: NSLayoutDimension { pager.heightAnchor }

    init(product: Product) {
        self.product = product
        super.init(frame: .zero)
        pager.isPagingEnabled = true
        pager.showsHorizontalScrollIndicator = false
        pager.delegate = self
        pager.accessibilityIdentifier = "SHP-07-photos"
        pager.addSubview(pages)
        pages.pin(to: pager.contentLayoutGuide)
        pages.heightAnchor.constraint(equalTo: pager.frameLayoutGuide.heightAnchor).isActive = true
        for (index, url) in product.photos.enumerated() {
            let photo = UKShopZoomablePhoto(url: url)
            photo.accessibilityLabel = "\(product.name), photo \(index + 1) of \(product.photos.count)"
            photo.accessibilityIdentifier = "SHP-07-photo-\(index)"
            photo.zoomChanged = { [weak self] zoomed in self?.pager.isScrollEnabled = !zoomed }
            pages.addArrangedSubview(photo)
            photo.widthAnchor.constraint(equalTo: pager.frameLayoutGuide.widthAnchor).isActive = true
            photos.append(photo)
        }

        for _ in product.photos {
            let dot = UIView()
            dot.layer.cornerRadius = 4
            dot.translatesAutoresizingMaskIntoConstraints = false
            let width = dot.widthAnchor.constraint(equalToConstant: 8)
            NSLayoutConstraint.activate([width, dot.heightAnchor.constraint(equalToConstant: 8)])
            dotRow.addArrangedSubview(dot)
            dots.append(dot)
            dotWidths.append(width)
        }
        dotRow.isAccessibilityElement = true
        dotRow.accessibilityIdentifier = "SHP-07-photo-dots"
        let dotHolder = UIStackView([dotRow], spacing: 0, alignment: .center)

        let stack = UIStackView([pager, dotHolder], spacing: 12)
        addSubview(stack)
        stack.pin(to: self)
        updateDots()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The first page is at the leading edge: the right one in a right-to-left layout.
        let now = effectiveUserInterfaceLayoutDirection
        if now != direction, pager.contentSize.width > 0 {
            direction = now
            scroll(to: page, animated: false)
        }
    }

    private func scroll(to index: Int, animated: Bool) {
        let width = pager.bounds.width
        guard width > 0 else { return }
        let position = effectiveUserInterfaceLayoutDirection == .rightToLeft ? photos.count - 1 - index : index
        pager.setContentOffset(CGPoint(x: CGFloat(position) * width, y: 0), animated: animated)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let width = scrollView.bounds.width
        guard width > 0 else { return }
        var index = Int((scrollView.contentOffset.x / width).rounded())
        if effectiveUserInterfaceLayoutDirection == .rightToLeft {
            index = photos.count - 1 - index
        }
        index = min(max(index, 0), photos.count - 1)
        guard index != page else { return }
        page = index
        UIView.animate(withDuration: 0.2, delay: 0, options: .curveEaseOut) {
            self.updateDots()
            self.dotRow.layoutIfNeeded()
        }
    }

    private func updateDots() {
        for (index, dot) in dots.enumerated() {
            dot.backgroundColor = index == page ? UKTheme.primary : UKTheme.outlineVariant
            dotWidths[index].constant = index == page ? 22 : 8
        }
        dotRow.accessibilityLabel = "Photo \(page + 1) of \(photos.count)"
    }
}

/// One photo that can be zoomed from 1 to 4 times, turned with two fingers, and dragged while it
/// is zoomed. While it is not zoomed a drag goes to the pager.
private final class UKShopZoomablePhoto: UIView, UIGestureRecognizerDelegate {
    var zoomChanged: (Bool) -> Void = { _ in }

    private let image = UIImageView()
    private var scale: CGFloat = 1
    private var angle: CGFloat = 0
    private var offset = CGPoint.zero
    private var startScale: CGFloat = 1
    private var startAngle: CGFloat = 0
    private var startOffset = CGPoint.zero
    private lazy var drag = UIPanGestureRecognizer(target: self, action: #selector(dragged(_:)))

    init(url: URL) {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        clipsToBounds = true
        image.contentMode = .scaleAspectFit
        addSubview(image)
        image.pin(to: self, insets: NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
        UKShopImages.load(url, into: image)
        isAccessibilityElement = true
        accessibilityTraits = .image

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
        let rotate = UIRotationGestureRecognizer(target: self, action: #selector(rotated(_:)))
        pinch.delegate = self
        rotate.delegate = self
        drag.delegate = self
        drag.isEnabled = false
        let reset = UITapGestureRecognizer(target: self, action: #selector(resetTapped))
        reset.numberOfTapsRequired = 2
        [pinch, rotate, drag, reset].forEach(addGestureRecognizer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        // Pinch and turn work together; neither lets the pager scroll at the same time.
        other.view === self
    }

    @objc private func pinched(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .changed:
            scale = min(max(startScale * gesture.scale, 1), 4)
            apply()
        case .ended, .cancelled:
            startScale = scale
            if scale == 1 {
                offset = .zero
                startOffset = .zero
                UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0) { self.apply() }
            }
            zoomed()
        default:
            break
        }
    }

    @objc private func rotated(_ gesture: UIRotationGestureRecognizer) {
        switch gesture.state {
        case .changed:
            angle = startAngle + gesture.rotation
            apply()
        case .ended, .cancelled:
            startAngle = angle
        default:
            break
        }
    }

    @objc private func dragged(_ gesture: UIPanGestureRecognizer) {
        let moved = gesture.translation(in: self)
        switch gesture.state {
        case .changed:
            offset = CGPoint(x: startOffset.x + moved.x, y: startOffset.y + moved.y)
            apply()
        case .ended, .cancelled:
            startOffset = offset
        default:
            break
        }
    }

    @objc private func resetTapped() {
        scale = 1
        angle = 0
        offset = .zero
        startScale = 1
        startAngle = 0
        startOffset = .zero
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0) { self.apply() }
        zoomed()
    }

    private func zoomed() {
        drag.isEnabled = scale > 1
        zoomChanged(scale > 1)
    }

    private func apply() {
        image.transform = CGAffineTransform(translationX: offset.x, y: offset.y)
            .rotated(by: angle)
            .scaledBy(x: scale, y: scale)
    }
}

/// A short silent clip that loops, in the system's video player (catalog row PLC-01). A recorder
/// gets no structure from a video: it must show a placeholder.
final class UKShopVideoView: UIView {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private let controller = AVPlayerViewController()

    init() {
        super.init(frame: .zero)
        player.isMuted = true
        if let url = Bundle.main.url(forResource: "product_clip", withExtension: "mp4") {
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        }
        controller.player = player
        controller.view.backgroundColor = .black
        backgroundColor = .black
        UKShopStyle.round(self, Radius.medium)
        clipsToBounds = true
        accessibilityIdentifier = "SHP-07-video"
        addSubview(controller.view)
        controller.view.pin(to: self)
        heightAnchor.constraint(equalTo: widthAnchor, multiplier: 9.0 / 16.0).isActive = true

        let badge = UKLabel("Demo clip", style: .labelMedium, color: .white, lines: 1)
        let badgeBox = UKPaddingView(badge, insets: NSDirectionalEdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
        badgeBox.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        UKShopStyle.round(badgeBox, Radius.extraSmall)
        badgeBox.isUserInteractionEnabled = false
        addSubview(badgeBox)
        badgeBox.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badgeBox.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            badgeBox.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        // The player's controls belong to a view controller: it joins the screen's.
        if window != nil, controller.parent == nil, let screen = next(of: UIViewController.self) {
            screen.addChild(controller)
            controller.didMove(toParent: screen)
        }
    }

    func pause() {
        player.pause()
    }

    private func next<T>(of type: T.Type) -> T? {
        var responder: UIResponder? = self.next
        while let current = responder {
            if let found = current as? T { return found }
            responder = current.next
        }
        return nil
    }
}

/// The size guide: a page that ships with the app, shown in a web view in a sheet (catalog row
/// PLC-03). JavaScript is off; the page has none.
final class UKShopSizeGuideController: UIViewController {
    private let web: WKWebView = {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        return WKWebView(frame: .zero, configuration: configuration)
    }()

    /// The theme the page was loaded with; it is loaded again only when the theme changes.
    private var loadedDark: Bool?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        view.accessibilityIdentifier = "SHP-07-size-guide"
        title = "Size guide"
        let close = UIBarButtonItem(image: UIImage(systemName: "xmark"), primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        close.accessibilityLabel = "Close"
        close.accessibilityIdentifier = "SHP-07-size-guide-close"
        navigationItem.rightBarButtonItem = close

        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.accessibilityIdentifier = "SHP-07-size-guide-web"
        view.addSubview(web)
        web.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        load()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller: UKShopSizeGuideController, _: UITraitCollection) in
            controller.load()
        }
    }

    private func load() {
        let dark = traitCollection.userInterfaceStyle == .dark
        guard loadedDark != dark else { return }
        loadedDark = dark
        guard let url = Bundle.main.url(forResource: "size_guide", withExtension: "html"),
              let page = try? String(contentsOf: url, encoding: .utf8)
        else { return }
        web.loadHTMLString(page.replacingOccurrences(of: "{{theme}}", with: dark ? "dark" : "light"), baseURL: url.deletingLastPathComponent())
    }
}
