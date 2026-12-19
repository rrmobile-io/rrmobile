import AVFoundation
import UIKit

/// SHP-06, search by photo: the camera, and a button that "finds" similar items.
///
/// A demo: no picture is taken, and the result is always the same search. For a recorder the
/// camera preview is content with no structure, which must become a placeholder (catalog row
/// PLC-05), and the screen asks for a permission in a system dialog. The navigation bar is
/// hidden, as in the SwiftUI shop; the settings button sits over the camera instead.
final class UKShopPhotoSearchController: UKShopScreen {
    private enum Access {
        case unknown, granted, denied
    }

    private var access: Access = {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .granted
        case .denied, .restricted: .denied
        default: .unknown
        }
    }()

    private let feed = UKShopCameraFeed()
    private let content = UIView()
    private let searchingOverlay = UIView()
    private var shutter: UIControl?

    override func viewDidLoad() {
        showsSettingsButton = false
        super.viewDidLoad()
        screenName = "uikit/shop/photo-search"
        view.backgroundColor = .black
        view.accessibilityIdentifier = "SHP-06-photo-screen"
        view.overrideUserInterfaceStyle = .dark

        view.addSubview(content)
        content.pin(to: view)
        makeSearchingOverlay()
        makeTopButtons()
        show()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        feed.stop()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: What shows

    private func show() {
        content.subviews.forEach { $0.removeFromSuperview() }
        let shown: UIView
        if access == .granted {
            shown = cameraView()
        } else {
            shown = permissionView()
        }
        content.addSubview(shown)
        shown.pin(to: content)
        view.bringSubviewToFront(searchingOverlay)
    }

    private func makeTopButtons() {
        var close = UIButton.Configuration.plain()
        close.image = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold))
        close.baseForegroundColor = .white
        let closeButton = UIButton(configuration: close, primaryAction: UIAction { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        closeButton.accessibilityLabel = "Close the camera"
        closeButton.accessibilityIdentifier = "SHP-06-photo-close"

        var settings = UIButton.Configuration.plain()
        settings.image = UIImage(systemName: "slider.horizontal.3", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .regular))
        settings.baseForegroundColor = .white
        let settingsButton = UIButton(configuration: settings, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            UKRouter.shared.presentSettings(from: self)
        })
        settingsButton.accessibilityLabel = "Settings and SDK panel"
        settingsButton.accessibilityIdentifier = "APP-settings"

        for button in [closeButton, settingsButton] {
            view.addSubview(button)
            button.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                button.widthAnchor.constraint(equalToConstant: 48),
                button.heightAnchor.constraint(equalToConstant: 48),
                button.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            ])
        }
        NSLayoutConstraint.activate([
            closeButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 8),
            settingsButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -8),
        ])
    }

    // MARK: Before the permission

    private func permissionView() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "camera", withConfiguration: UIImage.SymbolConfiguration(pointSize: 52)))
        icon.tintColor = .white
        icon.isAccessibilityElement = false
        // The stack fills its width: the symbol keeps its shape in the middle.
        icon.contentMode = .center
        let denied = access == .denied
        let title = UKLabel(denied ? "Camera access is off" : "Search with your camera", style: .headlineSmall, color: .white)
        let text = UKLabel(
            denied
                ? "Turn on camera access for this app in Settings to search by photo."
                : "Point your camera at something you like and the shop finds similar items. No picture is taken or saved.",
            style: .bodyLarge,
            color: UIColor.white.withAlphaComponent(0.8)
        )
        [title, text].forEach { $0.textAlignment = .center }
        let button = cameraButton(denied ? "Open Settings" : "Allow camera") { [weak self] in
            if denied {
                // iOS asks once only; after a no, the way back is the Settings app.
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } else {
                Task {
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    self?.access = granted ? .granted : .denied
                    self?.show()
                }
            }
        }
        button.accessibilityIdentifier = denied ? "SHP-06-camera-settings" : "SHP-06-camera-allow"
        let stack = UIStackView([icon, title, text, button], spacing: 16, alignment: .fill)
        stack.setCustomSpacing(24, after: text)
        stack.accessibilityIdentifier = "SHP-06-camera-permission"
        let holder = UIView()
        holder.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: holder.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: holder.safeAreaLayoutGuide.trailingAnchor, constant: -32),
        ])
        return holder
    }

    private func cameraButton(_ title: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.baseBackgroundColor = .white
        configuration.baseForegroundColor = .black
        configuration.background.cornerRadius = Radius.medium
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = AppTextStyle.labelLarge.uiFont
            return attributes
        }
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 56).isActive = true
        return button
    }

    // MARK: The camera

    private func cameraView() -> UIView {
        let holder = UIView()
        let hasCamera = feed.configure()
        if hasCamera {
            let preview = UKShopCameraPreview()
            preview.previewLayer.session = feed.session
            preview.previewLayer.videoGravity = .resizeAspectFill
            preview.isAccessibilityElement = true
            preview.accessibilityLabel = "Camera"
            preview.accessibilityIdentifier = "SHP-06-viewfinder"
            holder.addSubview(preview)
            preview.pin(to: holder)

            let frame = UIView()
            frame.layer.borderColor = UIColor.white.withAlphaComponent(0.85).cgColor
            frame.layer.borderWidth = 3
            frame.layer.cornerRadius = 28
            frame.layer.cornerCurve = .continuous
            frame.isUserInteractionEnabled = false
            holder.addSubview(frame)
            frame.translatesAutoresizingMaskIntoConstraints = false

            let hint = UKLabel("Point at a dress, a bag or a pair of glasses", style: .titleMedium, color: .white)
            hint.textAlignment = .center
            holder.addSubview(hint)
            hint.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                frame.widthAnchor.constraint(equalToConstant: 260),
                frame.heightAnchor.constraint(equalToConstant: 260),
                frame.centerXAnchor.constraint(equalTo: holder.centerXAnchor),
                frame.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
                hint.topAnchor.constraint(equalTo: holder.safeAreaLayoutGuide.topAnchor, constant: 72),
                hint.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 32),
                hint.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -32),
            ])
            feed.start()
        } else {
            let title = UKLabel("No camera", style: .headlineSmall, color: .white)
            let text = UKLabel("This device has no camera the app can use. The demo search still works: tap the button below.", style: .bodyLarge, color: UIColor.white.withAlphaComponent(0.8))
            [title, text].forEach { $0.textAlignment = .center }
            let stack = UIStackView([title, text], spacing: 8)
            stack.accessibilityIdentifier = "SHP-06-no-camera"
            holder.addSubview(stack)
            stack.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                stack.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
                stack.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 32),
                stack.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -32),
            ])
        }

        let shutter = UKShopShutterButton { [weak self] in self?.search() }
        shutter.accessibilityLabel = "Find similar items"
        shutter.accessibilityIdentifier = "SHP-06-shutter"
        holder.addSubview(shutter)
        shutter.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            shutter.centerXAnchor.constraint(equalTo: holder.centerXAnchor),
            shutter.bottomAnchor.constraint(equalTo: holder.safeAreaLayoutGuide.bottomAnchor, constant: -40),
        ])
        self.shutter = shutter
        return holder
    }

    private func makeSearchingOverlay() {
        searchingOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        searchingOverlay.alpha = 0
        searchingOverlay.isHidden = true
        let spinner = UIActivityIndicatorView(style: .large)
        spinner.color = UKTheme.onSurface
        spinner.startAnimating()
        let text = UKLabel("Looking for similar items…", style: .bodyLarge)
        let stack = UIStackView([spinner, text], spacing: 16, alignment: .center)
        let card = UKPaddingView(stack, insets: NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
        card.backgroundColor = UKTheme.surfaceContainerHigh
        UKShopStyle.round(card, Radius.large)
        searchingOverlay.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: searchingOverlay.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: searchingOverlay.centerYAnchor),
        ])
        view.addSubview(searchingOverlay)
        searchingOverlay.pin(to: view)
    }

    /// The fake search: a short wait, then always the same result.
    private func search() {
        shutter?.isEnabled = false
        searchingOverlay.isHidden = false
        UIView.animate(withDuration: 0.2) { self.searchingOverlay.alpha = 1 }
        UIAccessibility.post(notification: .announcement, argument: "Looking for similar items…")
        Task {
            try? await Task.sleep(for: .milliseconds(1500))
            shop.photoSearchQuery = "dress"
            navigationController?.popViewController(animated: true)
        }
    }
}

