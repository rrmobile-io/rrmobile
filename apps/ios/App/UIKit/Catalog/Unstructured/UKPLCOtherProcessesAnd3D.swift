import ARKit
import GLKit
import LinkPresentation
import MapKit
import OpenGLES
import PDFKit
import PencilKit
// PhotosUI declares PHPickerMode.compact as a variable; this import lets the row read it.
@preconcurrency import PhotosUI
import QuickLook
import SceneKit
import SpriteKit
import UIKit

/// Rows PLC-51 to PLC-53, PLC-U01 and PLC-U02 of the section "Content with no structure".
enum UKPLCMoreRows {
    // MARK: - PLC-51

    static func otherProcesses(in controller: UIViewController) -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-51",
            title: "Views another process draws",
            note: "These are on the app's screen, and the app cannot look inside them: the system draws them in a process "
                + "of its own, so that the app sees no photo, no clipboard and no tap it was not given."
        )
        row.caption("PHPickerViewController, embedded: the photo library inside the app's own screen")
        let photos = UKPLCPhotos()
        controller.addChild(photos.picker)
        let frame = UKPLCFrame(photos.picker.view, height: 252)
        frame.accessibilityIdentifier = "PLC-51-photos"
        photos.picker.didMove(toParent: controller)
        row.add(frame, fullWidth: true)
        row.add(photos.line, fullWidth: true)

        row.caption("UIPasteControl: the system draws the Paste button, and the app reads the clipboard only when it is tapped")
        let receiver = UKPLCPasteReceiver()
        let copy = ukButton("Copy a code", id: "PLC-51-copy") {
            UIPasteboard.general.string = "SPRING24"
        }
        let paste = UIPasteControl(configuration: {
            let configuration = UIPasteControl.Configuration()
            configuration.displayMode = .iconAndLabel
            configuration.cornerStyle = .capsule
            return configuration
        }())
        paste.target = receiver
        paste.accessibilityIdentifier = "PLC-51-paste"
        row.add(UIStackView([copy, paste, receiver], axis: .horizontal, spacing: 12, alignment: .center))
        row.add(receiver.line, fullWidth: true)

        row.caption("UIEventAttributionView over an ad: the system, not the app, notes that the ad was tapped")
        let ad = UKPLCAd()
        ad.accessibilityIdentifier = "PLC-51-ad"
        row.add(ad, fullWidth: true)
        row.add(ad.line, fullWidth: true)

        row.caption("LPLinkView: a link preview, here with made-up metadata and no network")
        let metadata = LPLinkMetadata()
        metadata.originalURL = URL(string: "https://example.com/spring")
        metadata.url = metadata.originalURL
        metadata.title = "Spring collection: linen and cotton"
        // An icon and no picture: the preview stays one line high.
        metadata.iconProvider = NSItemProvider(object: UKGFXPictures.swatch(side: 60, traits: UITraitCollection(userInterfaceStyle: .light)))
        let link = LPLinkView(metadata: metadata)
        link.accessibilityIdentifier = "PLC-51-link"
        row.add(link, fullWidth: true)
        return row
    }

    // MARK: - PLC-52

    /// Four engines that draw a scene with the graphics chip. Each is one view, and what moves in
    /// it is not a view. All four are still until the switch is on.
    static func gamesAnd3D(onLeave: inout [() -> Void]) -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-52",
            title: "Game and 3D views",
            note: "Engines that draw a scene with the graphics chip, many times a second. Each is one view, and what moves in it "
                + "is not a view. They are still until the switch is on."
        )
        let sprites = SKView()
        sprites.presentScene(UKPLCScenes.sprites())
        sprites.isPaused = true
        sprites.accessibilityIdentifier = "PLC-52-spritekit"

        let solid = UKPLCScenes.solid()
        solid.isPaused = true
        let scene = SCNView()
        scene.scene = solid
        scene.autoenablesDefaultLighting = true
        scene.allowsCameraControl = true
        scene.backgroundColor = UKPLCScenes.backdrop
        scene.accessibilityIdentifier = "PLC-52-scenekit"

        let augmented = ARSCNView()
        let arScene = UKPLCScenes.solid()
        arScene.isPaused = true
        augmented.scene = arScene
        augmented.pointOfView = arScene.rootNode.childNode(withName: "camera", recursively: false)
        augmented.autoenablesDefaultLighting = true
        augmented.backgroundColor = UKPLCScenes.backdrop
        augmented.accessibilityIdentifier = "PLC-52-arkit"

        let gl = UKPLCGLHost()
        let glView = gl.view
        glView?.accessibilityIdentifier = "PLC-52-glkit"

        let toggle = UKGFXToggle("Running", id: "PLC-52-running") { on in
            sprites.isPaused = !on
            solid.isPaused = !on
            scene.isPlaying = on
            arScene.isPaused = !on
            augmented.isPlaying = on
            gl.running = on
        }
        row.add(toggle, fullWidth: true)
        row.caption("SKView: a SpriteKit scene")
        row.add(UKPLCFrame(sprites, height: 160), fullWidth: true)
        row.caption("SCNView: a SceneKit scene. Drag to turn the camera")
        row.add(UKPLCFrame(scene, height: 200), fullWidth: true)
        row.caption("ARSCNView: the same scene in ARKit's view, with no session, so no camera picture behind it")
        row.add(UKPLCFrame(augmented, height: 200), fullWidth: true)
        row.caption("GLKView: OpenGL ES, deprecated since iOS 12 and still drawn. The view is cleared to a color")
        if let glView {
            row.add(UKPLCFrame(glView, height: 120), fullWidth: true)
        } else {
            let notice = UKPLCNotice(title: "No OpenGL ES", text: "This device made no OpenGL ES context.")
            notice.accessibilityIdentifier = "PLC-52-no-gl"
            row.add(notice, fullWidth: true)
        }
        onLeave.append { [weak toggle] in
            guard let toggle, toggle.toggle.isOn else { return }
            toggle.toggle.setOn(false, animated: false)
            toggle.toggle.sendActions(for: .valueChanged)
        }
        return row
    }

    // MARK: - PLC-53

    static func drawingAndDocuments() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-53",
            title: "Drawing and documents",
            note: "A canvas that keeps ink as strokes of its own, and document viewers that lay out and draw PDF pages."
        )
        row.caption("PencilKit: PKCanvasView. A finger draws too. The tool picker is the system's")
        let ink = UKPLCInk()
        row.add(UKPLCFrame(ink.canvas, height: 200), fullWidth: true)
        row.add(ink.line, fullWidth: true)
        for button in [ink.clear, ink.tools] {
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            button.setContentHuggingPriority(.required, for: .horizontal)
        }
        row.add(UIStackView([ink.clear, ink.tools], axis: .horizontal, spacing: 12))

        row.caption("PDFKit: PDFView, with a two-page receipt the app makes when the row is built")
        let receipt = UKPLCReceipt.data()
        let pdf = PDFView()
        pdf.displayMode = .singlePageContinuous
        pdf.displayDirection = .vertical
        pdf.autoScales = true
        pdf.backgroundColor = .secondarySystemBackground
        pdf.document = PDFDocument(data: receipt)
        pdf.accessibilityIdentifier = "PLC-53-pdf"
        row.add(UKPLCFrame(pdf, height: 320), fullWidth: true)

        row.caption("QLPreviewController: the system's viewer, over the app, with the same receipt")
        let preview = UKPLCQuickLook(receipt: receipt)
        let open = ukButton("Preview the receipt", id: "PLC-53-quicklook") {}
        open.addAction(UIAction { [weak open] _ in
            guard let presenter = open?.aniPresenter else { return }
            preview.present(from: presenter)
        }, for: .primaryActionTriggered)
        row.add(open)
        return row
    }

    // MARK: - PLC-U01

    static func livePhotos() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-U01",
            title: "Live Photos",
            note: "PHLivePhotoView plays a Live Photo when it is pressed. The app has no Live Photo, so the view shows nothing; "
                + "the badge is the system's picture for one."
        )
        let live = PHLivePhotoView()
        live.backgroundColor = UKTheme.surfaceContainerHigh
        live.accessibilityIdentifier = "PLC-U01-view"
        // The badge for use beside content, not over a photo, drawn in the theme's ink.
        let badge = UIImageView(image: PHLivePhotoView.livePhotoBadgeImage(options: []).withRenderingMode(.alwaysTemplate))
        badge.tintColor = UKTheme.onSurface
        badge.translatesAutoresizingMaskIntoConstraints = false
        live.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.topAnchor.constraint(equalTo: live.topAnchor, constant: 8),
            badge.leadingAnchor.constraint(equalTo: live.leadingAnchor, constant: 8),
        ])
        row.add(UKPLCFrame(live, height: 180), fullWidth: true)
        row.add(UKReadout("live photo: none"), fullWidth: true)
        return row
    }

    // MARK: - PLC-U02

    static func lookAround() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-U02",
            title: "Look Around and map details",
            note: "Two of MapKit's screens, opened from buttons: the street-level pictures of a place, and the card with a place's details. "
                + "MapKit fills them from Apple's servers."
        )
        guard let store = ShopAccount.stores.first else { return row }
        let coordinate = CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude)
        let line = UKReadout("Look Around: not asked yet")
        let look = ukButton("Look Around at \(store.name)", id: "PLC-U02-look") {}
        look.addAction(UIAction { [weak look] _ in
            line.text = "Look Around: asking"
            Task {
                guard let scene = await UKPLCMoreRows.lookAroundScene(latitude: store.latitude, longitude: store.longitude).value else {
                    line.text = "Look Around: none here"
                    return
                }
                line.text = "Look Around: shown"
                guard let presenter = look?.aniPresenter else { return }
                let screen = MKLookAroundViewController(scene: scene)
                screen.view.accessibilityIdentifier = "PLC-U02-look-screen"
                UKPLCMoreRows.cover(screen, title: "Look Around", from: presenter)
            }
        }, for: .primaryActionTriggered)
        row.add(look)
        row.add(line, fullWidth: true)

        if #available(iOS 18, *) {
            let details = ukButton("Details of \(store.name)", id: "PLC-U02-details") {}
            details.addAction(UIAction { [weak details] _ in
                guard let presenter = details?.aniPresenter else { return }
                let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
                item.name = store.name
                // The card has a close button of its own, and tells its delegate when it is pressed.
                let screen = MKMapItemDetailViewController(mapItem: item)
                screen.view.accessibilityIdentifier = "PLC-U02-details-screen"
                let closer = UKPLCDetailCloser()
                screen.delegate = closer
                objc_setAssociatedObject(screen, &UKPLCDetailCloser.key, closer, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                presenter.present(screen, animated: true)
            }, for: .primaryActionTriggered)
            row.add(details)
        } else {
            row.add(UKNeedsNewerSystem(version: "18"), fullWidth: true)
        }
        return row
    }

    /// Asks MapKit for the Look Around scene at a place. The scene is made off the main actor and
    /// handed over once, when it is ready.
    @concurrent nonisolated private static func lookAroundScene(latitude: Double, longitude: Double) async -> UKPLCHandOver<MKLookAroundScene?> {
        let request = MKLookAroundSceneRequest(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
        return UKPLCHandOver(try? await request.scene)
    }

    /// Presents a screen over the whole window, in a navigation bar with the close button.
    private static func cover(_ screen: UIViewController, title: String, from presenter: UIViewController) {
        screen.title = title
        screen.navigationItem.rightBarButtonItem = UKCloseButton.item(for: screen)
        let navigation = UINavigationController(rootViewController: screen)
        navigation.modalPresentationStyle = .fullScreen
        presenter.present(navigation, animated: true)
    }
}

