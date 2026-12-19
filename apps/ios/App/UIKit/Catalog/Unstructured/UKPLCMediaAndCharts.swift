import AVFoundation
import AVKit
import DGCharts
import Lottie
import UIKit

/// Rows PLC-05 to PLC-08 of the section "Content with no structure".
enum UKPLCRows {
    // MARK: - PLC-05

    /// The pictures of a video are not views: the player draws them into one layer.
    static func video(in controller: UIViewController, onLeave: inout [() -> Void]) -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-05",
            title: "Video",
            note: "The clip bundled with the app, with no sound, played twice. The pictures of a video are not views: "
                + "the player draws them into one layer. Both players are paused until they are started."
        )
        row.caption("AVPlayerViewController, a child of the page, with the system's controls")
        let withControls = UKPLCClip()
        let system = AVPlayerViewController()
        system.player = withControls.player
        system.view.backgroundColor = .black
        controller.addChild(system)
        let systemFrame = UKPLCFrame(system.view, height: 200)
        systemFrame.accessibilityIdentifier = "PLC-05-videoplayer"
        system.didMove(toParent: controller)
        row.add(systemFrame, fullWidth: true)

        row.caption("A bare AVPlayerLayer in a UIView, with a switch of the app's own")
        let bare = UKPLCClip()
        let layerView = UKPLCPlayerView()
        layerView.playerLayer.player = bare.player
        layerView.accessibilityIdentifier = "PLC-05-layer"
        row.add(UKPLCFrame(layerView, height: 200), fullWidth: true)
        let toggle = UKGFXToggle("Playing", id: "PLC-05-play") { on in
            if on { bare.player.play() } else { bare.player.pause() }
        }
        row.add(toggle, fullWidth: true)
        onLeave.append { [weak toggle] in
            withControls.player.pause()
            bare.player.pause()
            toggle?.toggle.setOn(false, animated: false)
        }
        return row
    }

    // MARK: - PLC-06

    static func camera(onLeave: inout [() -> Void]) -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-06",
            title: "Camera preview",
            note: "The camera's live picture in an AVCaptureVideoPreviewLayer. Nothing is taken or saved. "
                + "The camera starts only when the button is pressed."
        )
        let stage = UKPLCCameraStage()
        row.add(stage, fullWidth: true)
        onLeave.append { [weak stage] in stage?.stop() }
        return row
    }

    // MARK: - PLC-07

    static func lottie() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-07",
            title: "Third-party animation",
            note: "A Lottie animation: the library reads a JSON file and draws every frame itself, in layers of its own. "
                + "It is the animation of the shop's order confirmation, here in a loop. At launch it rests on its last frame."
        )
        let animation = UKPLCLottieView()
        animation.accessibilityIdentifier = "PLC-07-animation"
        let box = UIView()
        box.backgroundColor = UKTheme.surfaceContainerHigh
        box.layer.cornerRadius = Radius.small
        box.layer.cornerCurve = .continuous
        box.addSubview(animation)
        animation.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            animation.widthAnchor.constraint(equalToConstant: 160),
            animation.heightAnchor.constraint(equalToConstant: 160),
            animation.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            animation.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
            animation.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -8),
        ])
        row.add(box, fullWidth: true)
        row.add(UKGFXToggle("Playing", id: "PLC-07-playing") { on in
            animation.playing = on
        }, fullWidth: true)
        return row
    }

    // MARK: - PLC-08

    static func charts() -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-08",
            title: "Charts",
            note: "A made-up week of orders in three DGCharts views. Lines, bars, slices, axes and labels are drawn by the "
                + "library: none of them is a view of the app. Tap a bar or a point to highlight it."
        )
        row.caption("LineChartView")
        let line = UKPLCCharts.line()
        line.accessibilityIdentifier = "PLC-08-line"
        row.add(UKPLCCharts.box(line), fullWidth: true)
        row.caption("BarChartView")
        let bar = UKPLCCharts.bar()
        bar.accessibilityIdentifier = "PLC-08-dgcharts"
        row.add(UKPLCCharts.box(bar), fullWidth: true)
        row.caption("PieChartView: the share of the week's orders on each day")
        let pie = UKPLCCharts.pie()
        pie.accessibilityIdentifier = "PLC-08-pie"
        row.add(UKPLCCharts.box(pie, height: 240), fullWidth: true)
        return row
    }
}

