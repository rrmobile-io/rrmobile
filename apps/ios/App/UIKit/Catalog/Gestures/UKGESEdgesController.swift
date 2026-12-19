import UIKit

/// The screen of GES-11: the edges of the screen, where the system's gestures start.
///
/// A screen can ask the system to let the app have the first swipe from an edge
/// (`preferredScreenEdgesDeferringSystemGestures`) and to hide the home indicator
/// (`prefersHomeIndicatorAutoHidden`). The system asks the controller at the root of the window,
/// which passes the question on to the child it names; the lines below say whether the question
/// reaches this screen.
final class UKGESEdgesController: UKDemoController {
    private var deferBottom = false
    private var hideOverlays = false
    private var drags = 0
    private var edgeDrags = 0
    private var last = "nothing yet"
    private let readout = UKReadout()
    private let asked = UKReadout()

    init() {
        super.init(title: "System gesture areas", id: "GES-11-edges")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let deferSwitch = UKGFXToggle("Defer system gestures at the bottom edge", id: "GES-11-defer") { [weak self] on in
            self?.deferBottom = on
            self?.setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
            self?.show()
        }
        let overlaySwitch = UKGFXToggle("Hide the home indicator", id: "GES-11-overlays") { [weak self] on in
            self?.hideOverlays = on
            self?.setNeedsUpdateOfHomeIndicatorAutoHidden()
            self?.show()
        }
        readout.accessibilityIdentifier = "GES-11-readout"
        let column = UIStackView([
            deferSwitch,
            UKLabel("On: the first swipe up from the bottom edge goes to the app, and only a second one goes home.", style: .bodySmall, color: UKTheme.onSurfaceVariant),
            overlaySwitch,
            UKLabel("On: the home indicator fades out after a moment.", style: .bodySmall, color: UKTheme.onSurfaceVariant),
            UKLabel("Back swipe: drag from the leading edge of the screen. The navigation controller takes that drag before the screen sees it. "
                + "A drag from the trailing edge is the screen's own: a UIScreenEdgePanGestureRecognizer.", style: .bodySmall, color: UKTheme.onSurfaceVariant),
            readout,
            asked,
        ], spacing: 12)

        let area = UIView()
        area.backgroundColor = UKTheme.surfaceContainerHigh
        area.layer.cornerRadius = Radius.medium
        area.layer.cornerCurve = .continuous
        area.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        area.accessibilityIdentifier = "GES-11-area"
        let words = UKLabel("This area reaches the bottom edge of the screen. Drag in it, and up from the edge.", style: .labelMedium, color: UKTheme.onSurfaceVariant)
        words.textAlignment = .center
        area.addSubview(words)
        words.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            words.centerYAnchor.constraint(equalTo: area.centerYAnchor),
            words.leadingAnchor.constraint(equalTo: area.leadingAnchor, constant: 16),
            words.trailingAnchor.constraint(equalTo: area.trailingAnchor, constant: -16),
        ])
        let pan = UKGESHandler.on(UIPanGestureRecognizer()) { [weak self] pan in
            guard pan.state == .ended, let self else { return }
            let moved = pan.translation(in: pan.view)
            self.drags += 1
            self.last = "moved \(Int(moved.x)), \(Int(moved.y))"
            self.show()
        }
        // A drag in the area is the area's, also when the text is large and the page scrolls.
        pan.gesHold(UKGESDelegate())
        area.addGestureRecognizer(pan)

        // The page scrolls when the text is large. The area fills what is left of the screen, down
        // to its bottom edge, and is at least 200 points high.
        let scroll = UIScrollView()
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.alwaysBounceVertical = false
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let content = UIView()
        scroll.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(column)
        content.addSubview(area)
        column.translatesAutoresizingMaskIntoConstraints = false
        area.translatesAutoresizingMaskIntoConstraints = false
        let fill = content.heightAnchor.constraint(greaterThanOrEqualTo: scroll.frameLayoutGuide.heightAnchor)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            // Past the safe area, down to the edge of the screen.
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            fill,
            column.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),
            column.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            column.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            area.topAnchor.constraint(equalTo: column.bottomAnchor, constant: 12),
            area.leadingAnchor.constraint(equalTo: column.leadingAnchor),
            area.trailingAnchor.constraint(equalTo: column.trailingAnchor),
            area.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            area.heightAnchor.constraint(greaterThanOrEqualToConstant: 200),
        ])
        words.topAnchor.constraint(greaterThanOrEqualTo: area.topAnchor, constant: 16).isActive = true

        // The trailing edge: the screen's own edge recognizer. The leading edge is the back swipe's.
        let edge = UKGESHandler.on(UIScreenEdgePanGestureRecognizer()) { [weak self] edge in
            guard edge.state == .ended, let self else { return }
            self.edgeDrags += 1
            self.show()
        }
        edge.edges = view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? .left : .right
        view.addGestureRecognizer(edge)
        show()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        show()
    }

    private func show() {
        readout.text = "drags the area got: \(drags), last: \(last), from the trailing edge: \(edgeDrags)"
        // What the window's root controller answers, after it passed the question on or not.
        var root = view.window?.rootViewController
        while let presented = root?.presentedViewController { root = presented }
        let edgesTarget = Self.answering(root, \.childForScreenEdgesDeferringSystemGestures)
        let indicatorTarget = Self.answering(root, \.childForHomeIndicatorAutoHidden)
        asked.text = "asked about the edges: \(edgesTarget === self ? "this screen" : "not this screen"), "
            + "about the home indicator: \(indicatorTarget === self ? "this screen" : "not this screen")"
    }

    /// The controller the system ends up asking: the root, or the child it names, and so on down.
    private static func answering(_ root: UIViewController?, _ child: KeyPath<UIViewController, UIViewController?>) -> UIViewController? {
        var current = root
        while let next = current?[keyPath: child] { current = next }
        return current
    }

    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        deferBottom ? .bottom : []
    }

    override var prefersHomeIndicatorAutoHidden: Bool {
        hideOverlays
    }
}
