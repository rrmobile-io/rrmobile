import MapKit
import UIKit

/// SHP-11: the stores, on a map with a sheet that stays over it.
///
/// For a recorder: Apple's map draws itself and gives no structure, so it must become a
/// placeholder (catalog row PLC-03), and a sheet is on the screen the whole time, with the map
/// still usable behind it. With `choosing`, the checkout asks for a pick-up store.
///
/// The settings button stays in the navigation bar: the settings open over the sheet.
final class UKShopStoreLocatorController: UKShopScreen, MKMapViewDelegate {
    private static let peekHeight: CGFloat = 240
    private static let peek = UISheetPresentationController.Detent.Identifier("peek")

    private let choosing: Bool
    private let map = MKMapView()
    private var stores: [Store] { ShopAccount.stores }
    private lazy var sheet = UKShopStoreSheetController(stores: stores, choosing: choosing) { [weak self] store in
        self?.select(store.id, fromMap: false)
    } onDirections: { [weak self] store in
        self?.directions(to: store)
    } onChosen: { [weak self] store in
        self?.choose(store)
    }

    init(root: UKShopController, choosing: Bool) {
        self.choosing = choosing
        super.init(root: root)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        screenName = "uikit/shop/store-locator"
        title = choosing ? "Choose a store" : "Stores"
        navigationItem.largeTitleDisplayMode = .never
        let opaque = UINavigationBarAppearance()
        opaque.configureWithDefaultBackground()
        navigationItem.scrollEdgeAppearance = opaque

        map.delegate = self
        map.accessibilityIdentifier = "SHP-11-map"
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "store")
        view.addSubview(map)
        map.pin(to: view)
        map.addAnnotations(stores.map(UKShopStoreAnnotation.init))
        showAllStores(animated: false)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentSheetIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // The sheet belongs to this screen: it goes when the screen does.
        if isMovingFromParent, presentedViewController != nil {
            dismiss(animated: false)
        }
    }

    private func presentSheetIfNeeded() {
        guard presentedViewController == nil, sheet.presentingViewController == nil else { return }
        if let controller = sheet.sheetPresentationController {
            controller.detents = [.custom(identifier: Self.peek) { _ in Self.peekHeight }, .large()]
            controller.selectedDetentIdentifier = Self.peek
            controller.largestUndimmedDetentIdentifier = Self.peek
            controller.prefersGrabberVisible = true
            controller.prefersScrollingExpandsWhenScrolledToEdge = true
        }
        sheet.isModalInPresentation = true
        present(sheet, animated: true)
    }

    // MARK: The map

    /// Every store in view, above the sheet.
    private func showAllStores(animated: Bool) {
        let latitudes = stores.map(\.latitude)
        let longitudes = stores.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: ((latitudes.min() ?? 0) + (latitudes.max() ?? 0)) / 2,
            longitude: ((longitudes.min() ?? 0) + (longitudes.max() ?? 0)) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: ((latitudes.max() ?? 0) - (latitudes.min() ?? 0)) * 1.6 + 0.02,
            longitudeDelta: ((longitudes.max() ?? 0) - (longitudes.min() ?? 0)) * 1.4 + 0.02
        )
        show(MKCoordinateRegion(center: center, span: span), animated: animated)
    }

    /// Shows a region in the part of the map the sheet leaves clear.
    private func show(_ region: MKCoordinateRegion, animated: Bool) {
        let topLeft = MKMapPoint(CLLocationCoordinate2D(latitude: region.center.latitude + region.span.latitudeDelta / 2, longitude: region.center.longitude - region.span.longitudeDelta / 2))
        let bottomRight = MKMapPoint(CLLocationCoordinate2D(latitude: region.center.latitude - region.span.latitudeDelta / 2, longitude: region.center.longitude + region.span.longitudeDelta / 2))
        let rect = MKMapRect(x: min(topLeft.x, bottomRight.x), y: min(topLeft.y, bottomRight.y), width: abs(bottomRight.x - topLeft.x), height: abs(bottomRight.y - topLeft.y))
        map.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 0, left: 0, bottom: Self.peekHeight, right: 0), animated: animated)
    }

    private func select(_ id: String, fromMap: Bool) {
        sheet.selectedId = id
        guard let store = stores.first(where: { $0.id == id }) else { return }
        if !fromMap, let annotation = map.annotations.first(where: { ($0 as? UKShopStoreAnnotation)?.store.id == id }) {
            map.selectAnnotation(annotation, animated: true)
        }
        let region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude), span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02))
        UIView.animate(withDuration: 0.6) {
            self.show(region, animated: true)
        }
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let annotation = annotation as? UKShopStoreAnnotation else { return nil }
        let view = mapView.dequeueReusableAnnotationView(withIdentifier: "store", for: annotation)
        if let marker = view as? MKMarkerAnnotationView {
            marker.glyphImage = UIImage(systemName: "bag.fill")
            marker.markerTintColor = annotation.store.openNow ? UKTheme.accent : UKTheme.outline
            marker.titleVisibility = .adaptive
        }
        return view
    }

    func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
        guard let annotation = annotation as? UKShopStoreAnnotation, sheet.selectedId != annotation.store.id else { return }
        select(annotation.store.id, fromMap: true)
    }

    // MARK: Actions

    /// Hands the store to the Maps app for directions. This leaves the app.
    private func directions(to store: Store) {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(store.latitude),\(store.longitude)"),
            URLQueryItem(name: "q", value: store.name),
        ]
        if let url = components?.url {
            UIApplication.shared.open(url)
        }
    }

    private func choose(_ store: Store) {
        shop.pickUpStoreId = store.id
        dismiss(animated: true) { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
    }
}