/// The bundled clip, muted, in a player that starts it again when it ends.
final class UKPLCClip {
    let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?

    init() {
        player.isMuted = true
        if let url = Bundle.main.url(forResource: "product_clip", withExtension: "mp4") {
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        }
    }
}

/// A view whose layer is an AVPlayerLayer.
final class UKPLCPlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        // The layer class above makes this cast always succeed.
        layer as! AVPlayerLayer
    }

    init() {
        super.init(frame: .zero)
        backgroundColor = .black
        playerLayer.videoGravity = .resizeAspect
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - PLC-06

/// The camera row: a button, then the preview, or a notice when there is no camera or it is not
/// allowed.
final class UKPLCCameraStage: UIView {
    private let feed = UKPLCCameraFeed()
    private let column = UIStackView([], spacing: 12, alignment: .leading)
    private var showing = false

    init() {
        super.init(frame: .zero)
        addSubview(column)
        column.pin(to: self)
        showOff()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func stop() {
        guard showing else { return }
        feed.stop()
        showOff()
    }

    private func set(_ views: [UIView]) {
        column.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for view in views {
            column.addArrangedSubview(view)
            if view is UKPLCFrame || view is UKPLCNotice {
                view.widthAnchor.constraint(equalTo: column.widthAnchor).isActive = true
            }
        }
        aniLayoutPage()
    }

    private func showOff() {
        showing = false
        let start = Self.button("Show the camera's picture", symbol: "camera", id: "PLC-06-start") { [weak self] in
            Task { await self?.start() }
        }
        set([start])
    }

    private func start() async {
        // No question is asked on a device that has no camera to allow.
        guard UKPLCCameraFeed.deviceHasCamera else {
            show(notice: UKPLCNotice(title: "No camera", text: "This device has no camera the app can use. The simulator has none.", symbol: "camera.metering.unknown"), id: "PLC-06-no-camera")
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            show(notice: UKPLCNotice(title: "Camera not allowed", text: "The app may not use the camera. Allow it in the Settings app, under rrmobile.", symbol: "lock"), id: "PLC-06-refused")
            return
        }
        guard feed.configure() else {
            show(notice: UKPLCNotice(title: "No camera", text: "This device has no camera the app can use. The simulator has none.", symbol: "camera.metering.unknown"), id: "PLC-06-no-camera")
            return
        }
        feed.start()
        showing = true
        let preview = UKPLCPreviewView()
        preview.previewLayer.session = feed.session
        preview.accessibilityIdentifier = "PLC-06-preview"
        let stop = Self.button("Stop the camera", symbol: "stop.fill", id: "PLC-06-stop") { [weak self] in
            self?.stop()
        }
        set([UKPLCFrame(preview, height: 260), stop])
    }

    private func show(notice: UKPLCNotice, id: String) {
        notice.accessibilityIdentifier = id
        set([notice])
    }

    private static func button(_ title: String, symbol: String, id: String, action: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.bordered()
        configuration.title = title
        configuration.image = UIImage(systemName: symbol)
        configuration.imagePadding = 6
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
        button.accessibilityIdentifier = id
        return button
    }
}

/// The capture session: a preview only, from the back camera or else the front one. The session
/// is started and stopped off the main thread, as AVFoundation asks.
nonisolated final class UKPLCCameraFeed: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "io.rrmobile.demo.uikit-catalog-camera")
    private var configured = false

    static var camera: AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
    }

    static var deviceHasCamera: Bool {
        camera != nil
    }

    /// Adds the camera. Returns false when the device has none.
    func configure() -> Bool {
        if configured { return true }
        guard let device = Self.camera,
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input)
        else { return false }
        session.addInput(input)
        configured = true
        return true
    }

    func start() {
        queue.async {
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }
}

