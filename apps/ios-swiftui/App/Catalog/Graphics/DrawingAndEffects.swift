import SwiftUI

// MARK: - GFX-06

struct SymbolEffects: View {
    @State private var taps = 0
    @State private var running = false
    @State private var muted = false

    var body: some View {
        Element(id: "GFX-06", title: "Symbol effects", note: "The symbol's own layers move. The view's frame does not change.") {
            Caption("One-shot effects, played each time the count changes")
            HStack(spacing: 24) {
                effect("bounce") {
                    Image(systemName: "bell.fill").symbolEffect(.bounce, value: taps)
                }
                if #available(iOS 18, *) {
                    effect("wiggle") {
                        Image(systemName: "bell.badge.fill").symbolEffect(.wiggle, value: taps)
                    }
                    effect("rotate") {
                        Image(systemName: "arrow.trianglehead.2.clockwise").symbolEffect(.rotate, value: taps)
                    }
                }
                Button("Play") {
                    taps += 1
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("GFX-06-play")
            }
            Caption("Effects that repeat for as long as they are active")
            Toggle("Active", isOn: $running)
                .accessibilityIdentifier("GFX-06-active")
            HStack(spacing: 24) {
                effect("pulse") {
                    Image(systemName: "dot.radiowaves.left.and.right").symbolEffect(.pulse, isActive: running)
                }
                effect("variableColor") {
                    Image(systemName: "wifi").symbolEffect(.variableColor.iterative, isActive: running)
                }
                if #available(iOS 18, *) {
                    effect("breathe") {
                        Image(systemName: "heart.fill").symbolEffect(.breathe, isActive: running)
                    }
                    effect("rotate") {
                        Image(systemName: "gearshape.fill").symbolEffect(.rotate, isActive: running)
                    }
                }
            }
            if #unavailable(iOS 18) {
                NeedsNewerSystem(version: "18")
            }
            Caption("contentTransition(.symbolEffect(.replace)): one symbol turns into another")
            Button {
                muted.toggle()
            } label: {
                Label(muted ? "Muted" : "Sound on", systemImage: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("GFX-06-replace")
        }
    }

    private func effect(_ name: String, @ViewBuilder symbol: () -> some View) -> some View {
        VStack(spacing: 6) {
            symbol()
                .font(.system(size: 28))
                .foregroundStyle(Theme.onSurface)
                .frame(height: 36)
            Text(name)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
    }
}

// MARK: - GFX-07

struct Canvases: View {
    private static let sales: [Double] = [12, 18, 9, 22, 27, 16, 31]
    private static let days = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        Element(
            id: "GFX-07",
            title: "Canvas",
            note: "A Canvas is one view. The lines, the bars and even the text inside it are drawn, and are not views."
        ) {
            Caption("Lines, an arc, a filled path and a text")
            Canvas { context, size in
                var grid = Path()
                for x in stride(from: 0, through: size.width, by: 24) {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                }
                context.stroke(grid, with: .color(Theme.outline.opacity(0.35)), lineWidth: 0.5)

                var zigzag = Path()
                zigzag.move(to: CGPoint(x: 12, y: 84))
                for step in 1...6 {
                    zigzag.addLine(to: CGPoint(x: 12 + Double(step) * 18, y: step.isMultiple(of: 2) ? 84 : 52))
                }
                context.stroke(zigzag, with: .color(Theme.onSurface), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                var arc = Path()
                arc.addArc(center: CGPoint(x: 176, y: 62), radius: 34, startAngle: .degrees(180), endAngle: .degrees(350), clockwise: false)
                context.stroke(arc, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 8, lineCap: .round))

                var drop = Path()
                drop.move(to: CGPoint(x: 262, y: 24))
                drop.addCurve(to: CGPoint(x: 262, y: 96), control1: CGPoint(x: 310, y: 60), control2: CGPoint(x: 292, y: 96))
                drop.addCurve(to: CGPoint(x: 262, y: 24), control1: CGPoint(x: 232, y: 96), control2: CGPoint(x: 214, y: 60))
                context.fill(drop, with: .linearGradient(
                    Gradient(colors: [.blue, .purple]),
                    startPoint: CGPoint(x: 262, y: 24),
                    endPoint: CGPoint(x: 262, y: 96)
                ))

                let label = context.resolve(Text("Drawn text").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.onSurface))
                context.draw(label, at: CGPoint(x: 12, y: 16), anchor: .leading)
            }
            .frame(height: 110)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityIdentifier("GFX-07-canvas")