/// A store on the map.
private final class UKShopStoreAnnotation: NSObject, MKAnnotation {
    let store: Store
    let coordinate: CLLocationCoordinate2D
    let title: String?

    init(_ store: Store) {
        self.store = store
        coordinate = CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude)
        title = store.name
    }
}

/// The list of stores, in the sheet. A tap selects a store, which moves the map.
private final class UKShopStoreSheetController: UIViewController {
    var selectedId: String? {
        didSet { update(animated: true) }
    }

    private let stores: [Store]
    private let choosing: Bool
    private let onSelect: (Store) -> Void
    private let onDirections: (Store) -> Void
    private let onChosen: (Store) -> Void
    private var rows: [(store: Store, row: UIView, select: UIControl, choose: UIView?)] = []

    init(stores: [Store], choosing: Bool, onSelect: @escaping (Store) -> Void, onDirections: @escaping (Store) -> Void, onChosen: @escaping (Store) -> Void) {
        self.stores = stores
        self.choosing = choosing
        self.onSelect = onSelect
        self.onDirections = onDirections
        self.onChosen = onChosen
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        UKShopStyle.settleDirection(in: view)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UKTheme.background
        view.accessibilityIdentifier = "SHP-11-sheet"
        let header = UIStackView([
            UKLabel("\(stores.count) stores near you", style: .titleLarge),
            UKLabel("\(stores.filter(\.openNow).count) open now", style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        let headerHolder = UKPaddingView(header, insets: NSDirectionalEdgeInsets(top: 24, leading: 16, bottom: 8, trailing: 16))

        let list = UIStackView([], spacing: 0)
        for store in stores {
            let (row, select) = makeRow(store)
            list.addArrangedSubview(row)
            var chooseHolder: UIView?
            if choosing {
                let choose = UKShopButton(store.openNow ? "Pick up at \(store.name)" : "Closed today, choose another store") { [weak self] in
                    self?.onChosen(store)
                }
                choose.isEnabled = store.openNow
                choose.accessibilityIdentifier = "SHP-11-choose-\(store.id)"
                let holder = UKPaddingView(choose, insets: NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                holder.isHidden = true
                list.addArrangedSubview(holder)
                chooseHolder = holder
            }
            rows.append((store, row, select, chooseHolder))
        }
        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.accessibilityIdentifier = "SHP-11-list"
        scroll.addSubview(list)
        list.pin(to: scroll.contentLayoutGuide, insets: NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 0))
        list.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true

        let stack = UIStackView([headerHolder, scroll], spacing: 0)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        update(animated: false)
    }

    private func makeRow(_ store: Store) -> (UIView, UIControl) {
        let select = UKPressableControl()
        let icon = UIImageView(image: UIImage(systemName: "storefront"))
        icon.tintColor = UKTheme.onSurfaceVariant
        icon.contentMode = .center
        icon.widthAnchor.constraint(equalToConstant: 28).isActive = true
        let status = UKLabel(store.openNow ? "Open now · \(store.hours)" : "Closed · \(store.hours)", style: .labelSmall, color: store.openNow ? UKTheme.onSurface : UKTheme.error)
        let text = UIStackView([
            status,
            UKLabel(store.name, style: .bodyLarge),
            UKLabel("\(store.street) · \(store.distance)", style: .bodyMedium, color: UKTheme.onSurfaceVariant),
        ], spacing: 2)
        let inner = UIStackView([icon, text], axis: .horizontal, spacing: 12, alignment: .center)
        inner.isUserInteractionEnabled = false
        select.addSubview(inner)
        inner.pin(to: select)
        select.isAccessibilityElement = true
        select.accessibilityLabel = [status.text, store.name, "\(store.street) · \(store.distance)"].compactMap { $0 }.joined(separator: ", ")
        select.accessibilityIdentifier = "SHP-11-store-\(store.id)"
        select.addAction(UIAction { [weak self] _ in self?.onSelect(store) }, for: .primaryActionTriggered)

        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: "arrow.triangle.turn.up.right.diamond")
        configuration.baseBackgroundColor = UKTheme.secondaryContainer
        configuration.baseForegroundColor = UKTheme.onSecondaryContainer
        configuration.cornerStyle = .capsule
        let directions = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in self?.onDirections(store) })
        directions.accessibilityLabel = "Directions to \(store.name)"
        directions.accessibilityIdentifier = "SHP-11-directions-\(store.id)"
        directions.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            directions.widthAnchor.constraint(equalToConstant: 44),
            directions.heightAnchor.constraint(equalToConstant: 44),
        ])

        let row = UIStackView([select, directions], axis: .horizontal, spacing: 12, alignment: .center)
        return (UKPaddingView(row, insets: NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)), select)
    }

    private func update(animated: Bool) {
        guard isViewLoaded else { return }
        let apply = {
            for (store, row, select, choose) in self.rows {
                let selected = store.id == self.selectedId
                row.backgroundColor = selected ? UKTheme.secondaryContainer.withAlphaComponent(0.6) : .clear
                select.accessibilityTraits = selected ? [.button, .selected] : .button
                choose?.isHidden = !selected
                choose?.alpha = selected ? 1 : 0
            }
            self.view.layoutIfNeeded()
        }
        if animated, !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration: 0.2, animations: apply)
        } else {
            apply()
        }
    }
}
