import CoreImage.CIFilterBuiltins
import Kingfisher
import UIKit

/// The UIKit catalog's section "Images and graphics" (GFX): pictures, drawing, layers and
/// everything that changes how a view is drawn. Rows GFX-01 to GFX-13, GFX-51 and GFX-53 mirror
/// the SwiftUI rows; GFX-U01 to GFX-U05 show layers and pictures only UIKit has.
///
/// GFX-52 is left out: UIKit has no shader effects on views, and GFX-13 shows Metal.
final class UKGraphicsSectionController: UKSectionController, UKCatalogSection {
    static let code = "GFX"
    static let title = "Images and graphics"
    static let elementCount = 20
    static let built = true

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(assetImages())
        add(clippedImages())
        add(networkImages())
        add(sensitiveImage())
        add(runtimeImages())
        add(UKGFXRows.symbolEffects())
        add(UKGFXRows.canvases())
        add(UKGFXRows.drawModifiers())
        add(UKGFXRows.transformsAndLayers())
        add(UKGFXRows.backgrounds())
        add(UKGFXRows.borders())
        add(UKGFXLayerRows.shapes())
        add(UKGFXLayerRows.metal())
        add(UKGFXLayerRows.displayLink())
        add(UKGFXLayerRows.colors())
        add(UKGFXLayerRows.gradientLayers())
        add(UKGFXLayerRows.replicatorAndEmitter())
        add(UKGFXLayerRows.layerContents())
        add(UKGFXLayerRows.stretchableImages())
        add(UKGFXLayerRows.animatedImages())
    }

    // MARK: - GFX-01

    /// Pictures from the asset catalog in `UIImageView`s: a bitmap, a vector, every content mode,
    /// and template rendering, where only the shape of the picture is kept and the tint fills it.
    private func assetImages() -> UKElementRow {
        let row = UKElementRow(id: "GFX-01", title: "Asset Image")
        let pixel = UIImage(named: "CatalogPixel")
        let badge = UIImage(named: "CatalogBadge")

        row.caption("A PNG of 16 by 16 pixels: at its own size, then enlarged with the layer's magnification filter nearest and trilinear")
        let small = UIImageView(image: pixel)
        let nearest = UIImageView(image: pixel).gfxSized(72, 72)
        nearest.layer.magnificationFilter = .nearest
        let trilinear = UIImageView(image: pixel).gfxSized(72, 72)
        trilinear.layer.magnificationFilter = .trilinear
        let png = UIStackView([small, nearest, trilinear], axis: .horizontal, spacing: 16, alignment: .bottom)
        png.accessibilityIdentifier = "GFX-01-png"
        row.add(png)

        row.caption("A vector (SVG) at 24, 48 and 96 points")
        let vector = UIStackView([24.0, 48, 96].map { side in
            UIImageView(image: badge).gfxSized(side, side)
        }, axis: .horizontal, spacing: 16, alignment: .bottom)
        vector.accessibilityIdentifier = "GFX-01-vector"
        row.add(vector)

        row.caption("contentMode, in a frame of 110 by 56. The dashed line is the frame")
        let modes: [(String, UIView.ContentMode)] = [
            ("scaleToFill", .scaleToFill), ("scaleAspectFit", .scaleAspectFit), ("scaleAspectFill, clipped", .scaleAspectFill),
            ("center", .center), ("top", .top), ("bottom", .bottom), ("left", .left), ("right", .right),
            ("topLeft", .topLeft), ("topRight", .topRight), ("bottomLeft", .bottomLeft), ("bottomRight", .bottomRight),
        ]
        let modeTiles = modes.map { name, mode -> UIView in
            let image = UIImageView(image: badge)
            image.contentMode = mode
            image.clipsToBounds = mode == .scaleAspectFill
            UKGFXDashedOutline.over(image)
            return UKGFXTile(name, width: 110, height: 56, fills: true, content: image)
        }
        let modeFlow = UKGFXFlow(modeTiles, spacing: 8)
        modeFlow.accessibilityIdentifier = "GFX-01-modes"
        row.add(modeFlow, fullWidth: true)

        row.caption("alpha 1, 0.6 and 0.3")
        row.add(UIStackView([1.0, 0.6, 0.3].map { alpha in
            let image = UIImageView(image: badge)
            image.alpha = alpha
            return image
        }, axis: .horizontal, spacing: 16))

        row.caption("Template rendering: only the shape is kept, and the tint color fills it. The last is a gradient layer masked by the picture")
        let template = badge?.withRenderingMode(.alwaysTemplate)
        let inInk = UIImageView(image: template)
        inInk.tintColor = UKTheme.onSurface
        let inAccent = UIImageView(image: template)
        inAccent.tintColor = UKTheme.accent
        let gradient = UKGFXLayerView(width: 48, height: 48) { view in
            guard let layer = view.layer.sublayers?.first as? CAGradientLayer else { return }
            layer.frame = view.bounds
            layer.colors = [view.cg(.systemBlue), view.cg(.systemPurple)]
        }
        gradient.layer.addSublayer(CAGradientLayer())
        let shape = UIImageView(image: template)
        shape.frame = CGRect(x: 0, y: 0, width: 48, height: 48)
        gradient.mask = shape
        let templates = UIStackView([inInk, inAccent, gradient], axis: .horizontal, spacing: 16)
        templates.accessibilityIdentifier = "GFX-01-template"
        row.add(templates)

        row.caption("Small one-color icons: SF Symbols in the tint at 16, 24 and 32 points, and the badge as a template at 24")
        var icons: [UIView] = [16.0, 24, 32].map { size in
            let symbol = UIImageView(image: UIImage(systemName: "bag.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: size)))
            symbol.tintColor = UKTheme.onSurface
            return symbol
        }
        let smallBadge = UIImageView(image: template).gfxSized(24, 24)
        smallBadge.tintColor = UKTheme.accent
        icons.append(smallBadge)
        let iconRow = UIStackView(icons, axis: .horizontal, spacing: 16, alignment: .center)
        iconRow.accessibilityIdentifier = "GFX-01-icon"
        row.add(iconRow)
        return row
    }

    // MARK: - GFX-02

    /// One photo cut to a shape in three ways: rounded corners with `clipsToBounds`, a shape
    /// layer as the layer's mask, and a view as the view's mask.
    private func clippedImages() -> UKElementRow {
        let row = UKElementRow(id: "GFX-02", title: "Clipped image")
        let photo = DemoImages.product(9)
        func picture() -> UKGFXNetworkImage {
            let view = UKGFXNetworkImage(url: photo, padding: 0, mode: .scaleAspectFill)
            view.gfxSized(68, 68)
            return view
        }

        let circle = picture()
        circle.layer.cornerRadius = 34
        let rounded = picture()
        rounded.layer.cornerRadius = Radius.medium
        rounded.layer.cornerCurve = .continuous
        let circleWithBorder = picture()
        circleWithBorder.layer.cornerRadius = 34
        circleWithBorder.gfxBorder(UKTheme.accent, width: 3)
        let roundedWithBorder = picture()
        roundedWithBorder.layer.cornerRadius = Radius.medium
        roundedWithBorder.layer.cornerCurve = .continuous
        roundedWithBorder.gfxBorder(UKTheme.outline, width: 1)
        let corners = UIStackView([circle, rounded, circleWithBorder, roundedWithBorder], axis: .horizontal, spacing: 16)
        corners.accessibilityIdentifier = "GFX-02-corners"
        row.add(corners)
        row.caption("cornerRadius and clipsToBounds: a circle, a rounded rectangle, and both again with the layer's border, drawn inside the edge")

        let layerMasked = picture()
        let oval = CAShapeLayer()
        oval.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 68, height: 68)).cgPath
        layerMasked.layer.mask = oval
        layerMasked.accessibilityIdentifier = "GFX-02-layer-mask"
        let viewMasked = picture()
        let heart = UIImageView(image: UIImage(systemName: "heart.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 60)))
        heart.contentMode = .scaleAspectFit
        heart.frame = CGRect(x: 0, y: 0, width: 68, height: 68)
        viewMasked.mask = heart
        viewMasked.accessibilityIdentifier = "GFX-02-mask-view"
        row.add(UIStackView([layerMasked, viewMasked], axis: .horizontal, spacing: 16))
        row.caption("layer.mask: a circle by a CAShapeLayer. mask: a UIImageView of a symbol, whose opaque pixels keep the photo")
        return row
    }

    // MARK: - GFX-03

    /// Four addresses, each loaded twice: by URLSession, as SwiftUI's AsyncImage loads, and by
    /// Kingfisher. Each picture has three states: loading, loaded and failed.
    private func networkImages() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-03",
            title: "Network image",
            note: "Each image has three states: loading, loaded and failed. The spinner and the error view are the app's own."
        )
        let sources: [(String, String)] = [
            ("a photo that loads", "ok"),
            ("held back 3 seconds", "slow"),
            ("a missing file", "missing"),
            ("an answer that is not a picture", "notimage"),
        ]
        var round = 0
        func url(_ part: String) -> URL {
            switch part {
            case "ok": return DemoImages.url("catalog-photo-01")
            // The round is added to the address, so "Load again" is never answered from a cache.
            case "slow":
                let slow = DemoImages.url("catalog-slow-01")
                return URL(string: slow.absoluteString + "&round=\(round)") ?? slow
            case "missing": return DemoImages.url("catalog-missing-01")
            default: return DemoImages.url("catalog-notimage-01")
            }
        }
        let sessionTiles = sources.map { UKGFXLoaderTile(loader: .session, id: "GFX-03-async-\($0.1)") }
        let kingfisherTiles = sources.map { UKGFXLoaderTile(loader: .kingfisher, id: "GFX-03-kf-\($0.1)") }
        func load() {
            for (index, source) in sources.enumerated() {
                sessionTiles[index].load(url(source.1))
                kingfisherTiles[index].load(url(source.1))
            }
        }

        row.caption("URLSession and UIImage(data:), as AsyncImage loads. It does not read the status code: the server answers the missing file with 404 and a picture of its own, and that picture is drawn")
        row.add(UKGFXFlow(zip(sources, sessionTiles).map { UKGFXTile($0.0, width: 100, fills: true, content: $1) }, spacing: 12), fullWidth: true)
        row.caption("Kingfisher, kf.setImage(with:) into a UIImageView. It reads the status code, so the missing file fails")
        row.add(UKGFXFlow(zip(sources, kingfisherTiles).map { UKGFXTile($0.0, width: 100, fills: true, content: $1) }, spacing: 12), fullWidth: true)
        row.add(ukButton("Load again", id: "GFX-03-reload") {
            round += 1
            load()
        })
        load()
        return row
    }

    // MARK: - GFX-04

    /// A picture whose address carries a token. The recorder is given the address, and the app's
    /// `transformImageUrlFn` cuts the query off before it is recorded.
    private func sensitiveImage() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-04",
            title: "Network image with a sensitive URL",
            note: "The address ends in a token, as signed image addresses do. The token and the user here are made up."
        )
        let url = DemoImages.url("catalog-token-01")
        let image = UKGFXNetworkImage(url: url)
        image.gfxSized(120, 120)
        image.layer.cornerRadius = Radius.medium
        image.layer.cornerCurve = .continuous
        image.accessibilityIdentifier = "GFX-04-image"
        row.add(image)
        let readout = UKReadout(url.absoluteString)
        readout.accessibilityIdentifier = "GFX-04-url"
        row.add(readout, fullWidth: true)
        return row
    }

    // MARK: - GFX-05

    /// Pictures that come from no file and no address: the app makes their pixels while it runs.
    private func runtimeImages() -> UKElementRow {
        let row = UKElementRow(
            id: "GFX-05",
            title: "Runtime image",
            note: "None of these pictures comes from a file or from the network: the app makes the pixels while it runs."
        )
        var order = 1042

        row.caption("A QR code made with Core Image")
        let code = UIImageView()
        code.layer.magnificationFilter = .nearest
        code.gfxSized(132, 132)
        let codeBox = UIView()
        codeBox.backgroundColor = .white
        codeBox.addSubview(code)
        code.pin(to: codeBox, insets: NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
        codeBox.accessibilityIdentifier = "GFX-05-qr"
        row.add(codeBox)

        row.caption("A tag drawn by UIGraphicsImageRenderer into a UIImage, then shown in a UIImageView")
        let rendered = UIImageView()
        rendered.accessibilityIdentifier = "GFX-05-rendered"
        row.add(rendered)
        let size = UKReadout()
        row.add(size, fullWidth: true)

        row.caption("The same tag through a Core Image filter, CIPhotoEffectMono")
        let filtered = UIImageView()
        filtered.accessibilityIdentifier = "GFX-05-filtered"
        row.add(filtered)

        let orderLine = UKReadout()
        func show() {
            if let qr = UKGFXRuntimePictures.qrCode(for: "https://example.com/orders/\(order)") {
                code.image = UIImage(cgImage: qr)
            }
            let tag = UKGFXRuntimePictures.orderTag(order)
            rendered.image = tag
            filtered.image = UKGFXRuntimePictures.mono(tag)
            size.text = "image: \(Int(tag.size.width)) x \(Int(tag.size.height)) pt at \(Int(tag.scale))x"
            orderLine.text = "order: \(order)"
        }
        row.add(ukButton("Next order", id: "GFX-05-next") {
            order += 1
            show()
        })
        row.add(orderLine, fullWidth: true)
        show()
        return row
    }
}

