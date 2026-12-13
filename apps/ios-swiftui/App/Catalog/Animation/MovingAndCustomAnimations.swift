import SwiftUI

// MARK: - ANI-06

struct SelfRunning: View {
    @State private var running = true

    var body: some View {
        Element(
            id: "ANI-06",
            title: "Animations that run by themselves",
            note: "Nobody taps anything, and no state of the app changes while these run."
        ) {
            Toggle("Running", isOn: $running)
                .accessibilityIdentifier("ANI-06-running")
            if running {
                HStack(alignment: .bottom, spacing: 12) {
                    Tile("PhaseAnimator", width: 100) {
                        PhaseAnimator([0, 1, 2]) { phase in
                            Image(systemName: "bell.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(phase == 1 ? Theme.accent : Theme.onSurface)
                                .rotationEffect(.degrees(phase == 1 ? -20 : (phase == 2 ? 20 : 0)))
                                .scaleEffect(phase == 0 ? 1 : 1.25)
                        } animation: { _ in
                            .easeInOut(duration: 0.5)
                        }
                    }
                    Tile("KeyframeAnimator", width: 100) {
                        KeyframeAnimator(initialValue: BallValues(), repeating: true) { values in
                            Circle()
                                .fill(Theme.accent)
                                .frame(width: 22, height: 22)
                                .scaleEffect(x: 2 - values.squash, y: values.squash, anchor: .bottom)
                                .offset(y: values.lift)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        } keyframes: { _ in
                            KeyframeTrack(\.lift) {
                                CubicKeyframe(-40, duration: 0.35)
                                CubicKeyframe(0, duration: 0.35)
                                LinearKeyframe(0, duration: 0.3)
                            }
                            KeyframeTrack(\.squash) {
                                LinearKeyframe(1, duration: 0.7)
                                LinearKeyframe(0.6, duration: 0.1)
                                SpringKeyframe(1, duration: 0.2)
                            }
                        }
                    }
                    Tile("repeatForever", width: 100) {
                        PulsingDot()
                    }
                }
                .accessibilityIdentifier("ANI-06-samples")
            }
        }
    }
}

private nonisolated struct BallValues {
    var lift = 0.0
    var squash = 1.0
}

private struct PulsingDot: View {
    @State private var large = false

    var body: some View {
        Circle()
            .fill(Theme.accent)
            .frame(width: 22, height: 22)
            .scaleEffect(large ? 1.6 : 0.8)
            .opacity(large ? 0.35 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    large = true
                }
            }
    }
}

// MARK: - ANI-07

struct MatchedGeometry: View {
    @Namespace private var space
    @State private var selected: Int?

    private let numbers = [3, 7, 12, 18]