/// The round white button of the camera.
private final class UKShopShutterButton: UKPressableControl {
    init(action: @escaping () -> Void) {
        super.init(frame: .zero)
        let ring = UIView()
        ring.layer.borderColor = UIColor.white.withAlphaComponent(0.5).cgColor
        ring.layer.borderWidth = 4
        ring.layer.cornerRadius = 42
        ring.isUserInteractionEnabled = false
        let disc = UIView()
        disc.backgroundColor = .white
        disc.layer.cornerRadius = 38
        disc.isUserInteractionEnabled = false
        let glass = UIImageView(image: UIImage(systemName: "magnifyingglass", withConfiguration: UIImage.SymbolConfiguration(pointSize: 28, weight: .semibold)))
        glass.tintColor = .black
        addSubview(ring)
        ring.pin(to: self)
        addSubview(disc)
        disc.pin(to: self, insets: NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
        disc.addSubview(glass)
        glass.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 84),
            heightAnchor.constraint(equalToConstant: 84),
            glass.centerXAnchor.constraint(equalTo: disc.centerXAnchor),
            glass.centerYAnchor.constraint(equalTo: disc.centerYAnchor),
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override var isEnabled: Bool {
        didSet { accessibilityTraits = isEnabled ? .button : [.button, .notEnabled] }
    }
}

/// The capture session: a preview only, from the back camera or else the front one.
/// The session is started and stopped off the main thread, as AVFoundation asks.
private nonisolated final class UKShopCameraFeed: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "io.rrmobile.demo.uikit.camera")
    private var configured = false

    /// Adds the camera. Returns false when the device has none.
    func configure() -> Bool {
        if configured { return true }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else { return false }
        session.addInput(input)
        configured = true
        return true
    }

    func start() {
        queue.async {
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }
}

/// The camera's picture: a view whose layer is the preview layer.
private final class UKShopCameraPreview: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        // The layer class above makes this cast always succeed.
        layer as! AVCaptureVideoPreviewLayer
    }
}
