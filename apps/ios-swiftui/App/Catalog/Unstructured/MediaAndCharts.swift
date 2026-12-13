import AVFoundation
import AVKit
import Charts
import DGCharts
import Lottie
import SwiftUI

// Rows PLC-05 to PLC-08 of the section "Content with no structure".

// MARK: - PLC-05

struct VideoRow: View {
    @State private var withControls = CatalogClip()
    @State private var bare = CatalogClip()
    @State private var barePlaying = false

    var body: some View {
        Element(
            id: "PLC-05",
            title: "Video",
            note: "The clip bundled with the app, with no sound, played twice. The pictures of a video are not views: "
                + "the player draws them into one layer."
        ) {
            Caption("AVKit's VideoPlayer, with the system's controls")
            VideoPlayer(player: withControls.player)
                .contentFrame(height: 200)
                .accessibilityIdentifier("PLC-05-videoplayer")

            Caption("A bare AVPlayerLayer in a UIView. The button is SwiftUI")
            PlayerLayerView(player: bare.player)
                .contentFrame(height: 200)
                .accessibilityIdentifier("PLC-05-layer")
            Button(barePlaying ? "Pause" : "Play", systemImage: barePlaying ? "pause.fill" : "play.fill") {
                barePlaying.toggle()
                if barePlaying {
                    bare.player.play()
                } else {
                    bare.player.pause()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("PLC-05-play")
        }
        .onDisappear {
            withControls.player.pause()
            bare.player.pause()
            barePlaying = false
        }
    }
}

/// The bundled clip, in a player that starts it again when it ends.
private final class CatalogClip {
    let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?

    init() {
        player.isMuted = true
        if let url = Bundle.main.url(forResource: "product_clip", withExtension: "mp4") {
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        }
    }
}

private struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> LayerView {
        let view = LayerView()
        view.backgroundColor = .black
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ view: LayerView, context: Context) {}

    final class LayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        var playerLayer: AVPlayerLayer {
            // The layer class above makes this cast always succeed.
            layer as! AVPlayerLayer
        }
    }
}

// MARK: - PLC-06

struct CameraRow: View {
    private enum Stage {
        case off, showing, noCamera, refused
    }

    @State private var stage = Stage.off
    @State private var feed = CatalogCameraFeed()

