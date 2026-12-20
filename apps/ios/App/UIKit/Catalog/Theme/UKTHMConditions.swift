import UIKit

// Rows THM-05 to THM-07 of the section "Theme and conditions": the window's size, the app's
// lifecycle and VoiceOver.

extension UKThemeSectionController {
    // MARK: - THM-05

    /// The window's size and size classes, which change when the phone turns. A replay must
    /// take the new size, and the layout that follows from it.
    func windowSizeRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-05",
            title: "Rotation and window size",
            note: "Turn the phone. The window changes its size, and with it the size classes. On an iPad, Split View and Stage Manager change the window's size with no rotation at all."
        )
        row.add(UKTHMTraitReadout([UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self], id: "THM-05-classes") { view in
            "size classes: width \(Self.name(view.traitCollection.horizontalSizeClass)), height \(Self.name(view.traitCollection.verticalSizeClass))"
        })
        row.add(UKTHMTraitReadout([UITraitVerticalSizeClass.self], id: "THM-05-window") { view in
            guard let size = view.window?.bounds.size else { return "window: unknown" }
            return "window: \(Int(size.width)) x \(Int(size.height)) points, \(size.width > size.height ? "landscape" : "portrait")"
        })
        row.add(UKTHMTraitReadout([]) { view in
            "this row: \(Int(view.bounds.width)) points wide"
        }, fullWidth: true)
        let transition = UKReadout("viewWillTransition(to:with:): not called yet")
        transition.accessibilityIdentifier = "THM-05-transition"
        windowWillChange = { [weak transition] size in
            transition?.text = "viewWillTransition(to:with:): \(Int(size.width)) x \(Int(size.height))"
        }
        row.add(transition)

        row.caption("Three blocks: in a column, and in a row when the height is compact")
        let blocks = UIStackView([UKBlock("Photos", tone: .strong), UKBlock("Details", tone: .accent), UKBlock("Reviews")], spacing: 8, alignment: .leading)
        blocks.accessibilityIdentifier = "THM-05-blocks"
        let arrange = { (stack: UIStackView) in
            let compact = stack.traitCollection.verticalSizeClass == .compact
            stack.axis = compact ? .horizontal : .vertical
        }
        blocks.registerForTraitChanges([UITraitVerticalSizeClass.self]) { (stack: UIStackView, _: UITraitCollection) in
            arrange(stack)
        }
        arrange(blocks)
        row.add(blocks)

        row.caption("The wide version only where there is room for it, as ViewThatFits does")
        let fits = UKTHMFits(
            wide: UKBlock("Wide: this version needs 560 points of width", tone: .accent),
            narrow: UKBlock("Narrow: there is no room for the wide version"),
            wideWidth: 560
        )
        fits.accessibilityIdentifier = "THM-05-fits"
        row.add(fits, fullWidth: true)
        return row
    }

    private static func name(_ sizeClass: UIUserInterfaceSizeClass) -> String {
        switch sizeClass {
        case .compact: "compact"
        case .regular: "regular"
        default: "unknown"
        }
    }

    // MARK: - THM-06

    /// The scene's lifecycle: active, inactive, in the background. The recorder pauses and
    /// resumes with it, and the log shows what it saw.
    func lifecycleRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-06",
            title: "App lifecycle",
            note: "The scene is active, inactive or in the background. Go to the Home screen or open the app switcher, and come back: the scene's notifications are listed here."
        )
        let state = UKReadout("activationState: foreground active")
        state.accessibilityIdentifier = "THM-06-phase"
        row.add(state)
        row.caption("The last notifications, newest first")
        let log = UKReadout("none yet")
        log.accessibilityIdentifier = "THM-06-log"
        row.add(log)
        let titles: [Notification.Name: String] = [
            UIScene.willEnterForegroundNotification: "willEnterForeground",
            UIScene.didActivateNotification: "didActivate",
            UIScene.willDeactivateNotification: "willDeactivate",
            UIScene.didEnterBackgroundNotification: "didEnterBackground",
        ]
        var lines: [String] = []
        keep.append(UKTHMNotifications(Array(titles.keys)) { [weak state, weak log] notification in
            let time = Date.now.formatted(date: .omitted, time: .standard)
            lines.insert("\(time)  \(titles[notification.name] ?? notification.name.rawValue)", at: 0)
            lines = Array(lines.prefix(6))
            log?.text = lines.joined(separator: "\n")
            state?.text = "activationState: \(Self.name((notification.object as? UIScene)?.activationState))"
        })
        return row
    }

    private static func name(_ state: UIScene.ActivationState?) -> String {
        switch state {
        case .foregroundActive: "foreground active"
        case .foregroundInactive: "foreground inactive"
        case .background: "background"
        case .unattached: "unattached"
        default: "unknown"
        }
    }

    // MARK: - THM-07

    /// What VoiceOver reads: names, headings, groups, order, values and actions the app sets.
    /// They are part of the view tree the recorder reads, though nothing on screen shows them.
    func voiceOverRow() -> UKElementRow {
        let row = UKElementRow(
            id: "THM-07",
            title: "VoiceOver",
            note: "What each view says is set by the app. The frame VoiceOver draws around the view it is on, and the speech, are the system's: they are above the app, not in it."
        )
        let status = UKReadout()
        status.accessibilityIdentifier = "THM-07-voiceover"
        let updateStatus = { [weak status] in
            status?.text = "VoiceOver: \(UIAccessibility.isVoiceOverRunning ? "on" : "off")"
        }
        updateStatus()
        keep.append(UKTHMNotifications([UIAccessibility.voiceOverStatusDidChangeNotification]) { _ in updateStatus() })
        row.add(status)

        row.caption("accessibilityTraits header: read as a heading")
        let heading = UKLabel("Delivery", style: .titleMedium)
        heading.accessibilityTraits = .header
        row.add(heading)

        row.caption("A button with a symbol and no text: accessibilityLabel gives it a name")
        var saved = false
        let save = UIButton(configuration: .bordered())
        save.configuration?.image = UIImage(systemName: "bookmark")
        save.accessibilityLabel = "Save for later"
        save.accessibilityIdentifier = "THM-07-save"
        save.addAction(UIAction { [weak save] _ in
            saved.toggle()
            save?.configuration?.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
            save?.accessibilityLabel = saved ? "Remove from saved items" : "Save for later"
        }, for: .primaryActionTriggered)
        row.add(save)

        row.caption("isAccessibilityElement on the card: three views read as one. The symbol is not read")
        let combined = Self.orderCard()
        combined.isAccessibilityElement = true
        combined.accessibilityLabel = "Order 1042, Arrives on Tuesday"
        combined.accessibilityIdentifier = "THM-07-combined"
        row.add(combined, fullWidth: true)

        row.caption("accessibilityElements: the price is read before the name, against the order on screen")
        let name = UKLabel("Linen shirt", style: .bodyLarge)
        let price = UKLabel("$59.00", style: .titleSmall)
        price.setContentHuggingPriority(.required, for: .horizontal)
        let reordered = UIStackView([name, price], axis: .horizontal, spacing: 12, alignment: .firstBaseline)
        reordered.accessibilityElements = [price, name]
        reordered.accessibilityIdentifier = "THM-07-reordered"
        row.add(UKOVLBox(reordered), fullWidth: true)

        row.caption("accessibilityCustomActions: VoiceOver offers two actions on the card, by swiping up and down")
        let actionReadout = UKReadout("last action: none")
        let actions = Self.orderCard()
        actions.isAccessibilityElement = true
        actions.accessibilityLabel = "Order 1042, Arrives on Tuesday"
        actions.accessibilityIdentifier = "THM-07-actions"
        actions.accessibilityCustomActions = ["Track the parcel", "Return the order"].map { title in
            UIAccessibilityCustomAction(name: title) { [weak actionReadout] _ in
                actionReadout?.text = "last action: \(title)"
                return true
            }
        }
        row.add(actions, fullWidth: true)
        row.add(actionReadout)

        row.caption("An adjustable element: five stars read as one value, changed by swiping up and down")
        let ratingReadout = UKReadout("rating: 3 of 5")
        let rating = UKTHMRating { [weak ratingReadout] value in
            ratingReadout?.text = "rating: \(value) of 5"
        }
        rating.accessibilityIdentifier = "THM-07-rating"
        row.add(rating)
        row.add(ratingReadout)
        return row
    }

    private static func orderCard() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "shippingbox.fill"))
        icon.tintColor = UKTheme.accent
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let texts = UIStackView([
            UKLabel("Order 1042", style: .titleSmall),
            UKLabel("Arrives on Tuesday", style: .bodySmall, color: UKTheme.onSurfaceVariant),
        ], spacing: 2, alignment: .leading)
        return UKOVLBox(UIStackView([icon, texts], axis: .horizontal, spacing: 12, alignment: .center))
    }
}