/// Closes the place card of PLC-U02 when its own close button is pressed. The card keeps this
/// object, as it keeps its delegate weakly.
@available(iOS 18, *)
final class UKPLCDetailCloser: NSObject, MKMapItemDetailViewControllerDelegate {
    static var key: UInt8 = 0

    func mapItemDetailViewControllerDidFinish(_ detailViewController: MKMapItemDetailViewController) {
        detailViewController.dismiss(animated: true)
    }
}

/// A value MapKit made on another thread, handed to the main actor once and not used there again.
nonisolated struct UKPLCHandOver<Value>: @unchecked Sendable {
    let value: Value

    init(_ value: Value) {
        self.value = value
    }
}

// MARK: - PLC-51

/// The embedded photo picker and the line that counts what is picked.
final class UKPLCPhotos: NSObject, PHPickerViewControllerDelegate {
    let picker: PHPickerViewController
    let line = UKReadout("picked: 0 of 3")

    override init() {
        // No photo library is given, so the app gets no access to it: only what is picked.
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 3
        configuration.selection = .continuous
        configuration.mode = .compact
        configuration.disabledCapabilities = [.search, .collectionNavigation, .stagingArea]
        configuration.edgesWithoutContentMargins = .all
        picker = PHPickerViewController(configuration: configuration)
        super.init()
        picker.delegate = self
        // The picker keeps its delegate weakly; the picker's view keeps this object.
        objc_setAssociatedObject(picker, &UKPLCPhotos.key, self, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    private static var key: UInt8 = 0

    // With continuous selection, the picker reports every change, and it stays on the screen.
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        line.text = "picked: \(results.count) of 3"
    }
}

/// What the Paste button pastes into: a line that shows the text the system handed over.
final class UKPLCPasteReceiver: UIView {
    let line = UKReadout("pasted: nothing yet")