    var body: some View {
        Element(
            id: "ANI-07",
            title: "matchedGeometryEffect",
            note: "Tap a picture. The small one and the large one are two views; the effect moves one frame into the other."
        ) {
            ZStack(alignment: .topLeading) {
                if let selected {
                    Button {
                        withAnimation(.spring(duration: 0.5, bounce: 0.2)) {
                            self.selected = nil
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            ShopImage(url: DemoImages.product(selected))
                                .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                                .matchedGeometryEffect(id: selected, in: space)
                                .frame(height: 150)
                            Text(ShopData.products[selected - 1].name)
                                .appFont(.titleSmall)
                                .foregroundStyle(Theme.onSurface)
                                .transition(.opacity)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("ANI-07-detail")
                } else {
                    HStack(spacing: 8) {
                        ForEach(numbers, id: \.self) { number in
                            Button {
                                withAnimation(.spring(duration: 0.5, bounce: 0.2)) {
                                    selected = number
                                }
                            } label: {
                                ShopImage(url: DemoImages.product(number))
                                    .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                                    .matchedGeometryEffect(id: number, in: space)
                                    .frame(width: 64, height: 64)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("ANI-07-item-\(number)")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: 190, alignment: .top)
            Caption("matchedTransitionSource: a cover that zooms out of the picture and back into it")
            if #available(iOS 18, *) {
                ZoomSample()
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

@available(iOS 18, *)
private struct ZoomSample: View {
    @Namespace private var space
    @State private var shown = false

    var body: some View {
        Button {
            shown = true
        } label: {
            ShopImage(url: DemoImages.product(21))
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: "product", in: space)
        .accessibilityIdentifier("ANI-07-zoom")
        .fullScreenCover(isPresented: $shown) {
            ZoomedProduct()
                .navigationTransition(.zoom(sourceID: "product", in: space))
                .presentedInCatalog()
        }
    }
}

private struct ZoomedProduct: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            ShopImage(url: DemoImages.product(21))
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            Text(ShopData.products[20].name)
                .appFont(.headlineSmall)
                .foregroundStyle(Theme.onSurface)
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("ANI-07-zoom-close")
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .accessibilityIdentifier("ANI-07-zoom-screen")
        .screenName("catalog/ANI/ANI-07-zoom")
    }
}

// MARK: - ANI-09

struct GestureDriven: View {
    @State private var offset = CGSize.zero
    @State private var releases = 0

    var body: some View {
        Element(
            id: "ANI-09",
            title: "Gesture-driven animation",
            note: "Drag the card sideways and let go. It follows the finger, then a spring brings it back."
        ) {
            HStack(spacing: 12) {
                Image(systemName: "hand.draw")
                    .font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Drag me")
                        .appFont(.titleSmall)
                    Text("Linen shirt, size M")
                        .appFont(.bodySmall)
                }
            }
            .foregroundStyle(Theme.onAccentContainer)
            .padding(16)
            .background(Theme.accentContainer, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .rotationEffect(.degrees(Double(offset.width) / 14))
            .offset(offset)
            .gesture(
                DragGesture()
                    .onChanged { drag in
                        offset = drag.translation
                    }
                    .onEnded { _ in
                        releases += 1
                        withAnimation(.spring(duration: 0.6, bounce: 0.55)) {
                            offset = .zero
                        }
                    }
            )
            .frame(maxWidth: .infinity)
            .frame(height: 110)
            .accessibilityIdentifier("ANI-09-card")
            Readout("offset: \(Int(offset.width)), \(Int(offset.height)) · let go: \(releases)")
        }
    }
}

// MARK: - ANI-10

struct AnimationsOff: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var moved = false
    @State private var pair = false

    var body: some View {
        Element(id: "ANI-10", title: "Animations turned off") {
            Caption("Reduce Motion, read from the environment. When it is on, the app moves this dot with no animation")
            Readout("Reduce Motion: \(reduceMotion ? "on" : "off")")
            lane {
                dot.frame(maxWidth: .infinity, alignment: moved ? .trailing : .leading)
            }
            Button("Move") {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.6)) {
                    moved.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-10-move")

            Caption("A Transaction: this dot has animation(_:value:). The second button's transaction disables it, and the dot jumps")
            lane {
                dot.frame(maxWidth: .infinity, alignment: pair ? .trailing : .leading)
                    .animation(.spring(duration: 0.7, bounce: 0.4), value: pair)
            }
            Caption("This dot removes the animation from every transaction that reaches it, so it always jumps")
            lane {
                dot.frame(maxWidth: .infinity, alignment: pair ? .trailing : .leading)
                    .animation(.spring(duration: 0.7, bounce: 0.4), value: pair)
                    .transaction { transaction in
                        transaction.animation = nil
                    }
            }
            FlowLayout(spacing: 8) {
                Button("Move, animated") {
                    pair.toggle()
                }
                .accessibilityIdentifier("ANI-10-animated")
                Button("Move, animations disabled") {
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        pair.toggle()
                    }
                }
                .accessibilityIdentifier("ANI-10-disabled")
            }
            .buttonStyle(.bordered)
        }
    }

    private var dot: some View {
        Circle()
            .fill(Theme.accent)
            .frame(width: 22, height: 22)
    }

    private func lane(@ViewBuilder _ content: () -> some View) -> some View {
        ZStack {
            content()
        }
        .padding(4)
        .frame(height: 30)
        .background(Theme.surfaceContainerLow, in: Capsule())
    }
}

// MARK: - ANI-51

struct AppMadeAnimations: View {
    @State private var full = false
    @State private var shown = true
    @State private var stepped = false
    @State private var overshot = false

    var body: some View {
        Element(
            id: "ANI-51",
            title: "Animations the app makes",
            note: "SwiftUI knows how to animate a frame or a color. For anything else the app says what lies between two values."
        ) {
            Caption("Animatable with animatableData: a wedge and a price that count through every value in between")
            HStack(spacing: 20) {
                Wedge(fraction: full ? 0.85 : 0.2)
                    .fill(Theme.accent)
                    .frame(width: 64, height: 64)
                    .background(Theme.surfaceContainerHighest, in: Circle())
                CountingPrice(cents: full ? 12950 : 1999)
                if #available(iOS 26, *) {
                    VStack(spacing: 4) {
                        MacroPercent(fraction: full ? 0.85 : 0.2)
                        Text("@Animatable")
                            .appFont(.labelSmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
                }
            }
            .accessibilityIdentifier("ANI-51-animatable")
            if #unavailable(iOS 26) {
                NeedsNewerSystem(version: "26")
            }
            Button("Animate the values") {
                withAnimation(.easeInOut(duration: 1.2)) {
                    full.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-51-values")

            Caption("A custom Transition: the box turns, shrinks and blurs as it goes")
            HStack(spacing: 16) {
                ZStack {
                    if shown {
                        Swatch(side: 52)
                            .transition(Twirl())
                    }
                }
                .frame(width: 64, height: 64)
                Button(shown ? "Hide" : "Show") {
                    withAnimation(.easeInOut(duration: 0.7)) {
                        shown.toggle()
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("ANI-51-transition")
            }

            Caption("A custom curve: a UnitCurve that goes past its end and comes back")
            track(moved: overshot)
            Button("Move with the curve") {
                withAnimation(.timingCurve(Self.overshoot, duration: 0.9)) {
                    overshot.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-51-curve")

            Caption("A CustomAnimation: the dot gets there in five jumps")
            track(moved: stepped)
            Button("Move in steps") {
                withAnimation(Animation(SteppedAnimation(duration: 1.5, steps: 5))) {
                    stepped.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-51-steps")
        }
    }

    private static let overshoot = UnitCurve.bezier(
        startControlPoint: UnitPoint(x: 0.3, y: -0.3),
        endControlPoint: UnitPoint(x: 0.5, y: 1.6)
    )

    private func track(moved: Bool) -> some View {
        Circle()
            .fill(Theme.accent)
            .frame(width: 22, height: 22)
            .frame(maxWidth: .infinity, alignment: moved ? .trailing : .leading)
            .padding(.horizontal, 40)
            .padding(.vertical, 4)
            .background(Theme.surfaceContainerLow, in: Capsule())
    }
}

/// A slice of a circle. SwiftUI animates `fraction` through `animatableData`.
private struct Wedge: Shape {
    var fraction: Double

    nonisolated var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    nonisolated func path(in rect: CGRect) -> Path {
        wedgePath(in: rect, fraction: fraction)
    }
}

/// A percentage that counts, with `animatableData` written by the macro.
@available(iOS 26, *)
@Animatable
private struct MacroPercent: View {
    var fraction: Double

    var body: some View {
        Text(fraction.formatted(.percent.precision(.fractionLength(0))))
            .font(.system(.title2, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(Color.blue)
            .frame(width: 64, height: 64)
    }
}

private nonisolated func wedgePath(in rect: CGRect, fraction: Double) -> Path {
    let center = CGPoint(x: rect.midX, y: rect.midY)
    var path = Path()
    path.move(to: center)
    path.addArc(
        center: center,
        radius: min(rect.width, rect.height) / 2,
        startAngle: .degrees(-90),
        endAngle: .degrees(-90 + 360 * fraction),
        clockwise: false
    )
    path.closeSubpath()
    return path
}

/// A text that shows every price between the old one and the new one.
private struct CountingPrice: View, Animatable {
    var cents: Double

    nonisolated var animatableData: Double {
        get { cents }
        set { cents = newValue }
    }

    var body: some View {
        Text((cents / 100).formatted(.currency(code: "USD")))
            .font(.system(.title2, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(Theme.onSurface)
            .lineLimit(1)
            .fixedSize()
            .frame(width: 124, alignment: .leading)
    }
}

private struct Twirl: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .rotationEffect(.degrees(phase.isIdentity ? 0 : (phase == .willAppear ? -180 : 180)))
            .scaleEffect(phase.isIdentity ? 1 : 0.2)
            .blur(radius: phase.isIdentity ? 0 : 6)
            .opacity(phase.isIdentity ? 1 : 0)
    }
}

/// Reaches the new value in a number of equal jumps.
private nonisolated struct SteppedAnimation: CustomAnimation {
    let duration: TimeInterval
    let steps: Int

    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
        guard time < duration else { return nil }
        let done = (time / duration * Double(steps)).rounded(.down) / Double(steps)
        return value.scaled(by: done)
    }
}
