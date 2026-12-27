import GoogleMaps
import MapKit
import SwiftUI
import WebKit

// Rows PLC-03, PLC-04 and PLC-10 of the section "Content with no structure".

// MARK: - A web view

/// What a `KitWebView` shows.
enum WebContent: Equatable {
    case html(String)
    case url(URL)
}

/// How far a web view got with its page.
enum WebLoadState: Equatable {
    case loading, loaded, failed(String)

    var text: String {
        switch self {
        case .loading: "loading"
        case .loaded: "loaded"
        case .failed(let reason): "failed: \(reason)"
        }
    }
}

/// A WKWebView. The page is loaded again only when the content changes.
struct KitWebView: UIViewRepresentable {
    let content: WebContent
    /// The origin whose pages the recorder records, with rrweb inside the page. Nil records none.
    var recordedOrigin: String?
    var state: Binding<WebLoadState>?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .clear
        if let recordedOrigin { Recording.recordPages(of: view, origin: recordedOrigin) }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.state = state
        guard context.coordinator.shown != content else { return }
        context.coordinator.shown = content
        switch content {
        // A page from a string has no origin of its own. A recorded one is given the origin the recorder lists.
        case .html(let page): view.loadHTMLString(page, baseURL: recordedOrigin.flatMap(URL.init(string:)))
        case .url(let url): view.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var shown: WebContent?
        var state: Binding<WebLoadState>?

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            state?.wrappedValue = .loading
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            state?.wrappedValue = .loaded
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            state?.wrappedValue = .failed(error.localizedDescription)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
            state?.wrappedValue = .failed(error.localizedDescription)
        }
    }
}

/// The page bundled for PLC-03, in the colours of the theme now on.
private enum BundledPage {
    static func html(dark: Bool) -> String {
        guard let url = Bundle.main.url(forResource: "catalog_page", withExtension: "html"),
              let page = try? String(contentsOf: url, encoding: .utf8)
        else { return "<p>catalog_page.html is missing from the app.</p>" }
        return page.replacingOccurrences(of: "{{theme}}", with: dark ? "dark" : "light")
    }
}

// MARK: - PLC-03

struct WebViewRow: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let page = BundledPage.html(dark: colorScheme == .dark)
        Element(
            id: "PLC-03",
            title: "Web view",
            note: "A page bundled with the app: a heading, a list, two text fields, a part that opens and a frame. "
                + "The web view draws all of it and scrolls it. The same page is shown twice. The recorder records the first "
                + "with rrweb, inside the page: the page has no script of its own, and the recorder's script loads rrweb "
                + "from rrweb's CDN."
        ) {
            Caption("WKWebView, a UIKit view")
            KitWebView(content: .html(page), recordedOrigin: Recording.pageOrigin)
                .contentFrame(height: 340)
                .accessibilityIdentifier("PLC-03-wkwebview")

            Caption("WebView, SwiftUI's own (iOS 26)")
            if #available(iOS 26, *) {
                SwiftUIWebView(html: page)
                    .contentFrame(height: 340)
                    .accessibilityIdentifier("PLC-03-webview")
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

@available(iOS 26, *)
private struct SwiftUIWebView: View {
    let html: String

    @State private var page = WebPage()

    var body: some View {
        WebView(page)
            .task(id: html) {
                page.load(html: html)
            }
    }
}

// MARK: - PLC-10

struct WebsiteRow: View {
    @State private var state = WebLoadState.loading

    var body: some View {
        Element(
            id: "PLC-10",
            title: "A real website",
            note: "https://www.rrmobile.io, loaded from the network and recorded with rrweb like PLC-03. The page is not the "
                + "app's: it comes from another server, with whatever that server sends. Its GitHub links open github.com, which the "
                + "app does not list, so from there the recording shows the web placeholder."
        ) {
            KitWebView(content: .url(Website.url), recordedOrigin: Recording.website, state: $state)
                .contentFrame(height: 280)
                .accessibilityIdentifier("PLC-10-inline")
            Readout("page: \(state.text)")
            DemoLink("Open it on a screen of its own", id: "PLC-10-site")
        }
    }
}

private enum Website {
    static let url = URL(string: Recording.website)!
}

struct WebsiteDemo: View {
    @State private var state = WebLoadState.loading

    var body: some View {
        DemoPage(title: "rrmobile.io", id: "PLC-10-site") {
            KitWebView(content: .url(Website.url), recordedOrigin: Recording.website, state: $state)
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .bottom) {
                    if state != .loaded {
                        Text("page: \(state.text)")
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundStyle(Theme.onSurface)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Theme.surfaceContainerHigh, in: Capsule())
                            .padding(.bottom, 16)
                    }
                }
                .background(Theme.background)
        }
    }
}

