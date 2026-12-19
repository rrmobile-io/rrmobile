import UIKit

/// Row SDK-07's screen: everything on it moves at once until its switch is turned off. A bar
/// runs from end to end, eight tiles turn, grow and change colour, and a list scrolls by itself.
/// With the SDK it shows how many events and bytes the recorder emits when nothing is still.
///
/// As on the SwiftUI side, the screen starts moving when it opens: moving is what it is for.
/// It stops when the switch is turned off and when the screen goes away.
final class UKSDKStressController: UKDemoController, UITableViewDataSource {
    private let runSwitch = UKOVLToggleRow("Move everything", isOn: true, id: "SDK-07-run") { _ in }
    private let bar = UKSDKStressBar()
    private let tiles = (0..<8).map { UKSDKStressTile(index: $0) }
    private let table = UITableView(frame: .zero, style: .plain)
    private var link: CADisplayLink?
    private var listTimer: Timer?
    private var observer: UKObserver?
    private let rowCount = 200
    private var row = 0
    private var step = 1

    init() {
        super.init(title: "Stress test", id: "SDK-07-stress")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func viewDidLoad() {
        super.viewDidLoad()
        runSwitch.toggle.addAction(UIAction { [weak self] _ in self?.updateRunning() }, for: .valueChanged)

        let rates = UKLabel(style: .bodySmall, color: UKTheme.onSurfaceVariant)
        let ratesBox = UKSDKOutlinedBox(rates, padding: 12)
        ratesBox.recordingMarker(.block)
        ratesBox.accessibilityIdentifier = "SDK-07-rates"
        observer = UKObserver { [weak rates] in
            rates?.text = "\(Recording.eventCount) events, \(Recording.byteCount) B"
        }

        bar.accessibilityIdentifier = "SDK-07-progress"
        let grid = UIStackView((0..<2).map { line in
            UIStackView(Array(tiles[line * 4..<line * 4 + 4]), axis: .horizontal, spacing: 8, distribution: .fillEqually)
        }, spacing: 8)
        grid.accessibilityIdentifier = "SDK-07-tiles"

        table.dataSource = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 44
        table.backgroundColor = UKTheme.surfaceContainerLow
        table.layer.cornerRadius = Radius.medium
        table.layer.cornerCurve = .continuous
        table.accessibilityIdentifier = "SDK-07-list"

        let column = UIStackView([runSwitch, ratesBox, bar, grid, table], spacing: 12)
        view.addSubview(column)
        column.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            column.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            column.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            column.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bar.heightAnchor.constraint(equalToConstant: 4),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateRunning()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stop()
    }

    private var running: Bool { runSwitch.toggle.isOn && view.window != nil }

    private func updateRunning() {
        if running { start() } else { stop() }
    }

    private func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: UKSDKDisplayLinkProxy(self), selector: #selector(UKSDKDisplayLinkProxy.tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
        // Four rows a second, and back again at either end.
        listTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.scrollList() }
        }
    }

    private func stop() {
        link?.invalidate()
        link = nil
        listTimer?.invalidate()
        listTimer = nil
        // Still, everything is drawn at its start.
        bar.phase = nil
        tiles.forEach { $0.show(time: nil) }
    }

    fileprivate func tick(_ link: CADisplayLink) {
        let time = link.targetTimestamp
        bar.phase = time.truncatingRemainder(dividingBy: 1.4) / 1.4
        tiles.forEach { $0.show(time: time) }
    }

    private func scrollList() {
        if row + step < 0 || row + step >= rowCount { step = -step }
        row += step
        UIView.animate(withDuration: 0.25, delay: 0, options: [.curveLinear, .allowUserInteraction]) {
            self.table.scrollToRow(at: IndexPath(row: self.row, section: 0), at: .top, animated: false)
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rowCount }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row") ?? UITableViewCell(style: .default, reuseIdentifier: "row")
        var content = UIListContentConfiguration.valueCell()
        content.image = UIImage(systemName: "circle.fill")
        content.imageProperties.tintColor = indexPath.row.isMultiple(of: 2) ? UKTheme.accent : .systemBlue
        content.imageProperties.maximumSize = CGSize(width: 10, height: 10)
        content.text = "Row \(indexPath.row + 1)"
        content.textProperties.font = AppTextStyle.bodyMedium.uiFont
        content.textProperties.color = UKTheme.onSurface
        content.secondaryText = formatPrice(1200 + indexPath.row * 35)
        content.secondaryTextProperties.font = AppTextStyle.bodyMedium.uiFont
        content.secondaryTextProperties.color = UKTheme.onSurfaceVariant
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        return cell
    }
}

/// Holds the stress screen weakly for its display link, which keeps its target alive.
final class UKSDKDisplayLinkProxy: NSObject {
    private weak var owner: UKSDKStressController?

    init(_ owner: UKSDKStressController) {
        self.owner = owner
    }

    @objc func tick(_ link: CADisplayLink) {
        owner?.tick(link)
    }
}

/// A bar that runs from end to end, again and again, drawn by the app. It runs left to right
/// in both layout directions, like the time it stands for.
final class UKSDKStressBar: UIView {
    private let capsule = UIView()

    /// Where the run is, from 0 to 1; nil for a bar that stands still at its start.
    var phase: Double? {
        didSet { setNeedsLayout() }
    }

    init() {
        super.init(frame: .zero)
        backgroundColor = UKTheme.surfaceContainerHighest
        clipsToBounds = true
        capsule.backgroundColor = UKTheme.accent
        addSubview(capsule)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        let width = bounds.width * 0.3
        let x = bounds.width * (phase.map { $0 * 1.3 - 0.3 } ?? 0)
        capsule.frame = CGRect(x: x, y: 0, width: width, height: bounds.height)
        capsule.layer.cornerRadius = bounds.height / 2
    }
}

/// A tile that turns, grows and changes colour, each tile at its own pace.
final class UKSDKStressTile: UIView {
    private let index: Int
    private let square = UIView()
    private let blue = UIView()

    init(index: Int) {
        self.index = index
        super.init(frame: .zero)
        square.backgroundColor = UKTheme.accentContainer
        square.layer.cornerRadius = 12
        square.layer.cornerCurve = .continuous
        square.clipsToBounds = true
        blue.backgroundColor = .systemBlue
        blue.alpha = 0
        square.addSubview(blue)
        addSubview(square)
        heightAnchor.constraint(equalToConstant: 64).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let transform = square.transform
        square.transform = .identity
        square.bounds = CGRect(x: 0, y: 0, width: 56, height: 56)
        square.center = CGPoint(x: bounds.midX, y: bounds.midY)
        blue.frame = square.bounds
        square.transform = transform
    }

    /// Draws the tile at a moment, or still when the time is nil.
    func show(time: Double?) {
        guard let time else {
            square.transform = .identity
            blue.alpha = 0
            return
        }
        let i = Double(index)
        let turn = time / (1.4 + i * 0.09) * 2 * .pi
        let grow = 0.9 + 0.2 * sin(time * .pi / (0.7 + i * 0.04))
        blue.alpha = 0.5 + 0.5 * sin(time * .pi / (1.0 + i * 0.06))
        square.transform = CGAffineTransform(rotationAngle: turn).scaledBy(x: grow, y: grow)
    }
}
