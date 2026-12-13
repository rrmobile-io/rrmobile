import SwiftUI

/// Catalog section GES: gestures and input. Rows GES-01 to GES-11, GES-51 and GES-52.
///
/// Every row shows what it read from the finger in a line of its own, so a recording can be
/// compared with what the app saw.
struct GesturesSectionScreen: View {
    var body: some View {
        SectionPage(title: "Gestures and input", code: "GES") {
            Taps()
            PressAndDoubleTap()
            DrawingPad()
            Drags()
            SnappingDrag()
            PinchRotatePan()
            UIKitTouches()
            DragAndDropRow()
            FocusKeysHoverRow()
            TextLoupeRow()
            SystemGestureAreasRow()
            CombinedGesturesRow()
            HitTestingRow()
        }
    }
}

/// A filled area that takes gestures. The whole area counts, not only what is drawn in it.
struct GesturePad<Content: View>: View {
    var height: CGFloat
    @ViewBuilder var content: Content

    init(height: CGFloat = 96, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
            .fill(Theme.surfaceContainerHigh)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .overlay {
                content
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .contentShape(Rectangle())
    }
}

/// The words inside a `GesturePad`.
struct PadLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .appFont(.labelMedium)
            .foregroundStyle(Theme.onSurfaceVariant)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }
}

// MARK: - GES-01

private struct Taps: View {
    @State private var buttonTaps = 0
    @State private var viewTaps = 0
    @State private var point: CGPoint?

    var body: some View {
        Element(
            id: "GES-01",
            title: "Taps",
            note: "A Button, a tap gesture on a view that is not a button, and a tap that comes with its place."
        ) {
            Caption("Button")
            Button("Tap") {
                buttonTaps += 1
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("GES-01-button")
            Readout("button: \(buttonTaps)")

            Caption("onTapGesture")
            GesturePad(height: 64) {
                PadLabel("Tap anywhere in here")
            }
            .onTapGesture {
                viewTaps += 1
            }
            .accessibilityIdentifier("GES-01-view")
            Readout("view: \(viewTaps)")

            Caption("SpatialTapGesture: the dot goes where the finger was")
            GesturePad(height: 120) {
                if point == nil {
                    PadLabel("Tap anywhere in here")
                }
            }
            .overlay(alignment: .topLeading) {
                if let point {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 16, height: 16)
                        .offset(x: point.x - 8, y: point.y - 8)
                        .allowsHitTesting(false)
                }
            }
            // The place is read in the pad's own space, from its top left corner, in every
            // layout direction.
            .environment(\.layoutDirection, .leftToRight)
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    point = tap.location
                }
            )
            .accessibilityIdentifier("GES-01-spatial")
            Readout(point.map { "at: x \(Int($0.x)), y \(Int($0.y))" } ?? "at: nothing yet")
        }
    }
}

// MARK: - GES-02

private struct PressAndDoubleTap: View {
    @State private var pressing = false
    @State private var longPresses = 0
    @State private var doubleTaps = 0

    var body: some View {
        Element(
            id: "GES-02",
            title: "Long press, double tap",
            note: "The long press tells the view while the finger is still down, so the view can show it before the press counts."
        ) {
            Caption("onLongPressGesture, 0.6 seconds")
            GesturePad(height: 72) {
                PadLabel(pressing ? "Keep holding" : "Press and hold")
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(Theme.accent, lineWidth: pressing ? 3 : 0)
            }
            .scaleEffect(pressing ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: pressing)
            .onLongPressGesture(minimumDuration: 0.6) {
                longPresses += 1
            } onPressingChanged: { down in
                pressing = down
            }
            .accessibilityIdentifier("GES-02-long")
            Readout("finger down: \(pressing ? "yes" : "no"), long presses: \(longPresses)")

            Caption("onTapGesture(count: 2)")
            GesturePad(height: 72) {
                PadLabel("Tap twice")
            }
            .onTapGesture(count: 2) {
                doubleTaps += 1
            }
            .accessibilityIdentifier("GES-02-double")
            Readout("double taps: \(doubleTaps)")
        }
    }
}

// MARK: - GES-03

private struct DrawingPad: View {
    @State private var strokes: [[CGPoint]] = []
    @GestureState private var fingerDown = false