/// Runs an action for each of some notifications, all of them posted on the main thread, for
/// as long as the section keeps it. The notification center lets go of it when it goes away.
final class UKTHMNotifications: NSObject {
    private let action: (Notification) -> Void

    init(_ names: [Notification.Name], action: @escaping (Notification) -> Void) {
        self.action = action
        super.init()
        for name in names {
            NotificationCenter.default.addObserver(self, selector: #selector(received(_:)), name: name, object: nil)
        }
    }

    @objc private func received(_ notification: Notification) {
        action(notification)
    }
}

/// Shows the wide view where the width allows it and the narrow one otherwise, as SwiftUI's
/// `ViewThatFits` does.
final class UKTHMFits: UIView {
    private let wide: UIView
    private let narrow: UIView
    private let wideWidth: CGFloat

    init(wide: UIView, narrow: UIView, wideWidth: CGFloat) {
        self.wide = wide
        self.narrow = narrow
        self.wideWidth = wideWidth
        super.init(frame: .zero)
        let stack = UIStackView([wide, narrow], spacing: 0, alignment: .leading)
        addSubview(stack)
        stack.pin(to: self)
        wide.isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        let fits = bounds.width >= wideWidth
        if wide.isHidden == fits {
            wide.isHidden = !fits
            narrow.isHidden = fits
        }
        super.layoutSubviews()
    }
}

/// Five stars that VoiceOver reads as one adjustable value. A tap on a star sets the rating;
/// VoiceOver changes it with a swipe up or down.
final class UKTHMRating: UIView {
    private var stars: [UIButton] = []
    private let changed: (Int) -> Void
    private(set) var rating = 3 {
        didSet {
            update()
            changed(rating)
        }
    }