    var body: some View {
        Element(
            id: "PLC-06",
            title: "Camera preview",
            note: "The camera's live picture in an AVCaptureVideoPreviewLayer. Nothing is taken or saved. "
                + "The camera starts only when the button is pressed."
        ) {
            switch stage {
            case .off:
                Button("Show the camera's picture", systemImage: "camera") {
                    Task {
                        await start()
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("PLC-06-start")
            case .showing:
                CatalogCameraPreview(session: feed.session)
                    .contentFrame(height: 260)
                    .accessibilityIdentifier("PLC-06-preview")
                Button("Stop the camera", systemImage: "stop.fill") {
                    feed.stop()
                    stage = .off
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("PLC-06-stop")
            case .noCamera:
                ContentNotice(
                    title: "No camera",
                    text: "This device has no camera the app can use. The simulator has none.",
                    symbol: "camera.metering.unknown"
                )
                .accessibilityIdentifier("PLC-06-no-camera")
            case .refused:
                ContentNotice(
                    title: "Camera not allowed",
                    text: "The app may not use the camera. Allow it in the Settings app, under rrmobile.",
                    symbol: "lock"
                )
                .accessibilityIdentifier("PLC-06-refused")
            }
        }
        .onDisappear {
            if stage == .showing {
                feed.stop()
                stage = .off
            }
        }
    }

    private func start() async {
        // No question is asked on a device that has no camera to allow.
        guard CatalogCameraFeed.deviceHasCamera else {
            stage = .noCamera
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            stage = .refused
            return
        }
        if feed.configure() {
            feed.start()
            stage = .showing
        } else {
            stage = .noCamera
        }
    }
}

/// The capture session: a preview only, from the back camera or else the front one.
/// The session is started and stopped off the main thread, as AVFoundation asks.
private nonisolated final class CatalogCameraFeed: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.example.rrmobile.swiftui.catalog-camera")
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

private struct CatalogCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            // The layer class above makes this cast always succeed.
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

// MARK: - PLC-07

struct LottieRow: View {
    @Environment(\.self) private var environment
    @State private var playing = true

    var body: some View {
        Element(
            id: "PLC-07",
            title: "Third-party animation",
            note: "A Lottie animation: the library reads a JSON file and draws every frame itself, in layers of its own. "
                + "It is the animation of the shop's order confirmation, here in a loop."
        ) {
            LottieView(animation: .named("order_confirmed"))
                .playbackMode(playing ? .playing(.fromProgress(0, toProgress: 1, loopMode: .loop)) : .paused(at: .currentFrame))
                .valueProvider(ColorValueProvider(lottieColor(Theme.primary)), for: AnimationKeypath(keypath: "circle.**.Color"))
                .valueProvider(ColorValueProvider(lottieColor(Theme.primary)), for: AnimationKeypath(keypath: "ring.**.Color"))
                .valueProvider(ColorValueProvider(lottieColor(Theme.onPrimary)), for: AnimationKeypath(keypath: "check.**.Color"))
                .frame(width: 160, height: 160)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .accessibilityIdentifier("PLC-07-animation")
            Toggle("Playing", isOn: $playing)
                .accessibilityIdentifier("PLC-07-playing")
        }
    }

    /// A theme colour as Lottie wants it, for the colour scheme now on.
    private func lottieColor(_ color: Color) -> LottieColor {
        let resolved = color.resolve(in: environment)
        return LottieColor(r: Double(resolved.red), g: Double(resolved.green), b: Double(resolved.blue), a: 1)
    }
}

// MARK: - PLC-08

/// Made-up numbers: the shop's orders on each day of one week.
private nonisolated struct DayOrders: Identifiable, Sendable {
    let day: String
    let orders: Int

    var id: String { day }

    static let week = [
        DayOrders(day: "Mon", orders: 42),
        DayOrders(day: "Tue", orders: 58),
        DayOrders(day: "Wed", orders: 51),
        DayOrders(day: "Thu", orders: 67),
        DayOrders(day: "Fri", orders: 90),
        DayOrders(day: "Sat", orders: 124),
        DayOrders(day: "Sun", orders: 76),
    ]

    static var average: Double {
        Double(week.reduce(0) { $0 + $1.orders }) / Double(week.count)
    }
}

struct ChartsRow: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Element(
            id: "PLC-08",
            title: "Charts",
            note: "The same made-up week of orders in two chart libraries. Bars, axes and labels are drawn by the library: "
                + "none of them is a view of the app."
        ) {
            Caption("Swift Charts: BarMark, with a RuleMark at the average")
            Chart {
                ForEach(DayOrders.week) { day in
                    BarMark(x: .value("Day", day.day), y: .value("Orders", day.orders))
                        .foregroundStyle(Theme.accent)
                        .cornerRadius(4)
                }
                RuleMark(y: .value("Average", DayOrders.average))
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .annotation(position: .top, alignment: .leading) {
                        Text("average \(Int(DayOrders.average.rounded()))")
                            .appFont(.labelSmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
            }
            .frame(height: 200)
            .padding(12)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityIdentifier("PLC-08-swift-charts")

            Caption("DGCharts: BarChartView, a UIKit view. Tap a bar to highlight it")
            KitBarChart(dark: colorScheme == .dark)
                .frame(height: 200)
                .padding(12)
                .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .accessibilityIdentifier("PLC-08-dgcharts")
        }
    }
}

private struct KitBarChart: UIViewRepresentable {
    /// Only tells SwiftUI to update the view when the colour scheme changes.
    let dark: Bool

    func makeUIView(context: Context) -> BarChartView {
        let chart = BarChartView()
        chart.legend.enabled = false
        chart.rightAxis.enabled = false
        chart.chartDescription.enabled = false
        // A drag over the chart scrolls the page. A tap still highlights a bar.
        chart.dragEnabled = false
        chart.setScaleEnabled(false)
        chart.pinchZoomEnabled = false
        chart.doubleTapToZoomEnabled = false
        chart.xAxis.labelPosition = .bottom
        chart.xAxis.granularity = 1
        chart.xAxis.drawGridLinesEnabled = false
        chart.xAxis.valueFormatter = IndexAxisValueFormatter(values: DayOrders.week.map(\.day))
        chart.leftAxis.axisMinimum = 0
        return chart
    }

    func updateUIView(_ chart: BarChartView, context: Context) {
        let entries = DayOrders.week.enumerated().map { index, day in
            BarChartDataEntry(x: Double(index), y: Double(day.orders))
        }
        let set = BarChartDataSet(entries: entries, label: "Orders")
        set.colors = [UIColor(Theme.accent).resolvedColor(with: chart.traitCollection)]
        set.valueTextColor = .label
        set.highlightColor = .label
        chart.xAxis.labelTextColor = .label
        chart.leftAxis.labelTextColor = .label
        chart.leftAxis.gridColor = .separator
        chart.data = BarChartData(dataSet: set)
    }
}
