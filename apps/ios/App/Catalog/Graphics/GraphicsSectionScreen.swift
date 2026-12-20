import CoreImage.CIFilterBuiltins
import Kingfisher
import SwiftUI

/// Catalog section GFX: pictures, drawing and everything that changes how a view is drawn.
/// Rows GFX-01 to GFX-13 are shared with Android; GFX-51 to GFX-53 exist in SwiftUI only.
struct GraphicsSectionScreen: View {
    var body: some View {
        SectionPage(title: "Images and graphics", code: "GFX") {
            AssetImages()
            ClippedImages()
            NetworkImages()
            SensitiveImage()
            RuntimeImages()
            SymbolEffects()
            Canvases()
            DrawModifiers()
            TransformsAndLayers()
            Backgrounds()
            Borders()
            Shapes()
            MetalRow()
            Timelines()
            ShaderEffects()
            Colors()
        }
    }
}

/// One small sample with its name under it, for the rows that show many variants side by side.
struct Tile<Content: View>: View {
    let label: String
    var width: CGFloat = 84
    @ViewBuilder var content: Content

    init(_ label: String, width: CGFloat = 84, @ViewBuilder content: () -> Content) {
        self.label = label
        self.width = width
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 6) {
            content
                .frame(width: width, height: 64)
            Text(label)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .frame(width: width)
        }
        .padding(.vertical, 4)
    }
}

/// The picture most samples of this section change: a gradient square with a white symbol.
struct Swatch: View {
    var side: CGFloat = 56

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
            .fill(LinearGradient(colors: [Theme.accent, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: side, height: side)
            .overlay {
                Image(systemName: "tshirt.fill")
                    .font(.system(size: side * 0.45))
                    .foregroundStyle(.white)
            }
    }
}

// MARK: - GFX-01

private struct AssetImages: View {
    private let alignments: [(String, Alignment)] = [
        ("topLeading", .topLeading), ("center", .center), ("bottomTrailing", .bottomTrailing),
    ]

    var body: some View {
        Element(id: "GFX-01", title: "Asset Image") {
            Caption("A PNG of 16 by 16 pixels: at its own size, then enlarged with interpolation none and high")
            HStack(alignment: .bottom, spacing: 16) {
                Image("CatalogPixel")
                Image("CatalogPixel")
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 72, height: 72)
                Image("CatalogPixel")
                    .interpolation(.high)
                    .resizable()
                    .frame(width: 72, height: 72)
            }
            .accessibilityIdentifier("GFX-01-png")
            Caption("A vector (SVG) at 24, 48 and 96 points")
            HStack(alignment: .bottom, spacing: 16) {
                ForEach([24.0, 48.0, 96.0], id: \.self) { side in
                    Image("CatalogBadge")
                        .resizable()
                        .frame(width: side, height: side)
                }
            }
            .accessibilityIdentifier("GFX-01-vector")
            Caption("In a frame of 110 by 56: resizable only, scaledToFit, scaledToFill and clipped, aspectRatio 2")
            FlowLayout(spacing: 8) {
                Image("CatalogBadge").resizable()
                    .frame(width: 110, height: 56).outlined()
                Image("CatalogBadge").resizable().scaledToFit()
                    .frame(width: 110, height: 56).outlined()
                Image("CatalogBadge").resizable().scaledToFill()
                    .frame(width: 110, height: 56).clipped().outlined()
                Image("CatalogBadge").resizable().aspectRatio(2, contentMode: .fit)
                    .frame(width: 110, height: 56).outlined()
            }
            Caption("Alignment inside a larger frame")
            HStack(spacing: 8) {
                ForEach(alignments, id: \.0) { alignment in
                    Image("CatalogBadge")
                        .resizable()
                        .frame(width: 28, height: 28)
                        .frame(width: 84, height: 56, alignment: alignment.1)
                        .outlined()
                }
            }
            Caption("Opacity 1, 0.6 and 0.3")
            HStack(spacing: 16) {
                ForEach([1.0, 0.6, 0.3], id: \.self) { opacity in
                    Image("CatalogBadge").opacity(opacity)
                }
            }
            Caption("Template rendering: only the shape is kept, and the foreground style fills it")
            HStack(spacing: 16) {
                Image("CatalogBadge").renderingMode(.template).foregroundStyle(Theme.onSurface)
                Image("CatalogBadge").renderingMode(.template).foregroundStyle(Theme.accent)
                Image("CatalogBadge").renderingMode(.template)
                    .foregroundStyle(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom))
            }
            .accessibilityIdentifier("GFX-01-template")
        }
    }
}

// MARK: - GFX-02

private struct ClippedImages: View {
    private let photo = DemoImages.product(9)

