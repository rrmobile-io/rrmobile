import MetalKit
import SwiftUI

// MARK: - GFX-12

struct Shapes: View {
    var body: some View {
        Element(id: "GFX-12", title: "Shapes") {
            FlowLayout(spacing: 8) {
                shape("Rectangle") { Rectangle() }
                shape("RoundedRectangle, circular") { RoundedRectangle(cornerRadius: 18, style: .circular) }
                shape("RoundedRectangle, continuous") { RoundedRectangle(cornerRadius: 18, style: .continuous) }
                shape("UnevenRoundedRectangle") {
                    UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 4, bottomTrailingRadius: 24, topTrailingRadius: 4)
                }
                shape("Capsule") { Capsule() }
                shape("Circle") { Circle() }
                shape("Ellipse") { Ellipse() }
                shape("Path") {
                    Path { path in
                        path.move(to: CGPoint(x: 36, y: 2))
                        path.addLine(to: CGPoint(x: 70, y: 50))
                        path.addLine(to: CGPoint(x: 2, y: 50))
                        path.closeSubpath()
                    }
                }
                shape("A custom Shape") { StarShape(points: 5) }
                Tile("ContainerRelativeShape", width: 150) {
                    ContainerRelativeShape()
                        .fill(Theme.accent)
                        .padding(8)
                        .frame(width: 72, height: 52)
                        .background(Theme.surfaceContainerHighest)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .containerShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                if #available(iOS 26, *) {
                    Tile("ConcentricRectangle", width: 150) {
                        ConcentricRectangle()
                            .fill(Theme.accent)
                            .padding(8)
                            .frame(width: 72, height: 52)
                            .background(Theme.surfaceContainerHighest)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .containerShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                } else {
                    Tile("ConcentricRectangle needs iOS 26", width: 150) { Color.clear }
                }
                Tile("trim", width: 150) {
                    Circle()
                        .trim(from: 0.1, to: 0.75)
                        .stroke(Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 48, height: 48)
                }
                Tile("union", width: 150) {
                    Circle().offset(x: -14)
                        .union(Circle().offset(x: 14))
                        .fill(Theme.accent)
                        .frame(width: 44, height: 44)
                }
                Tile("subtracting", width: 150) {
                    Circle()
                        .subtracting(Circle().offset(x: 16, y: -10))
                        .fill(Theme.accent)
                        .frame(width: 48, height: 48)
                }
            }
        }
    }

    private func shape(_ name: String, _ shape: () -> some Shape) -> some View {
        Tile(name, width: 150) {
            shape()
                .fill(Theme.accent)
                .frame(width: 72, height: 52)
        }
    }
}

/// A star, as an example of a shape the app describes with a path of its own.
private struct StarShape: Shape {
    let points: Int