/// A network picture with its three states, loading, loaded and failed, loaded by URLSession or
/// by Kingfisher (GFX-03).
final class UKGFXLoaderTile: UIView {
    enum Loader {
        case session, kingfisher
    }

    private let loader: Loader
    private let imageView = UIImageView()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let failed: UIStackView
    private var task: Task<Void, Never>?

    init(loader: Loader, id: String) {
        self.loader = loader
        let symbol = UIImageView(image: UIImage(systemName: "photo.badge.exclamationmark"))
        symbol.tintColor = UKTheme.error
        failed = UIStackView([symbol, UKLabel("Failed", style: .labelSmall, color: UKTheme.error)], spacing: 2, alignment: .center)
        super.init(frame: .zero)
        accessibilityIdentifier = id
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
        imageView.pin(to: self)
        spinner.hidesWhenStopped = true
        for view in [spinner, failed] as [UIView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.centerXAnchor.constraint(equalTo: centerXAnchor),
                view.centerYAnchor.constraint(equalTo: centerYAnchor),
            ])
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func load(_ url: URL) {
        imageView.image = nil
        failed.isHidden = true
        spinner.startAnimating()
        imageView.recordingImageURL(url)
        switch loader {
        case .session:
            task?.cancel()
            task = Task { [weak self] in
                let data = try? await URLSession.shared.data(from: url).0
                guard !Task.isCancelled else { return }
                self?.show(data.flatMap { UIImage(data: $0) })
            }
        case .kingfisher:
            imageView.kf.setImage(with: url, options: [.transition(.fade(0.2))]) { [weak self] result in
                switch result {
                case .success:
                    self?.show(nil, loaded: true)
                case .failure(let error):
                    // A load that "Load again" replaced reports itself as cancelled.
                    guard !error.isTaskCancelled, !error.isNotCurrentTask else { return }
                    self?.show(nil)
                }
            }
        }
    }

