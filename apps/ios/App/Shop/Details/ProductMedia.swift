import AVKit
import Kingfisher
import SwiftUI
import WebKit

/// The photos of a product, one page each, with dots below. Each photo can be pinched,
/// turned and dragged; a double tap puts it back (catalog rows SCR-09 and GES-06).
struct ProductPhotoPager: View {
    let product: Product

    @State private var page: Int? = 0

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(product.photos.enumerated()), id: \.offset) { index, url in
                        ZoomablePhoto(url: url)
                            .containerRelativeFrame(.horizontal)
                            .accessibilityLabel("\(product.name), photo \(index + 1) of \(product.photos.count)")
                            .accessibilityIdentifier("SHP-07-photo-\(index)")
                            .id(index)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .containerRelativeFrame(.vertical) { height, _ in height * 0.55 }
            .accessibilityIdentifier("SHP-07-photos")

            HStack(spacing: 6) {
                ForEach(product.photos.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? Theme.primary : Theme.outlineVariant)
                        .frame(width: index == page ? 22 : 8, height: 8)
                }
            }
            .animation(.easeOut(duration: 0.2), value: page)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Photo \((page ?? 0) + 1) of \(product.photos.count)")
            .accessibilityIdentifier("SHP-07-photo-dots")
        }
    }
}

/// One photo that can be zoomed from 1 to 4 times, turned with two fingers, and dragged while
/// it is zoomed. While it is not zoomed a drag goes to the pager.
private struct ZoomablePhoto: View {
    let url: URL

    @State private var scale: CGFloat = 1
    @State private var angle = Angle.zero
    @State private var offset = CGSize.zero
    /// The values when the gesture now running began.
    @State private var startScale: CGFloat = 1
    @State private var startAngle = Angle.zero
    @State private var startOffset = CGSize.zero

    var body: some View {
        Theme.surfaceContainerHigh
            .overlay {
                KFImage(url)
                    .fade(duration: 0.2)
                    .resizable()
                    .scaledToFit()
                    .recordingImageURL(url)
                    .padding(24)
                    .scaleEffect(scale)
                    .rotationEffect(angle)
                    .offset(offset)
            }
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                MagnifyGesture()
                    .simultaneously(with: RotateGesture())
                    .onChanged { value in
                        if let magnify = value.first {
                            scale = min(max(startScale * magnify.magnification, 1), 4)
                        }
                        if let rotate = value.second {
                            angle = startAngle + rotate.rotation
                        }
                    }
                    .onEnded { _ in
                        startScale = scale
                        startAngle = angle
                        if scale == 1 {
                            withAnimation(.spring(duration: 0.3)) { offset = .zero }
                            startOffset = .zero
                        }
                    }
            )
            .highPriorityGesture(
                scale > 1
                    ? DragGesture()
                        .onChanged { value in
                            offset = CGSize(
                                width: startOffset.width + value.translation.width,
                                height: startOffset.height + value.translation.height
                            )
                        }
                        .onEnded { _ in startOffset = offset }
                    : nil
            )
            .onTapGesture(count: 2) {
                withAnimation(.spring(duration: 0.3)) {
                    scale = 1
                    angle = .zero
                    offset = .zero
                }
                startScale = 1
                startAngle = .zero
                startOffset = .zero
            }
    }
}

/// A short silent clip that loops, in the system's video player (catalog row PLC-01).
/// A recorder gets no structure from a video: it must show a placeholder.
struct ProductVideo: View {
    @State private var clip = DemoClip()

    var body: some View {
        VideoPlayer(player: clip.player)
            .aspectRatio(16 / 9, contentMode: .fit)
            .background(.black)
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .overlay(alignment: .topLeading) {
                Text("Demo clip")
                    .appFont(.labelMedium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.black.opacity(0.5), in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
                    .padding(12)
                    .allowsHitTesting(false)
            }
            .onDisappear { clip.player.pause() }
            .accessibilityIdentifier("SHP-07-video")
    }
}

/// The player of the demo clip: muted, looping, and paused until the user plays it.
private final class DemoClip {
    let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?

    init() {
        player.isMuted = true
        if let url = Bundle.main.url(forResource: "product_clip", withExtension: "mp4") {
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        }
    }
}

/// The size guide: a page that ships with the app, shown in a web view in a sheet
/// (catalog row PLC-03). JavaScript is off; the page has none.
struct SizeGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            SizeGuideWebView(dark: colorScheme == .dark)
                .ignoresSafeArea(edges: .bottom)
                .background(Theme.background)
                .navigationTitle("Size guide")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("Close")
                        .accessibilityIdentifier("SHP-07-size-guide-close")
                    }
                }
        }
        .accessibilityIdentifier("SHP-07-size-guide")
    }
}

private struct SizeGuideWebView: UIViewRepresentable {
    let dark: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.accessibilityIdentifier = "SHP-07-size-guide-web"
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        // The page is loaded again only when the theme changes.
        guard context.coordinator.loadedDark != dark else { return }
        context.coordinator.loadedDark = dark
        guard let url = Bundle.main.url(forResource: "size_guide", withExtension: "html"),
              let page = try? String(contentsOf: url, encoding: .utf8)
        else { return }
        view.loadHTMLString(
            page.replacingOccurrences(of: "{{theme}}", with: dark ? "dark" : "light"),
            baseURL: url.deletingLastPathComponent()
        )
    }

    final class Coordinator {
        var loadedDark: Bool?
    }
}