    nonisolated func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.45
        var path = Path()
        for step in 0..<(points * 2) {
            let radius = step.isMultiple(of: 2) ? outer : inner
            let angle = Double(step) * .pi / Double(points) - .pi / 2
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - GFX-13

struct MetalRow: View {
    @State private var running = true

    var body: some View {
        Element(
            id: "GFX-13",
            title: "A Metal view",
            note: "An MTKView is one UIKit view. What is inside it is drawn by the graphics chip, 30 times a second."
        ) {
            if TriangleRenderer.isSupported {
                MetalView(running: running)
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                    .accessibilityIdentifier("GFX-13-view")
                Toggle("Running", isOn: $running)
                    .accessibilityIdentifier("GFX-13-running")
            } else {
                Label("This device has no Metal.", systemImage: "exclamationmark.triangle")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
    }
}

private struct MetalView: UIViewRepresentable {
    let running: Bool

    func makeCoordinator() -> TriangleRenderer {
        TriangleRenderer()
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.device)
        view.clearColor = MTLClearColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 30
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        view.isPaused = !running
    }
}

/// Draws one turning triangle. Metal compiles the two shaders below when the view is made,
/// so the app's build needs no Metal compiler.
private final class TriangleRenderer: NSObject, MTKViewDelegate {
    static var isSupported: Bool { MTLCreateSystemDefaultDevice() != nil }

    private static let shaders = """
    #include <metal_stdlib>
    using namespace metal;

    struct TriangleVertex {
        float4 position [[position]];
        float4 color;
    };

    // One color per corner; the app sends the angle and the view's width over its height.
    vertex TriangleVertex triangleVertex(uint vertexID [[vertex_id]], constant float2 &parameters [[buffer(0)]]) {
        float angle = parameters.x + float(vertexID) * 2.0943951;
        float aspect = max(parameters.y, 0.01);
        float3 colors[3] = { float3(1.0, 0.29, 0.12), float3(0.12, 0.62, 0.9), float3(0.98, 0.8, 0.2) };
        TriangleVertex out;
        out.position = float4(cos(angle) * 0.8 / aspect, sin(angle) * 0.8, 0.0, 1.0);
        out.color = float4(colors[vertexID % 3], 1.0);
        return out;
    }

    fragment float4 triangleFragment(TriangleVertex in [[stage_in]]) {
        return in.color;
    }
    """

    let device: MTLDevice?
    private let queue: MTLCommandQueue?
    private let pipeline: MTLRenderPipelineState?
    private var angle: Float = 0

    override init() {
        let device = MTLCreateSystemDefaultDevice()
        self.device = device
        queue = device?.makeCommandQueue()
        let library = try? device?.makeLibrary(source: Self.shaders, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library?.makeFunction(name: "triangleVertex")
        descriptor.fragmentFunction = library?.makeFunction(name: "triangleFragment")
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        pipeline = try? device?.makeRenderPipelineState(descriptor: descriptor)
        super.init()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let pipeline,
              let drawable = view.currentDrawable,
              let pass = view.currentRenderPassDescriptor,
              let buffer = queue?.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else {
            return
        }
        angle += 0.02
        let size = view.drawableSize
        var parameters = SIMD2<Float>(angle, size.height > 0 ? Float(size.width / size.height) : 1)
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&parameters, length: MemoryLayout<SIMD2<Float>>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}

// MARK: - GFX-51

struct Timelines: View {
    @State private var paused = false

    var body: some View {
        Element(id: "GFX-51", title: "TimelineView", note: "The view is drawn again when its schedule says so, with no state changing in the app.") {
            Caption("A schedule of one second: a clock")
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                Text(timeline.date, format: .dateTime.hour().minute().second())
                    .font(.system(.title2, design: .monospaced, weight: .semibold))
                    .foregroundStyle(Theme.onSurface)
            }
            .accessibilityIdentifier("GFX-51-clock")
            Caption("The animation schedule, driving a Canvas on every frame")
            TimelineView(.animation(minimumInterval: nil, paused: paused)) { timeline in
                WaveCanvas(time: timeline.date.timeIntervalSinceReferenceDate)
            }
            .frame(height: 80)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityIdentifier("GFX-51-wave")
            Toggle("Paused", isOn: $paused)
                .accessibilityIdentifier("GFX-51-paused")
        }
    }
}

/// A sine wave and a dot riding it. All of it is drawn again for every new time.
private struct WaveCanvas: View {
    let time: TimeInterval

    var body: some View {
        Canvas { context, size in
            var wave = Path()
            var x: CGFloat = 0
            wave.move(to: CGPoint(x: 0, y: Self.height(at: 0, time: time, in: size)))
            while x <= size.width {
                wave.addLine(to: CGPoint(x: x, y: Self.height(at: x, time: time, in: size)))
                x += 2
            }
            context.stroke(wave, with: .color(Theme.accent), lineWidth: 3)
            let middle: CGFloat = size.width / 2
            let y: CGFloat = Self.height(at: middle, time: time, in: size)
            let dot = CGRect(x: middle - 7, y: y - 7, width: 14, height: 14)
            context.fill(Path(ellipseIn: dot), with: .color(Theme.onSurface))
        }
    }

    private nonisolated static func height(at x: CGFloat, time: TimeInterval, in size: CGSize) -> CGFloat {
        let swing: CGFloat = size.height / 2 - 12
        let phase: Double = Double(x) / 28 + time * 2
        return size.height / 2 + CGFloat(sin(phase)) * swing
    }
}

// MARK: - GFX-52

struct ShaderEffects: View {
    @State private var amount = 6.0

    var body: some View {
        Element(
            id: "GFX-52",
            title: "Shader effects",
            note: "A Metal shader of the app's own changes the pixels of a SwiftUI view after the view is drawn."
        ) {
            if CatalogShaders.areBuilt {
                Slider(value: $amount, in: 0...14)
                    .accessibilityIdentifier("GFX-52-amount")
                Readout("amount: \(Int(amount))")
                Caption("No effect")
                card
                Caption("colorEffect: stripes")
                card.colorEffect(ShaderLibrary.catalogStripes(.float(amount + 2), .color(.white)))
                    .accessibilityIdentifier("GFX-52-color")
                Caption("distortionEffect: a wave")
                card.distortionEffect(
                    ShaderLibrary.catalogWave(.float(amount / 2), .float(60)),
                    maxSampleOffset: CGSize(width: 0, height: 8)
                )
                .accessibilityIdentifier("GFX-52-distortion")
                Caption("layerEffect: large pixels")
                card.layerEffect(
                    ShaderLibrary.catalogPixellate(.float(amount)),
                    maxSampleOffset: CGSize(width: 14, height: 14)
                )
                .accessibilityIdentifier("GFX-52-layer")
            } else {
                Label(
                    "The shaders are not in this build: CatalogShaders.metal was left out of the app target. Xcode compiles it with its Metal Toolchain.",
                    systemImage: "exclamationmark.triangle"
                )
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
                .accessibilityIdentifier("GFX-52-missing")
            }
        }
    }

    private var card: some View {
        HStack(spacing: 12) {
            Swatch(side: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("Rain jacket")
                    .appFont(.titleSmall)
                    .foregroundStyle(Theme.onSurface)
                Text("Waterproof, with taped seams")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.surfaceContainer, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}

/// Says whether the app was built with the shaders of CatalogShaders.metal.
private enum CatalogShaders {
    static let areBuilt: Bool = {
        let names = MTLCreateSystemDefaultDevice()?.makeDefaultLibrary()?.functionNames ?? []
        return names.contains("catalogStripes")
    }()
}

// MARK: - GFX-53

struct Colors: View {
    private let system: [(String, Color)] = [
        ("red", .red), ("orange", .orange), ("yellow", .yellow), ("green", .green), ("mint", .mint),
        ("teal", .teal), ("cyan", .cyan), ("blue", .blue), ("indigo", .indigo), ("purple", .purple),
        ("pink", .pink), ("brown", .brown), ("gray", .gray),
    ]

    var body: some View {
        Element(id: "GFX-53", title: "Colors") {
            Caption("System colors. Each has a light and a dark value")
            FlowLayout(spacing: 6) {
                ForEach(system, id: \.0) { color in
                    dot(color.0, color.1)
                }
            }
            Caption("A color from the asset catalog, with a dark value of its own")
            dot("CatalogBrand", Color("CatalogBrand"))
            Caption("The same red in sRGB and in Display P3. They differ only on a wide-color screen")
            HStack(spacing: 6) {
                dot("sRGB", Color(.sRGB, red: 1, green: 0, blue: 0))
                dot("displayP3", Color(.displayP3, red: 1, green: 0, blue: 0))
            }
            Caption("Color.mix: blue mixed with red by 0, 0.25, 0.5, 0.75 and 1")
            if #available(iOS 18, *) {
                HStack(spacing: 0) {
                    ForEach([0, 0.25, 0.5, 0.75, 1], id: \.self) { fraction in
                        Color.blue.mix(with: .red, by: fraction)
                            .frame(height: 32)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
                .accessibilityIdentifier("GFX-53-mix")
            } else {
                NeedsNewerSystem(version: "18")
            }
            Caption("Hierarchical styles: one color at four strengths, set once on the container")
            HStack(spacing: 16) {
                level("primary", .primary)
                level("secondary", .secondary)
                level("tertiary", .tertiary)
                level("quaternary", .quaternary)
            }
            .foregroundStyle(Theme.accent)
            .accessibilityIdentifier("GFX-53-levels")
        }
    }

    private func dot(_ name: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 32, height: 32)
            Text(name)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .frame(minWidth: 48)
    }

    private func level(_ name: String, _ style: HierarchicalShapeStyle) -> some View {
        VStack(spacing: 4) {
            Image(systemName: "bag.fill")
                .font(.system(size: 24))
            Text(name)
                .appFont(.labelSmall)
        }
        .foregroundStyle(style)
    }
}