            Caption("A small chart: sales of one week")
            Canvas { context, size in
                let top = Self.sales.max() ?? 1
                let slot = size.width / Double(Self.sales.count)
                let floor = size.height - 20
                var line = Path()
                for (index, value) in Self.sales.enumerated() {
                    let height = (floor - 12) * value / top
                    let middle = slot * (Double(index) + 0.5)
                    let bar = CGRect(x: middle - slot * 0.3, y: floor - height, width: slot * 0.6, height: height)
                    context.fill(Path(roundedRect: bar, cornerRadius: 4), with: .color(Theme.accentContainer))
                    let point = CGPoint(x: middle, y: floor - height)
                    if index == 0 {
                        line.move(to: point)
                    } else {
                        line.addLine(to: point)
                    }
                    context.fill(Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)), with: .color(Theme.accent))
                    let day = context.resolve(Text(Self.days[index]).font(.system(size: 11)).foregroundStyle(Theme.onSurfaceVariant))
                    context.draw(day, at: CGPoint(x: middle, y: size.height - 8))
                }
                context.stroke(line, with: .color(Theme.accent), lineWidth: 2)
            }
            .frame(height: 130)
            .accessibilityLabel("Sales of one week, highest on Sunday")
            .accessibilityIdentifier("GFX-07-chart")
        }
    }
}

// MARK: - GFX-08

struct DrawModifiers: View {
    var body: some View {
        Element(id: "GFX-08", title: "Draw modifiers", note: "Every tile is the first picture with one modifier.") {
            FlowLayout(spacing: 4) {
                Tile("no modifier") { Swatch() }
                Tile("opacity 0.4") { Swatch().opacity(0.4) }
                Tile("blur 3") { Swatch().blur(radius: 3) }
                Tile("clipShape") { Swatch().clipShape(Circle()) }
                Tile("clipped") {
                    Swatch(side: 80)
                        .frame(width: 56, height: 40)
                        .clipped()
                        .outlined()
                }
                Tile("mask") {
                    Swatch().mask {
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                    }
                }
                Tile("shadow") { Swatch(side: 48).shadow(color: .black.opacity(0.35), radius: 6, y: 4) }
                Tile("drop shadow style") {
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .fill(Theme.accent.shadow(.drop(color: .black.opacity(0.4), radius: 5, y: 4)))
                        .frame(width: 48, height: 48)
                }
                Tile("inner shadow style") {
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .fill(Theme.accent.shadow(.inner(color: .black.opacity(0.6), radius: 6, y: 3)))
                        .frame(width: 48, height: 48)
                }
                Tile("rotationEffect") { Swatch(side: 44).rotationEffect(.degrees(20)) }
                Tile("scaleEffect") { Swatch().scaleEffect(x: 1.3, y: 0.6) }
                Tile("brightness") { Swatch().brightness(0.3) }
                Tile("contrast") { Swatch().contrast(2) }
                Tile("saturation") { Swatch().saturation(0.2) }
                Tile("grayscale") { Swatch().grayscale(1) }
                Tile("hueRotation") { Swatch().hueRotation(.degrees(120)) }
                Tile("colorInvert") { Swatch().colorInvert() }
                Tile("colorMultiply") { Swatch().colorMultiply(.yellow) }
            }
        }
    }
}

// MARK: - GFX-09

struct TransformsAndLayers: View {
    var body: some View {
        Element(id: "GFX-09", title: "Transforms and layers") {
            Caption("Transforms: the view is drawn somewhere else, and layout still sees the old frame")
            FlowLayout(spacing: 4) {
                Tile("rotation3DEffect", width: 104) {
                    Swatch().rotation3DEffect(.degrees(50), axis: (x: 0, y: 1, z: 0), perspective: 0.7)
                }
                Tile("transformEffect", width: 104) {
                    Swatch().transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.4, d: 1, tx: 12, ty: 0))
                }
                Tile("projectionEffect", width: 104) {
                    Swatch().projectionEffect(Self.tilt)
                }
            }
            Caption("blendMode: an orange circle over a blue one")
            FlowLayout(spacing: 4) {
                blend("normal", .normal)
                blend("multiply", .multiply)
                blend("screen", .screen)
                blend("difference", .difference)
            }
            Caption("compositingGroup: two boxes at opacity 0.5. Without it each box fades by itself; with it they fade as one picture")
            HStack(spacing: 24) {
                Tile("without", width: 104) {
                    overlapping.opacity(0.5)
                }
                Tile("with", width: 104) {
                    overlapping.compositingGroup().opacity(0.5)
                }
            }
            Caption("drawingGroup: 120 circles drawn off screen into one picture")
            ZStack {
                ForEach(0..<120, id: \.self) { index in
                    Circle()
                        .fill(Color(hue: Double(index) / 120, saturation: 0.8, brightness: 0.95).opacity(0.5))
                        .frame(width: 28, height: 28)
                        .offset(x: cos(Double(index) * 0.42) * Double(index), y: sin(Double(index) * 0.42) * 26)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 84)
            .drawingGroup()
            .accessibilityIdentifier("GFX-09-group")
        }
    }

    /// A tilt backwards around the horizontal axis, with perspective.
    private static let tilt: ProjectionTransform = {
        var transform = CATransform3DIdentity
        transform.m34 = -1 / 160
        transform = CATransform3DTranslate(transform, 28, 28, 0)
        transform = CATransform3DRotate(transform, .pi / 3.5, 1, 0, 0)
        transform = CATransform3DTranslate(transform, -28, -28, 0)
        return ProjectionTransform(transform)
    }()

    private func blend(_ name: String, _ mode: BlendMode) -> some View {
        Tile(name) {
            ZStack {
                Circle().fill(.blue).frame(width: 40, height: 40).offset(x: -10)
                Circle().fill(.orange).frame(width: 40, height: 40).offset(x: 10)
                    .blendMode(mode)
            }
        }
    }

    private var overlapping: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(Theme.primary).frame(width: 44, height: 44).offset(x: -12, y: -6)
            RoundedRectangle(cornerRadius: 6).fill(Theme.accent).frame(width: 44, height: 44).offset(x: 12, y: 6)
        }
    }
}