    var body: some View {
        Element(
            id: "GES-03",
            title: "gesture",
            note: "A DragGesture with no minimum distance, so a line starts where the finger lands. "
                + "\"Finger down\" is a GestureState: it goes back to \"no\" by itself when the gesture ends or is cancelled."
        ) {
            Canvas { context, _ in
                for stroke in strokes {
                    var path = Path()
                    path.addLines(stroke)
                    if stroke.count == 1, let point = stroke.first {
                        path.addEllipse(in: CGRect(x: point.x - 1, y: point.y - 1, width: 2, height: 2))
                    }
                    context.stroke(
                        path,
                        with: .color(Theme.accent),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                    )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .overlay {
                if strokes.isEmpty {
                    PadLabel("Draw in here")
                        .allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($fingerDown) { _, down, _ in
                        down = true
                    }
                    .onChanged { drag in
                        // A new line starts when the gesture started somewhere else than the last line did.
                        if strokes.last?.first != drag.startLocation {
                            strokes.append([drag.startLocation])
                        }
                        if drag.location != drag.startLocation {
                            strokes[strokes.count - 1].append(drag.location)
                        }
                    }
            )
            .accessibilityIdentifier("GES-03-pad")
            Readout("finger down: \(fingerDown ? "yes" : "no"), lines: \(strokes.count)")
            Button("Clear") {
                strokes = []
            }
            .buttonStyle(.bordered)
            .disabled(strokes.isEmpty)
            .accessibilityIdentifier("GES-03-clear")
        }
    }
}

// MARK: - GES-04

private struct Drags: View {
    @State private var x: CGFloat = 0
    @GestureState private var dragX: CGFloat = 0
    @State private var place = CGSize.zero
    @GestureState private var move = CGSize.zero

    private let reachX: CGFloat = 110
    private let reachY: CGFloat = 64

    var body: some View {
        Element(
            id: "GES-04",
            title: "DragGesture",
            note: "The box follows the finger while the drag lasts, and stays where it is let go. It cannot leave its area."
        ) {
            Caption("One axis: only the width of the drag is used")
            GesturePad(height: 72) {
                Swatch(side: 48)
                    .offset(x: clamp(x + dragX, reachX))
                    .gesture(
                        DragGesture()
                            .updating($dragX) { drag, state, _ in
                                state = drag.translation.width
                            }
                            .onEnded { drag in
                                x = clamp(x + drag.translation.width, reachX)
                            }
                    )
                    .accessibilityIdentifier("GES-04-one")
            }
            Readout("x: \(Int(clamp(x + dragX, reachX)))")

            Caption("Two axes")
            GesturePad(height: 200) {
                Swatch(side: 56)
                    .offset(
                        x: clamp(place.width + move.width, reachX),
                        y: clamp(place.height + move.height, reachY)
                    )
                    .gesture(
                        DragGesture()
                            .updating($move) { drag, state, _ in
                                state = drag.translation
                            }
                            .onEnded { drag in
                                place = CGSize(
                                    width: clamp(place.width + drag.translation.width, reachX),
                                    height: clamp(place.height + drag.translation.height, reachY)
                                )
                            }
                    )
                    .accessibilityIdentifier("GES-04-two")
            }
            Readout(
                "x: \(Int(clamp(place.width + move.width, reachX))), y: \(Int(clamp(place.height + move.height, reachY)))"
            )
        }
    }

    private func clamp(_ value: CGFloat, _ reach: CGFloat) -> CGFloat {
        min(max(value, -reach), reach)
    }
}

// MARK: - GES-05

private struct SnappingDrag: View {
    private let stops: [CGFloat] = [-104, 0, 104]

    @State private var stop = 1
    @State private var drag: CGFloat = 0

    var body: some View {
        Element(
            id: "GES-05",
            title: "A drag that snaps",
            note: "The box rests only on the three rings. When the finger lets go, a spring takes it to the ring nearest "
                + "to where the drag was heading, so a quick flick is enough."
        ) {
            GesturePad(height: 96) {
                ZStack {
                    ForEach(stops.indices, id: \.self) { index in
                        Circle()
                            .strokeBorder(Theme.outline, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .frame(width: 64, height: 64)
                            .offset(x: stops[index])
                    }
                    Swatch(side: 52)
                        .offset(x: min(max(stops[stop] + drag, -124), 124))
                }
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        drag = value.translation.width
                    }
                    .onEnded { value in
                        let heading = stops[stop] + value.predictedEndTranslation.width
                        let nearest = stops.indices.min { abs(stops[$0] - heading) < abs(stops[$1] - heading) } ?? stop
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                            stop = nearest
                            drag = 0
                        }
                    }
            )
            .accessibilityIdentifier("GES-05-track")
            Readout("rests on ring \(stop + 1) of \(stops.count)")
        }
    }
}

// MARK: - GES-06

private struct PinchRotatePan: View {
    @State private var scale: CGFloat = 1
    @State private var angle = Angle.zero
    @State private var offset = CGSize.zero
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var turn = Angle.zero
    @GestureState private var pan = CGSize.zero

    var body: some View {
        Element(
            id: "GES-06",
            title: "MagnifyGesture, RotateGesture",
            note: "Pinch, turn and move with two fingers, all at once: the three gestures run simultaneously. "
                + "In the simulator, hold Option for two fingers."
        ) {
            GesturePad(height: 260) {
                Swatch(side: 96)
                    .scaleEffect(limited(scale * pinch))
                    .rotationEffect(angle + turn)
                    .offset(x: offset.width + pan.width, y: offset.height + pan.height)
            }
            .gesture(
                DragGesture()
                    .updating($pan) { drag, state, _ in
                        state = drag.translation
                    }
                    .onEnded { drag in
                        offset.width += drag.translation.width
                        offset.height += drag.translation.height
                    }
                    .simultaneously(
                        with: MagnifyGesture()
                            .updating($pinch) { value, state, _ in
                                state = value.magnification
                            }
                            .onEnded { value in
                                scale = limited(scale * value.magnification)
                            }
                    )
                    .simultaneously(
                        with: RotateGesture()
                            .updating($turn) { value, state, _ in
                                state = value.rotation
                            }
                            .onEnded { value in
                                angle += value.rotation
                            }
                    )
            )
            .accessibilityIdentifier("GES-06-pad")
            Readout(
                "scale: \(String(format: "%.2f", limited(scale * pinch))), "
                    + "turned: \(Int((angle + turn).degrees.rounded())) degrees, "
                    + "moved: \(Int(offset.width + pan.width)), \(Int(offset.height + pan.height))"
            )
            Button("Put it back") {
                withAnimation(.snappy) {
                    scale = 1
                    angle = .zero
                    offset = .zero
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("GES-06-reset")
        }
    }

    private func limited(_ value: CGFloat) -> CGFloat {
        min(max(value, 0.4), 3)
    }
}

// MARK: - GES-07

private struct UIKitTouches: View {
    @State private var down = 0
    @State private var most = 0

    var body: some View {
        Element(
            id: "GES-07",
            title: "UIKit touches",
            note: "SwiftUI's own gestures stop at two fingers. For three or more, a UIView inside SwiftUI reads the touches "
                + "itself and draws a ring under each one. While a finger is on it, the view refuses the page's scroll gesture."
        ) {
            GesturePad(height: 220) {
                if down == 0 {
                    PadLabel("Put three or more fingers in here")
                }
            }
            .overlay {
                TouchSurface { count in
                    down = count
                    most = max(most, count)
                }
            }
            .accessibilityIdentifier("GES-07-pad")
            Readout("fingers down: \(down), most at once: \(most)")
        }
    }
}

private struct TouchSurface: UIViewRepresentable {
    let onChange: (Int) -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) {
        view.onChange = onChange
    }
}

/// Keeps the touches that are down, and draws a ring under each.
private final class TouchView: UIView {
    var onChange: ((Int) -> Void)?
    private var active: Set<UITouch> = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("TouchView is made in code")
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.formUnion(touches)
        changed()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.subtract(touches)
        changed()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        active.subtract(touches)
        changed()
    }

    /// UIKit asks the view a touch landed on before a gesture of a view around it begins.
    /// Saying no to pans keeps the page still while fingers move in here.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        !(gestureRecognizer is UIPanGestureRecognizer)
    }

    private func changed() {
        setNeedsDisplay()
        onChange?(active.count)
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.setLineWidth(3)
        context.setStrokeColor(tintColor.cgColor)
        context.setFillColor(tintColor.withAlphaComponent(0.2).cgColor)
        for touch in active {
            let point = touch.location(in: self)
            let ring = CGRect(x: point.x - 30, y: point.y - 30, width: 60, height: 60)
            context.fillEllipse(in: ring)
            context.strokeEllipse(in: ring)
        }
    }
}