    var body: some View {
        Element(id: "GFX-02", title: "Clipped image") {
            HStack(spacing: 16) {
                picture
                    .clipShape(Circle())
                picture
                    .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                picture
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(Theme.accent, lineWidth: 3)
                    }
                picture
                    .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                            .strokeBorder(Theme.outline, lineWidth: 1)
                    }
            }
            Caption("A circle, a rounded rectangle, and both again with a border drawn over the edge")
        }
    }

    private var picture: some View {
        KFImage(photo)
            .resizable()
            .scaledToFill()
            .frame(width: 68, height: 68)
            .recordingImageURL(photo)
            .background(Theme.surfaceContainerHigh)
    }
}

// MARK: - GFX-03

private struct NetworkImages: View {
    @State private var round = 0

    private var sources: [(String, String, URL)] {
        [
            ("a photo that loads", "ok", DemoImages.url("catalog-photo-01")),
            // The round is added to the address, so "Load again" is never answered from a cache.
            ("held back 3 seconds", "slow", slowURL),
            ("a missing file", "missing", DemoImages.url("catalog-missing-01")),
            ("an answer that is not a picture", "notimage", DemoImages.url("catalog-notimage-01")),
        ]
    }

    private var slowURL: URL {
        URL(string: DemoImages.url("catalog-slow-01").absoluteString + "&round=\(round)") ?? DemoImages.url("catalog-slow-01")
    }

    var body: some View {
        Element(
            id: "GFX-03",
            title: "Network image",
            note: "Each image has three states: loading, loaded and failed. The placeholder and the error view are the app's own."
        ) {
            Caption("AsyncImage. It does not read the status code: the server answers the missing file with 404 and a picture of its own, and AsyncImage draws that picture")
            FlowLayout(spacing: 12) {
                ForEach(sources, id: \.1) { source in
                    Tile(source.0, width: 100) {
                        AsyncImage(url: source.2) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                            case .success(let image):
                                image.resizable().scaledToFit()
                            case .failure:
                                failed
                            @unknown default:
                                failed
                            }
                        }
                        .frame(width: 100, height: 64)
                        .recordingImageURL(source.2)
                        .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                        .accessibilityIdentifier("GFX-03-async-\(source.1)")
                    }
                }
            }
            .id(round)
            Caption("Kingfisher KFImage. It reads the status code, so the missing file fails")
            FlowLayout(spacing: 12) {
                ForEach(sources, id: \.1) { source in
                    Tile(source.0, width: 100) {
                        KFImage(source.2)
                            .placeholder {
                                ProgressView()
                            }
                            .onFailureView {
                                failed
                            }
                            .fade(duration: 0.2)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 64)
                            .recordingImageURL(source.2)
                            .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                            .accessibilityIdentifier("GFX-03-kf-\(source.1)")
                    }
                }
            }
            .id(round)
            Button("Load again") {
                round += 1
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("GFX-03-reload")
        }
    }

    private var failed: some View {
        VStack(spacing: 2) {
            Image(systemName: "photo.badge.exclamationmark")
            Text("Failed")
                .appFont(.labelSmall)
        }
        .foregroundStyle(Theme.error)
    }
}

// MARK: - GFX-04

private struct SensitiveImage: View {
    private let url = DemoImages.url("catalog-token-01")

    var body: some View {
        Element(
            id: "GFX-04",
            title: "Network image with a sensitive URL",
            note: "The address ends in a token, as signed image addresses do. The token and the user here are made up."
        ) {
            ShopImage(url: url)
                .frame(width: 120, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                .accessibilityIdentifier("GFX-04-image")
            Readout(url.absoluteString)
                .accessibilityIdentifier("GFX-04-url")
        }
    }
}

// MARK: - GFX-05

private struct RuntimeImages: View {
    @State private var order = 1042
    @State private var rendered: UIImage?

    var body: some View {
        Element(
            id: "GFX-05",
            title: "Runtime image",
            note: "Neither picture comes from a file or from the network: the app makes the pixels while it runs."
        ) {
            Caption("A QR code made with Core Image")
            if let code = QRCode.image(for: "https://example.com/orders/\(order)") {
                Image(decorative: code, scale: 1)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 132, height: 132)
                    .padding(8)
                    .background(.white)
                    .accessibilityIdentifier("GFX-05-qr")
            }
            Caption("A SwiftUI view turned into a UIImage by ImageRenderer, then shown in an Image")
            if let rendered {
                Image(uiImage: rendered)
                    .accessibilityIdentifier("GFX-05-rendered")
                Readout("image: \(Int(rendered.size.width)) x \(Int(rendered.size.height)) pt at \(Int(rendered.scale))x")
            }
            Button("Next order") {
                order += 1
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("GFX-05-next")
            Readout("order: \(String(order))")
        }
        .task(id: order) {
            let renderer = ImageRenderer(content: OrderTag(order: order))
            renderer.scale = 3
            rendered = renderer.uiImage
        }
    }
}

/// The view that ImageRenderer draws. It is never in the view tree.
private struct OrderTag: View {
    let order: Int

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "shippingbox.fill")
            Text("Order \(String(order))")
                .font(.system(size: 15, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(hex: 0x1F6B8A), in: Capsule())
    }
}

private nonisolated enum QRCode {
    static func image(for text: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}