/// A view whose layer is an AVCaptureVideoPreviewLayer.
final class UKPLCPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        // The layer class above makes this cast always succeed.
        layer as! AVCaptureVideoPreviewLayer
    }

    init() {
        super.init(frame: .zero)
        backgroundColor = .black
        previewLayer.videoGravity = .resizeAspectFill
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

// MARK: - PLC-07

/// The order confirmation animation, in the theme's colors. It rests on its last frame until it plays.
final class UKPLCLottieView: UIView {
    var playing = false {
        didSet {
            guard playing != oldValue else { return }
            if playing {
                animation.play(fromProgress: 0, toProgress: 1, loopMode: .loop)
            } else {
                animation.pause()
            }
        }
    }
    private let animation = LottieAnimationView(name: "order_confirmed")

    init() {
        super.init(frame: .zero)
        animation.contentMode = .scaleAspectFit
        animation.backgroundBehavior = .pauseAndRestore
        animation.currentProgress = 1
        addSubview(animation)
        animation.pin(to: self)
        colorize()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPLCLottieView, _: UITraitCollection) in
            view.colorize()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func colorize() {
        let primary = ColorValueProvider(lottieColor(UKTheme.primary))
        animation.setValueProvider(primary, keypath: AnimationKeypath(keypath: "circle.**.Color"))
        animation.setValueProvider(primary, keypath: AnimationKeypath(keypath: "ring.**.Color"))
        animation.setValueProvider(ColorValueProvider(lottieColor(UKTheme.onPrimary)), keypath: AnimationKeypath(keypath: "check.**.Color"))
    }

    /// A theme color as Lottie wants it, for the theme now on.
    private func lottieColor(_ color: UIColor) -> LottieColor {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.resolvedColor(with: traitCollection).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return LottieColor(r: Double(red), g: Double(green), b: Double(blue), a: 1)
    }
}

// MARK: - PLC-08

/// The charts of PLC-08, and the made-up week they show: the shop's orders on each day.
enum UKPLCCharts {
    static let week: [(day: String, orders: Int)] = [
        ("Mon", 42), ("Tue", 58), ("Wed", 51), ("Thu", 67), ("Fri", 90), ("Sat", 124), ("Sun", 76),
    ]

    /// A chart on the low surface, with room around it.
    static func box(_ chart: UIView, height: CGFloat = 200) -> UIView {
        let box = UKPaddingView(chart, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        box.backgroundColor = UKTheme.surfaceContainerLow
        box.layer.cornerRadius = Radius.small
        box.layer.cornerCurve = .continuous
        chart.heightAnchor.constraint(equalToConstant: height).isActive = true
        return box
    }

    static func line() -> UIView {
        let chart = LineChartView()
        setUp(chart)
        setUpAxes(chart)
        return UKPLCThemedChart(chart) { chart, traits in
            guard let chart = chart as? LineChartView else { return }
            let entries = week.enumerated().map { ChartDataEntry(x: Double($0.offset), y: Double($0.element.orders)) }
            let set = LineChartDataSet(entries: entries, label: "Orders")
            let accent = UKTheme.accent.resolvedColor(with: traits)
            set.colors = [accent]
            set.circleColors = [accent]
            set.circleRadius = 4
            set.lineWidth = 2.5
            set.mode = .cubicBezier
            set.valueFormatter = DefaultValueFormatter(decimals: 0)
            set.drawFilledEnabled = true
            set.fillColor = accent
            set.fillAlpha = 0.15
            set.valueTextColor = UIColor.label.resolvedColor(with: traits)
            set.highlightColor = UIColor.label.resolvedColor(with: traits)
            colorAxes(chart, traits)
            chart.data = LineChartData(dataSet: set)
        }
    }

    static func bar() -> UIView {
        let chart = BarChartView()
        setUp(chart)
        setUpAxes(chart)
        return UKPLCThemedChart(chart) { chart, traits in
            guard let chart = chart as? BarChartView else { return }
            let entries = week.enumerated().map { BarChartDataEntry(x: Double($0.offset), y: Double($0.element.orders)) }
            let set = BarChartDataSet(entries: entries, label: "Orders")
            set.valueFormatter = DefaultValueFormatter(decimals: 0)
            set.colors = [UKTheme.accent.resolvedColor(with: traits)]
            set.valueTextColor = UIColor.label.resolvedColor(with: traits)
            set.highlightColor = UIColor.label.resolvedColor(with: traits)
            colorAxes(chart, traits)
            chart.data = BarChartData(dataSet: set)
        }
    }

    static func pie() -> UIView {
        let chart = PieChartView()
        setUp(chart)
        chart.legend.enabled = true
        chart.rotationEnabled = false
        chart.holeRadiusPercent = 0.45
        chart.transparentCircleRadiusPercent = 0.5
        chart.centerText = "\(week.reduce(0) { $0 + $1.orders }) orders"
        return UKPLCThemedChart(chart) { chart, traits in
            guard let chart = chart as? PieChartView else { return }
            let entries = week.map { PieChartDataEntry(value: Double($0.orders), label: $0.day) }
            let set = PieChartDataSet(entries: entries, label: "")
            let palette: [UIColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemTeal, .systemBlue, .systemPurple]
            set.colors = palette.map { $0.resolvedColor(with: traits) }
            set.sliceSpace = 2
            set.valueFormatter = DefaultValueFormatter(decimals: 0)
            set.valueTextColor = .black
            set.valueFont = .systemFont(ofSize: 11, weight: .semibold)
            let label = UIColor.label.resolvedColor(with: traits)
            chart.holeColor = UKTheme.surfaceContainerLow.resolvedColor(with: traits)
            chart.transparentCircleColor = UKTheme.surfaceContainerLow.resolvedColor(with: traits).withAlphaComponent(0.5)
            chart.entryLabelColor = .black
            chart.legend.textColor = label
            chart.centerAttributedText = NSAttributedString(
                string: "\(week.reduce(0) { $0 + $1.orders }) orders",
                attributes: [.foregroundColor: label, .font: UIFont.preferredFont(forTextStyle: .caption1)]
            )
            chart.data = PieChartData(dataSet: set)
        }
    }

    private static func setUp(_ chart: ChartViewBase) {
        chart.legend.enabled = false
        chart.chartDescription.enabled = false
        chart.backgroundColor = .clear
    }

    private static func setUpAxes(_ chart: BarLineChartViewBase) {
        chart.rightAxis.enabled = false
        // A drag over the chart scrolls the page. A tap still highlights a bar or a point.
        chart.dragEnabled = false
        chart.setScaleEnabled(false)
        chart.pinchZoomEnabled = false
        chart.doubleTapToZoomEnabled = false
        chart.xAxis.labelPosition = .bottom
        chart.xAxis.granularity = 1
        chart.xAxis.drawGridLinesEnabled = false
        chart.xAxis.valueFormatter = IndexAxisValueFormatter(values: week.map(\.day))
        chart.leftAxis.axisMinimum = 0
    }

    private static func colorAxes(_ chart: BarLineChartViewBase, _ traits: UITraitCollection) {
        let label = UIColor.label.resolvedColor(with: traits)
        chart.xAxis.labelTextColor = label
        chart.leftAxis.labelTextColor = label
        chart.leftAxis.gridColor = UIColor.separator.resolvedColor(with: traits)
    }
}

/// A chart whose data is made again when the theme changes, so its colors follow the theme.
final class UKPLCThemedChart: UIView {
    private let chart: ChartViewBase
    private let fill: (ChartViewBase, UITraitCollection) -> Void

    init(_ chart: ChartViewBase, fill: @escaping (ChartViewBase, UITraitCollection) -> Void) {
        self.chart = chart
        self.fill = fill
        super.init(frame: .zero)
        addSubview(chart)
        chart.pin(to: self)
        fill(chart, traitCollection)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UKPLCThemedChart, _: UITraitCollection) in
            view.fill(view.chart, view.traitCollection)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

}