// MARK: - GFX-10

struct Backgrounds: View {
    private let colors: [Color] = [Theme.accent, .purple, .blue]

    var body: some View {
        Element(id: "GFX-10", title: "Backgrounds") {
            FlowLayout(spacing: 4) {
                fill("Color", Theme.accent)
                fill("LinearGradient", LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                fill("RadialGradient", RadialGradient(colors: colors, center: .center, startRadius: 2, endRadius: 48))
                fill("AngularGradient", AngularGradient(colors: colors + [Theme.accent], center: .center))
                fill("EllipticalGradient", EllipticalGradient(colors: colors))
                fill("Color.gradient", Color.blue.gradient)
                if #available(iOS 18, *) {
                    fill("MeshGradient", MeshGradient(
                        width: 3,
                        height: 3,
                        points: [
                            [0, 0], [0.5, 0], [1, 0],
                            [0, 0.5], [0.7, 0.4], [1, 0.5],
                            [0, 1], [0.5, 1], [1, 1],
                        ],
                        colors: [
                            .red, .orange, .yellow,
                            .purple, .white, .green,
                            .blue, .indigo, .teal,
                        ]
                    ))
                } else {
                    Tile("MeshGradient needs iOS 18") { Color.clear }
                }
            }
            Caption("A background in a shape, behind a text")
            HStack(spacing: 12) {
                Text("New season")
                    .appFont(.labelLarge)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing), in: Capsule())
                Text("Sale")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onAccent)
                    .padding(18)
                    .background(Theme.accent, in: Circle())
                Text("Final few")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onSurface)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Theme.surfaceContainerHighest, in: UnevenRoundedRectangle(topLeadingRadius: 16, bottomTrailingRadius: 16))
            }
        }
    }

    private func fill(_ name: String, _ style: some ShapeStyle) -> some View {
        Tile(name, width: 100) {
            RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                .fill(style)
        }
    }
}

// MARK: - GFX-11

struct Borders: View {
    var body: some View {
        Element(id: "GFX-11", title: "Borders") {
            FlowLayout(spacing: 4) {
                Tile("border", width: 100) {
                    Color.clear.frame(width: 72, height: 48).border(Theme.onSurface, width: 2)
                }
                Tile("strokeBorder", width: 100) {
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .strokeBorder(Theme.accent, lineWidth: 4)
                        .frame(width: 72, height: 48)
                }
                Tile("dashed stroke", width: 100) {
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .stroke(Theme.onSurface, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 5]))
                        .frame(width: 72, height: 48)
                }
                Tile("gradient stroke", width: 100) {
                    Circle()
                        .strokeBorder(AngularGradient(colors: [.blue, .purple, Theme.accent, .blue], center: .center), lineWidth: 6)
                        .frame(width: 56, height: 56)
                }
            }
            Caption("stroke is drawn half outside the shape, strokeBorder inside it. The dashed line is the frame of each")
            HStack(spacing: 32) {
                Circle().stroke(Theme.accent.opacity(0.7), lineWidth: 10)
                    .frame(width: 52, height: 52).outlined()
                Circle().strokeBorder(Theme.accent.opacity(0.7), lineWidth: 10)
                    .frame(width: 52, height: 52).outlined()
            }
            .padding(.vertical, 8)
            .padding(.leading, 8)
            Caption("A border in a shape, around a text")
            Text("Free returns")
                .appFont(.labelLarge)
                .foregroundStyle(Theme.onSurface)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .overlay {
                    Capsule().strokeBorder(Theme.onSurface, lineWidth: 1.5)
                }
        }
    }
}