// MARK: - PLC-04

struct MapsRow: View {
    var body: some View {
        Element(
            id: "PLC-04",
            title: "Map",
            note: "The shop's six stores on two maps. Each map draws its own tiles and pins, and takes its own gestures."
        ) {
            Caption("MapKit: Map with a Marker for each store")
            Map(initialPosition: .region(StoreMap.region)) {
                ForEach(ShopAccount.stores) { store in
                    Marker(store.name, systemImage: "bag.fill", coordinate: StoreMap.coordinate(of: store))
                }
            }
            .contentFrame(height: 240)
            .accessibilityIdentifier("PLC-04-mapkit")

            Caption("Google Maps SDK: GMSMapView, a UIKit view, with a GMSMarker for each store")
            if let key = GoogleMapsKey.value {
                GoogleMap(key: key)
                    .contentFrame(height: 240)
                    .accessibilityIdentifier("PLC-04-google")
            } else {
                ContentNotice(
                    title: "No map key",
                    text: "Google Maps draws nothing without a key, and the repo holds none. To see the map, put "
                        + "GOOGLE_MAPS_API_KEY = your-key in apps/ios/Secrets.xcconfig, which is never committed, and build again.",
                    symbol: "key"
                )
                .accessibilityIdentifier("PLC-04-no-key")
            }
        }
    }
}

private enum StoreMap {
    static func coordinate(of store: Store) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude)
    }

    static var center: CLLocationCoordinate2D {
        let latitudes = ShopAccount.stores.map(\.latitude)
        let longitudes = ShopAccount.stores.map(\.longitude)
        return CLLocationCoordinate2D(
            latitude: ((latitudes.min() ?? 0) + (latitudes.max() ?? 0)) / 2,
            longitude: ((longitudes.min() ?? 0) + (longitudes.max() ?? 0)) / 2
        )
    }

    static var region: MKCoordinateRegion {
        let latitudes = ShopAccount.stores.map(\.latitude)
        let longitudes = ShopAccount.stores.map(\.longitude)
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: ((latitudes.max() ?? 0) - (latitudes.min() ?? 0)) * 1.6 + 0.02,
                longitudeDelta: ((longitudes.max() ?? 0) - (longitudes.min() ?? 0)) * 1.6 + 0.02
            )
        )
    }
}

/// The Google Maps key, from the build setting GOOGLE_MAPS_API_KEY by way of Info.plist.
/// Nil when the build had no key.
enum GoogleMapsKey {
    static let value: String? = {
        let key = (Bundle.main.object(forInfoDictionaryKey: "GoogleMapsAPIKey") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return key.isEmpty ? nil : key
    }()
}

private struct GoogleMap: UIViewRepresentable {
    let key: String

    /// The SDK takes its key once, before the first map is made.
    private static var keyGiven = false

    func makeUIView(context: Context) -> GMSMapView {
        if !Self.keyGiven {
            Self.keyGiven = GMSServices.provideAPIKey(key)
        }
        let options = GMSMapViewOptions()
        options.camera = GMSCameraPosition(target: StoreMap.center, zoom: 12)
        let map = GMSMapView(options: options)
        for store in ShopAccount.stores {
            let marker = GMSMarker(position: StoreMap.coordinate(of: store))
            marker.title = store.name
            marker.snippet = store.street
            marker.map = map
        }
        return map
    }

    func updateUIView(_ map: GMSMapView, context: Context) {}
}
