import UIKit

/// The UIKit shop. Not built yet: it says so, and leads back to the UIKit side's home.
final class UKShopController: UKController {
    /// The rest of a "-startRoute uikit/shop/…" launch argument, such as ["details", "7"].
    let start: [String]

    init(start: [String]) {
        self.start = start
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        showsSettingsButton = false
        super.viewDidLoad()
        screenName = "uikit/shop"
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: "hammer")
        configuration.text = "The UIKit shop is not built yet"
        var button = UIButton.Configuration.bordered()
        button.title = "Back to home"
        configuration.button = button
        configuration.buttonProperties.primaryAction = UIAction { _ in UKRouter.shared.openHome() }
        contentUnavailableConfiguration = configuration
    }
}