    init() {
        super.init(frame: .zero)
        pasteConfiguration = UIPasteConfiguration(forAccepting: NSString.self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func paste(itemProviders: [NSItemProvider]) {
        for provider in itemProviders where provider.canLoadObject(ofClass: NSString.self) {
            _ = provider.loadObject(ofClass: NSString.self) { [weak self] text, _ in
                let pasted = (text as? NSString).map { String($0) } ?? "not text"
                Task { @MainActor in self?.line.text = "pasted: \(pasted)" }
            }
        }
    }
}

/// A made-up ad, with the system's attribution view over it. The view lets the tap through.
final class UKPLCAd: UIView {
    let line = UKReadout("ad taps: 0")
    private var taps = 0

    init() {
        super.init(frame: .zero)
        let card = UKPressableControl()
        card.backgroundColor = UKTheme.accentContainer
        card.layer.cornerRadius = Radius.small
        card.layer.cornerCurve = .continuous
        let tag = UKLabel("Sponsored", style: .labelSmall, color: UKTheme.onAccentContainer)
        let title = UKLabel("Linen shirts, 20 percent off this week", style: .titleSmall, color: UKTheme.onAccentContainer)
        let column = UIStackView([tag, title], spacing: 2)
        column.isUserInteractionEnabled = false
        card.addSubview(column)
        column.pin(to: card, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        card.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.taps += 1
            self.line.text = "ad taps: \(self.taps)"
        }, for: .primaryActionTriggered)
        addSubview(card)
        card.pin(to: self)
        let attribution = UIEventAttributionView()
        addSubview(attribution)
        attribution.pin(to: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - PLC-52

/// The scenes of PLC-52, the same as the SwiftUI row's.
enum UKPLCScenes {
    static let backdrop = UIColor(red: 0.07, green: 0.08, blue: 0.13, alpha: 1)

    /// A ball that goes from side to side, and a square that turns.
    static func sprites() -> SKScene {
        let scene = SKScene(size: CGSize(width: 320, height: 160))
        scene.scaleMode = .aspectFill
        scene.backgroundColor = backdrop
        let ball = SKShapeNode(circleOfRadius: 18)
        ball.fillColor = .systemOrange
        ball.strokeColor = .clear
        ball.position = CGPoint(x: 50, y: 100)
        let across = SKAction.moveBy(x: 220, y: 0, duration: 1.6)
        across.timingMode = .easeInEaseOut
        ball.run(.repeatForever(.sequence([across, across.reversed()])))
        scene.addChild(ball)
        let square = SKShapeNode(rectOf: CGSize(width: 36, height: 36), cornerRadius: 6)
        square.fillColor = .systemTeal
        square.strokeColor = .clear
        square.position = CGPoint(x: 160, y: 48)
        square.run(.repeatForever(.rotate(byAngle: .pi, duration: 2)))
        scene.addChild(square)
        return scene
    }

    /// A box that turns, seen by a camera a little above it.
    static func solid() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = backdrop
        let shape = SCNBox(width: 1.2, height: 1.2, length: 1.2, chamferRadius: 0.12)
        shape.firstMaterial?.diffuse.contents = UIColor.systemOrange
        let box = SCNNode(geometry: shape)
        box.eulerAngles.y = .pi / 6
        box.runAction(.repeatForever(.rotateBy(x: 0, y: 2 * .pi, z: 0, duration: 6)))
        scene.rootNode.addChildNode(box)
        let camera = SCNNode()
        camera.name = "camera"
        camera.camera = SCNCamera()
        camera.position = SCNVector3(0, 1.4, 3.4)
        camera.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(camera)
        return scene
    }
}

/// Makes and drives the OpenGL ES view of PLC-52. GLKit and OpenGL ES are deprecated; the code
/// that uses them is marked deprecated too, and is reached through a protocol, so the build shows
/// no warning for a view the row shows on purpose.
final class UKPLCGLHost {
    private(set) var view: UIView?
    private var link: CADisplayLink?
    private var hue: CGFloat = 0.6
    private var target: UKPLCFrameTarget?

    var running = false {
        didSet {
            guard running != oldValue else { return }
            if running {
                let target = UKPLCFrameTarget { [weak self] in self?.step() }
                let link = CADisplayLink(target: target, selector: #selector(UKPLCFrameTarget.step(_:)))
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
                link.add(to: .main, forMode: .common)
                self.target = target
                self.link = link
            } else {
                link?.invalidate()
                link = nil
                target = nil
            }
        }
    }

    init() {
        view = (self as UKPLCGLMaking).makeGLView(hue: hue)
    }

    private func step() {
        hue = (hue + 0.004).truncatingRemainder(dividingBy: 1)
        guard let view else { return }
        (self as UKPLCGLMaking).show(hue: hue, in: view)
    }
}

/// The target of a display link: a closure. The link keeps its target, not the host.
private final class UKPLCFrameTarget: NSObject {
    private let step: () -> Void

    init(_ step: @escaping () -> Void) {
        self.step = step
    }

    @objc func step(_ link: CADisplayLink) {
        step()
    }
}

@MainActor private protocol UKPLCGLMaking {
    func makeGLView(hue: CGFloat) -> UIView?
    func show(hue: CGFloat, in view: UIView)
}

extension UKPLCGLHost: UKPLCGLMaking {}

@available(iOS, deprecated: 12.0, message: "OpenGL ES is shown on purpose")
extension UKPLCGLHost {
    fileprivate func makeGLView(hue: CGFloat) -> UIView? {
        guard let context = EAGLContext(api: .openGLES2) else { return nil }
        let view = UKPLCGLView(frame: .zero, context: context)
        view.hue = hue
        return view
    }

    fileprivate func show(hue: CGFloat, in view: UIView) {
        (view as? UKPLCGLView)?.hue = hue
        view.setNeedsDisplay()
    }
}

/// A GLKView that clears itself to a color of the given hue.
@available(iOS, deprecated: 12.0, message: "OpenGL ES is shown on purpose")
final class UKPLCGLView: GLKView {
    var hue: CGFloat = 0.6

    override func draw(_ rect: CGRect) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        UIColor(hue: hue, saturation: 0.6, brightness: 0.85, alpha: 1).getRed(&red, green: &green, blue: &blue, alpha: nil)
        glClearColor(GLfloat(red), GLfloat(green), GLfloat(blue), 1)
        glClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    }
}

// MARK: - PLC-53

/// The PencilKit canvas, its line, its Clear button and the button that shows the tool picker.
final class UKPLCInk: NSObject, PKCanvasViewDelegate {
    let canvas = PKCanvasView()
    let line = UKReadout("strokes: 0")
    let clear: UIButton
    let tools: UIButton
    private let picker = PKToolPicker()

    override init() {
        clear = ukButton("Clear", id: "PLC-53-clear") {}
        tools = ukButton("Show the tool picker", id: "PLC-53-tools") {}
        super.init()
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: .label, width: 5)
        canvas.isOpaque = false
        canvas.backgroundColor = UKTheme.surfaceContainerHigh
        // The canvas is a scroll view. Its paper is as large as the view, so it does not scroll.
        canvas.isScrollEnabled = false
        canvas.delegate = self
        canvas.accessibilityIdentifier = "PLC-53-canvas"
        picker.addObserver(canvas)
        clear.isEnabled = false
        clear.addAction(UIAction { [weak self] _ in
            self?.canvas.drawing = PKDrawing()
        }, for: .primaryActionTriggered)
        tools.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let shown = !self.picker.isVisible
            self.picker.setVisible(shown, forFirstResponder: self.canvas)
            if shown {
                self.canvas.becomeFirstResponder()
            } else {
                self.canvas.resignFirstResponder()
            }
            self.tools.configuration?.title = shown ? "Hide the tool picker" : "Show the tool picker"
        }, for: .primaryActionTriggered)
        // The canvas keeps its delegate weakly; the canvas keeps this object.
        objc_setAssociatedObject(canvas, &UKPLCInk.key, self, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    private static var key: UInt8 = 0

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        let count = canvasView.drawing.strokes.count
        line.text = "strokes: \(count)"
        clear.isEnabled = count > 0
    }
}

/// The made-up receipt of PLC-53: two small pages drawn with UIKit into PDF data.
enum UKPLCReceipt {
    static func data() -> Data {
        let page = CGRect(x: 0, y: 0, width: 360, height: 420)
        let title: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: UIColor.black]
        let body: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 14), .foregroundColor: UIColor.darkGray]
        // Each line is a text and, for the lines with money, an amount set against the right edge.
        let pages: [(String, [(String, String?)])] = [
            ("Receipt, order 1042", [
                ("Linen shirt, blue, size M", "$49.00"),
                ("Canvas tote bag", "$24.50"),
                ("Delivery", "$4.00"),
                ("", nil),
                ("Total", "$77.50"),
            ]),
            ("Returns", [
                ("Send anything back within 30 days.", nil),
                ("The label is in the parcel.", nil),
                ("", nil),
                ("Page 2 of 2", nil),
            ]),
        ]
        return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            for (heading, lines) in pages {
                context.beginPage()
                UIColor.white.setFill()
                context.fill(page)
                heading.draw(at: CGPoint(x: 28, y: 32), withAttributes: title)
                for (index, line) in lines.enumerated() {
                    let y = 84 + CGFloat(index) * 26
                    line.0.draw(at: CGPoint(x: 28, y: y), withAttributes: body)
                    if let amount = line.1 {
                        let width = amount.size(withAttributes: body).width
                        amount.draw(at: CGPoint(x: page.width - 28 - width, y: y), withAttributes: body)
                    }
                }
            }
        }
    }
}

/// Shows the receipt in the system's Quick Look viewer. Quick Look reads a file, so the receipt
/// is written to the app's temporary folder first.
final class UKPLCQuickLook: NSObject, QLPreviewControllerDataSource {
    private let file: URL

    init(receipt: Data) {
        file = FileManager.default.temporaryDirectory.appendingPathComponent("receipt-1042.pdf")
        super.init()
        try? receipt.write(to: file, options: .atomic)
    }

    func present(from presenter: UIViewController) {
        let viewer = QLPreviewController()
        viewer.dataSource = self
        viewer.view.accessibilityIdentifier = "PLC-53-quicklook-screen"
        presenter.present(viewer, animated: true)
    }

    func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem {
        file as NSURL
    }
}