    private func show(_ image: UIImage?, loaded: Bool = false) {
        spinner.stopAnimating()
        if let image { imageView.image = image }
        failed.isHidden = image != nil || loaded
    }
}

/// The pictures GFX-05 makes.
enum UKGFXRuntimePictures {
    static func qrCode(for text: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }

    /// A capsule with a symbol and the order number, drawn at three pixels per point.
    static func orderTag(_ order: Int) -> UIImage {
        let font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        let text = "Order \(order)" as NSString
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
        let textSize = text.size(withAttributes: attributes)
        let symbol = UIImage(systemName: "shippingbox.fill", withConfiguration: UIImage.SymbolConfiguration(font: font))?
            .withTintColor(.white, renderingMode: .alwaysOriginal)
        let symbolSize = symbol?.size ?? .zero
        let height = max(textSize.height, symbolSize.height) + 20
        let width = 14 + symbolSize.width + 8 + textSize.width + 14
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: ceil(width), height: ceil(height)), format: format)
        return renderer.image { _ in
            let bounds = CGRect(x: 0, y: 0, width: ceil(width), height: ceil(height))
            UIColor(hex: 0x1F6B8A).setFill()
            UIBezierPath(roundedRect: bounds, cornerRadius: bounds.height / 2).fill()
            symbol?.draw(at: CGPoint(x: 14, y: (bounds.height - symbolSize.height) / 2))
            text.draw(at: CGPoint(x: 14 + symbolSize.width + 8, y: (bounds.height - textSize.height) / 2), withAttributes: attributes)
        }
    }

    /// The picture without its colors.
    static func mono(_ image: UIImage) -> UIImage? {
        guard let input = CIImage(image: image) else { return nil }
        let filter = CIFilter.photoEffectMono()
        filter.inputImage = input
        guard let output = filter.outputImage,
              let cgImage = CIContext().createCGImage(output, from: output.extent)
        else { return nil }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: .up)
    }
}