    init(changed: @escaping (Int) -> Void) {
        self.changed = changed
        super.init(frame: .zero)
        for index in 1...5 {
            let star = UIButton(configuration: .plain(), primaryAction: UIAction { [weak self] _ in self?.rating = index })
            star.accessibilityIdentifier = "THM-07-star-\(index)"
            star.widthAnchor.constraint(equalToConstant: 36).isActive = true
            star.heightAnchor.constraint(equalToConstant: 36).isActive = true
            stars.append(star)
        }
        let stack = UIStackView(stars, axis: .horizontal, spacing: 4)
        addSubview(stack)
        stack.pin(to: self)
        isAccessibilityElement = true
        accessibilityLabel = "Rating"
        accessibilityTraits = .adjustable
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func accessibilityIncrement() {
        rating = min(rating + 1, 5)
    }

    override func accessibilityDecrement() {
        rating = max(rating - 1, 1)
    }

    private func update() {
        for (index, star) in stars.enumerated() {
            let on = index < rating
            star.configuration?.image = UIImage(systemName: on ? "star.fill" : "star", withConfiguration: UIImage.SymbolConfiguration(textStyle: .title3))
            star.tintColor = on ? UKTheme.accent : UKTheme.outline
        }
        accessibilityValue = "\(rating) of 5"
    }
}
