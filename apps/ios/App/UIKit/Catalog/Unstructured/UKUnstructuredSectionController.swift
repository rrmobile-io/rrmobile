import GoogleMaps
import MapKit
import SafariServices
import UIKit
import WebKit

/// The UIKit catalog's section "Content with no structure" (PLC): views whose content the app does
/// not lay out with views of its own. A web page, a map, a video, a camera picture, an animation
/// from a library, charts, SwiftUI, scenes drawn with the graphics chip, and views another process
/// draws. Rows PLC-03 to PLC-10 and PLC-51 to PLC-53 mirror the SwiftUI rows; PLC-U01 and PLC-U02
/// show Live Photos and the map's Look Around and place details, which SwiftUI has no row for.
///
/// UIKit knows where each of these views is and how large; what is inside it is drawn by the
/// view's own code, by a library, or by another process.
final class UKUnstructuredSectionController: UKSectionController, UKCatalogSection {
    static let code = "PLC"
    static let title = "Content with no structure"
    static let elementCount = 13
    static let built = true
    static var demos: [String: () -> UIViewController] {
        ["PLC-10-site": { UKPLCWebsiteController() }]
    }

    /// What the rows stop when the page is left: the video, the camera, the scenes.
    private var onLeave: [() -> Void] = []

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(webView())
        add(maps())
        add(UKPLCRows.video(in: self, onLeave: &onLeave))
        add(UKPLCRows.camera(onLeave: &onLeave))
        add(UKPLCRows.lottie())
        add(UKPLCRows.charts())
        add(UKPLCHosting.row(in: self))
        add(website())
        add(UKPLCMoreRows.otherProcesses(in: self))
        add(UKPLCMoreRows.gamesAnd3D(onLeave: &onLeave))
        add(UKPLCMoreRows.drawingAndDocuments())
        add(UKPLCMoreRows.livePhotos())
        add(UKPLCMoreRows.lookAround())
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        onLeave.forEach { $0() }
    }

    // MARK: - PLC-03

    private func webView() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-03",
            title: "Web view",
            note: "A page bundled with the app: a heading, a list, two text fields, a part that opens and a frame. "
                + "The web view draws all of it and scrolls it. The recorder records it with rrweb, inside the page: "
                + "the page has no script of its own, and the recorder's script loads rrweb from rrweb's CDN."
        )
        row.caption("WKWebView, with the page in the colors of the theme now on")
        let web = UKPLCWebView(origin: Recording.pageOrigin)
        web.accessibilityIdentifier = "PLC-03-wkwebview"
        web.showBundledPage()
        // The page has the theme's colors in it, so a change of theme loads it again.
        web.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPLCWebView, previous: UITraitCollection) in
            if view.traitCollection.userInterfaceStyle != previous.userInterfaceStyle { view.showBundledPage() }
        }
        row.add(UKPLCFrame(web, height: 340), fullWidth: true)
        return row
    }

    // MARK: - PLC-04

    private func maps() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-04",
            title: "Map",
            note: "The shop's six stores on two maps. Each map draws its own tiles and pins, and takes its own gestures."
        )
        row.caption("MapKit: MKMapView with a marker for each store, a line between them, the compass and the scale")
        let map = UKPLCStoreMap()
        map.accessibilityIdentifier = "PLC-04-mapkit"
        row.add(UKPLCFrame(map, height: 240), fullWidth: true)

        row.caption("Google Maps SDK: GMSMapView with a GMSMarker for each store")
        if let key = GoogleMapsKey.value {
            let google = UKPLCGoogleMap.make(key: key)
            google.accessibilityIdentifier = "PLC-04-google"
            row.add(UKPLCFrame(google, height: 240), fullWidth: true)
        } else {
            let notice = UKPLCNotice(
                title: "No map key",
                text: "Google Maps draws nothing without a key, and the repo holds none. To see the map, put "
                    + "GOOGLE_MAPS_API_KEY = your-key in apps/ios/Secrets.xcconfig, which is never committed, and build again.",
                symbol: "key"
            )
            notice.accessibilityIdentifier = "PLC-04-no-key"
            row.add(notice, fullWidth: true)
        }
        return row
    }

    // MARK: - PLC-10

    private func website() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-10",
            title: "A real website",
            note: "https://www.rrmobile.io, loaded from the network and recorded with rrweb like PLC-03. The page is not the "
                + "app's: it comes from another server, with whatever that server sends. Its GitHub links open github.com, which the "
                + "app does not list, so from there the recording shows the web placeholder."
        )
        row.caption("WKWebView")
        let web = UKPLCWebView(origin: Recording.website)
        web.accessibilityIdentifier = "PLC-10-inline"
        let line = UKReadout("page: loading")
        web.stateChanged = { line.text = "page: \($0)" }
        web.load(URLRequest(url: UKPLCWebView.websiteURL))
        row.add(UKPLCFrame(web, height: 280), fullWidth: true)
        row.add(line, fullWidth: true)
        row.add(UKDemoLink("Open it on a screen of its own", id: "PLC-10-site"), fullWidth: true)

        row.caption("SFSafariViewController: Safari, over the app. The app sees nothing of the page")
        var configuration = UIButton.Configuration.bordered()
        configuration.title = "Open rrmobile.io in Safari"
        configuration.image = UIImage(systemName: "safari")
        configuration.imagePadding = 6
        let safari = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            let browser = SFSafariViewController(url: UKPLCWebView.websiteURL)
            browser.modalPresentationStyle = .fullScreen
            self?.present(browser, animated: true)
        })
        safari.accessibilityIdentifier = "PLC-10-safari"
        row.add(safari)
        return row
    }
}

