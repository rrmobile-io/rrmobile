import UIKit

/// The first screen of the UIKit side: the switch back to SwiftUI, and the ways into the UIKit
/// shop and the UIKit catalog. It mirrors the SwiftUI side's `HomeScreen`.
final class UKHomeController: UKController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "rrmobile"
        navigationItem.largeTitleDisplayMode = .never
        screenName = "uikit/home"
        view.accessibilityIdentifier = "HOME"

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        scroll.pin(to: view)

        let kicker = UKLabel("EXAMPLE APP", style: .labelLarge, color: UKTheme.accent)
        let heading = UKLabel("iOS,\nUIKit.", style: .displaySmall)
        let intro = UKLabel(
            "Two ways to exercise the recorder: a realistic shop, and a catalog of every UIKit element.",
            style: .bodyLarge,
            color: UKTheme.onSurfaceVariant
        )

        let toolkit = UISegmentedControl(items: ["SwiftUI", "UIKit"])
        toolkit.selectedSegmentIndex = 1
        toolkit.accessibilityIdentifier = "HOME-toolkit"
        toolkit.addAction(UIAction { _ in
            if toolkit.selectedSegmentIndex == 0 {
                UKRouter.shared.showSwiftUI()
            }
        }, for: .valueChanged)

        let shop = UKHomeCard(
            kicker: "REALISTIC FLOW",
            title: "Shop",
            caption: "Clothes, shoes and accessories. Starts at login.",
            container: UKTheme.primary,
            content: UKTheme.onPrimary,
            identifier: "HOME-shop"
        ) {
            UKRouter.shared.openShop()
        }
        let catalog = UKHomeCard(
            kicker: "\(UKCatalogSections.all.count) SECTIONS, \(UKCatalogSections.elementCount) ELEMENTS",
            title: "Catalog",
            caption: "Every UIKit element, one section at a time.",
            container: UKTheme.surfaceContainerHigh,
            content: UKTheme.onSurface,
            identifier: "HOME-catalog"
        ) { [weak self] in
            self?.navigationController?.pushViewController(UKCatalogController(), animated: true)
        }
        let footer = UKLabel(
            "The UIKit side is the SwiftUI side's twin: the same shop and the same catalog sections, built with UIKit only. No SwiftUI is on the screen while it shows. Everything uses fake data.",
            style: .bodySmall,
            color: UKTheme.onSurfaceVariant
        )

        let stack = UIStackView([kicker, heading, intro, toolkit, shop, catalog, footer], spacing: 0)
        stack.setCustomSpacing(8, after: kicker)
        stack.setCustomSpacing(12, after: heading)
        stack.setCustomSpacing(20, after: intro)
        stack.setCustomSpacing(28, after: toolkit)
        stack.setCustomSpacing(16, after: shop)
        stack.setCustomSpacing(24, after: catalog)
        scroll.addSubview(stack)
        stack.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 8, leading: 24, bottom: 32, trailing: 24))
        stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48).isActive = true
    }
}

/// One of the two big cards of the home screen.
private final class UKHomeCard: UKPressableControl {
    private let action: () -> Void

    init(kicker: String, title: String, caption: String, container: UIColor, content: UIColor, identifier: String, action: @escaping () -> Void) {
        self.action = action
        super.init(frame: .zero)
        backgroundColor = container
        layer.cornerRadius = Radius.large
        layer.cornerCurve = .continuous
        accessibilityIdentifier = identifier
        isAccessibilityElement = true
        accessibilityLabel = "\(title). \(caption)"
        accessibilityTraits = .button

        let kickerLabel = UKLabel(kicker, style: .labelMedium, color: content)
        let titleLabel = UKLabel(title, style: .displaySmall, color: content)
        let captionLabel = UKLabel(caption, style: .bodyMedium, color: content)
        let open = UKLabel("Open", style: .labelLarge, color: content)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .footnote, scale: .default).applying(UIImage.SymbolConfiguration(weight: .semibold))))
        chevron.tintColor = content
        let openRow = UIStackView([open, chevron], axis: .horizontal, spacing: 4, alignment: .center)
        let spacer = UIView()
        let stack = UIStackView([kickerLabel, titleLabel, captionLabel, spacer, openRow], spacing: 0, alignment: .leading)
        stack.setCustomSpacing(8, after: kickerLabel)
        stack.setCustomSpacing(4, after: titleLabel)
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.pin(to: self, insets: NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
        spacer.heightAnchor.constraint(greaterThanOrEqualToConstant: 24).isActive = true
        heightAnchor.constraint(greaterThanOrEqualToConstant: 184).isActive = true
        addAction(UIAction { [weak self] _ in self?.action() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}