// MARK: - Parts of the section

/// The frame of a piece of content the app does not draw: a fixed height, cut to rounded corners,
/// with a thin line around it.
final class UKPLCFrame: UIView {
    init(_ content: UIView, height: CGFloat) {
        super.init(frame: .zero)
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        clipsToBounds = true
        addSubview(content)
        content.pin(to: self)
        let line = UIView()
        line.isUserInteractionEnabled = false
        line.layer.cornerRadius = Radius.small
        line.layer.cornerCurve = .continuous
        line.gfxBorder(UKTheme.outlineVariant, width: 1)
        addSubview(line)
        line.pin(to: self)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// What a row shows in place of content it cannot show here.
final class UKPLCNotice: UIView {
    init(title: String, text: String, symbol: String = "exclamationmark.triangle") {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHigh
        layer.cornerRadius = Radius.small
        layer.cornerCurve = .continuous
        let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(textStyle: .subheadline)))
        icon.tintColor = UKTheme.onSurface
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let heading = UIStackView([icon, UKLabel(title, style: .titleSmall)], axis: .horizontal, spacing: 6, alignment: .center)
        let column = UIStackView([heading, UKLabel(text, style: .bodySmall, color: UKTheme.onSurfaceVariant)], spacing: 4, alignment: .leading)
        addSubview(column)
        column.pin(to: self, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A WKWebView whose pages from one origin the recorder records, and that says how far it got
/// with its page.
final class UKPLCWebView: WKWebView, WKNavigationDelegate {
    static let websiteURL = URL(string: Recording.website)!

    var stateChanged: (String) -> Void = { _ in }
    private let origin: String

    init(origin: String) {
        self.origin = origin
        super.init(frame: .zero, configuration: WKWebViewConfiguration())
        navigationDelegate = self
        isOpaque = false
        backgroundColor = .clear
        Recording.recordPages(of: self, origin: origin)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    /// The page bundled for PLC-03, in the colors of the theme now on. A page from a string has no
    /// origin of its own: it is given the origin the recorder lists.
    func showBundledPage() {
        let dark = traitCollection.userInterfaceStyle == .dark
        let page: String
        if let url = Bundle.main.url(forResource: "catalog_page", withExtension: "html"),
           let text = try? String(contentsOf: url, encoding: .utf8) {
            page = text.replacingOccurrences(of: "{{theme}}", with: dark ? "dark" : "light")
        } else {
            page = "<p>catalog_page.html is missing from the app.</p>"
        }
        loadHTMLString(page, baseURL: URL(string: origin))
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        stateChanged("loading")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        stateChanged("loaded")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        stateChanged("failed: \(error.localizedDescription)")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        stateChanged("failed: \(error.localizedDescription)")
    }
}

/// The screen of PLC-10: rrmobile.io over the whole screen, with a line that says how far the page got.
final class UKPLCWebsiteController: UKDemoController {
    init() {
        super.init(title: "rrmobile.io", id: "PLC-10-site")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let web = UKPLCWebView(origin: Recording.website)
        view.addSubview(web)
        web.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        let status = UKPaddingView(UKReadout("page: loading"), insets: NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
        status.backgroundColor = UKTheme.surfaceContainerHigh
        status.layer.cornerRadius = 16
        status.layer.cornerCurve = .continuous
        view.addSubview(status)
        status.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            status.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            status.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
        web.stateChanged = { [weak status] state in
            (status?.content as? UKReadout)?.text = "page: \(state)"
            status?.isHidden = state == "loaded"
        }
        web.load(URLRequest(url: UKPLCWebView.websiteURL))
    }
}

/// The six stores on an MKMapView: a marker for each, a line from one to the next, and the
/// compass and the scale, which the app adds as views of their own so they always show.
final class UKPLCStoreMap: UIView, MKMapViewDelegate {
    private let map = MKMapView()

    init() {
        super.init(frame: .zero)
        map.delegate = self
        map.showsCompass = false
        map.showsScale = false
        map.pointOfInterestFilter = .excludingAll
        addSubview(map)
        map.pin(to: self)
        let stores = ShopAccount.stores
        let coordinates = stores.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        for (store, coordinate) in zip(stores, coordinates) {
            let pin = MKPointAnnotation()
            pin.coordinate = coordinate
            pin.title = store.name
            pin.subtitle = store.street
            map.addAnnotation(pin)
        }
        map.addOverlay(MKPolyline(coordinates: coordinates, count: coordinates.count))
        map.setRegion(Self.region(of: coordinates), animated: false)

        let compass = MKCompassButton(mapView: map)
        compass.compassVisibility = .visible
        let scale = MKScaleView(mapView: map)
        scale.scaleVisibility = .visible
        for view in [compass, scale] as [UIView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            compass.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            compass.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            scale.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            scale.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    static func region(of coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: ((latitudes.min() ?? 0) + (latitudes.max() ?? 0)) / 2,
            longitude: ((longitudes.min() ?? 0) + (longitudes.max() ?? 0)) / 2
        )
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: ((latitudes.max() ?? 0) - (latitudes.min() ?? 0)) * 1.6 + 0.02,
                longitudeDelta: ((longitudes.max() ?? 0) - (longitudes.min() ?? 0)) * 1.6 + 0.02
            )
        )
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
        let marker = mapView.dequeueReusableAnnotationView(withIdentifier: "store") as? MKMarkerAnnotationView
            ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: "store")
        marker.annotation = annotation
        marker.glyphImage = UIImage(systemName: "bag.fill")
        marker.markerTintColor = UKTheme.accent
        return marker
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        let line = MKPolylineRenderer(overlay: overlay)
        line.strokeColor = UKTheme.primary
        line.lineWidth = 3
        line.lineDashPattern = [6, 4]
        return line
    }
}

/// The stores on a Google map.
enum UKPLCGoogleMap {
    /// The SDK takes its key once, before the first map is made.
    private static var keyGiven = false

    static func make(key: String) -> UIView {
        if !keyGiven {
            keyGiven = GMSServices.provideAPIKey(key)
        }
        let coordinates = ShopAccount.stores.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        let options = GMSMapViewOptions()
        options.camera = GMSCameraPosition(target: UKPLCStoreMap.region(of: coordinates).center, zoom: 12)
        let map = GMSMapView(options: options)
        for store in ShopAccount.stores {
            let marker = GMSMarker(position: CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude))
            marker.title = store.name
            marker.snippet = store.street
            marker.map = map
        }
        return map
    }
}
