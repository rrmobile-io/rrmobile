import PDFKit
import PencilKit
import PhotosUI
import RealityKit
import SafariServices
import SceneKit
import SpriteKit
import SwiftUI

// Rows PLC-51 to PLC-53 of the section "Content with no structure".

// MARK: - PLC-51

struct OtherProcessRow: View {
    @State private var picked: [PhotosPickerItem] = []
    @State private var safariShown = false

    var body: some View {
        Element(
            id: "PLC-51",
            title: "Views another process draws",
            note: "These two are on the app's screen, and the app cannot look inside them: the system draws them in a "
                + "process of its own, so that the app sees no photo and no browsing data it was not given."
        ) {
            Caption("PhotosPicker, inline: the photo library inside the app's own screen")
            PhotosPicker(selection: $picked, maxSelectionCount: 3, selectionBehavior: .continuous, matching: .images) {
                Text("Photos")
            }
            .photosPickerStyle(.inline)
            .photosPickerDisabledCapabilities([.search, .collectionNavigation, .stagingArea])
            .photosPickerAccessoryVisibility(.hidden, edges: .all)
            .contentFrame(height: 252)
            .accessibilityIdentifier("PLC-51-photos")
            Readout("picked: \(picked.count) of 3")

            Caption("SFSafariViewController: Safari, over the app")
            Button("Open example.com in Safari", systemImage: "safari") {
                safariShown = true
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("PLC-51-safari")
            .fullScreenCover(isPresented: $safariShown) {
                SafariScreen(url: URL(string: "https://example.com")!)
                    .ignoresSafeArea()
            }
        }
    }
}

private struct SafariScreen: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

// MARK: - PLC-52

struct GameAnd3DRow: View {
    @State private var sprites = GameScenes.sprites()
    @State private var solid = GameScenes.solid()

    var body: some View {
        Element(
            id: "PLC-52",
            title: "Game and 3D views",
            note: "Three engines that draw a scene with the graphics chip, many times a second. Each is one view, "
                + "and what moves in it is not a view."
        ) {
            Caption("SpriteView: a SpriteKit scene")
            SpriteView(scene: sprites)
                .contentFrame(height: 160)
                .accessibilityIdentifier("PLC-52-spritekit")

            Caption("SceneView: a SceneKit scene. Drag to turn the camera")
            SceneView(scene: solid, options: [.autoenablesDefaultLighting, .allowsCameraControl])
                .contentFrame(height: 200)
                .accessibilityIdentifier("PLC-52-scenekit")

            Caption("RealityView: a RealityKit scene (iOS 18)")
            if #available(iOS 18, *) {
                RealityBox()
                    .contentFrame(height: 200)
                    .accessibilityIdentifier("PLC-52-realitykit")
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

private enum GameScenes {
    static let backdrop = UIColor(red: 0.07, green: 0.08, blue: 0.13, alpha: 1)

    /// A ball that goes from side to side, and a square that turns.
    static func sprites() -> SKScene {
        let scene = SKScene(size: CGSize(width: 320, height: 160))
        scene.scaleMode = .aspectFill
        scene.backgroundColor = backdrop

        let ball = SKShapeNode(circleOfRadius: 18)
        ball.fillColor = .systemOrange
        ball.strokeColor = .clear
        ball.position = CGPoint(x: 50, y: 100)
        let across = SKAction.moveBy(x: 220, y: 0, duration: 1.6)
        across.timingMode = .easeInEaseOut
        ball.run(.repeatForever(.sequence([across, across.reversed()])))
        scene.addChild(ball)

        let square = SKShapeNode(rectOf: CGSize(width: 36, height: 36), cornerRadius: 6)
        square.fillColor = .systemTeal
        square.strokeColor = .clear
        square.position = CGPoint(x: 160, y: 48)
        square.run(.repeatForever(.rotate(byAngle: .pi, duration: 2)))
        scene.addChild(square)

        return scene
    }

    /// A box that turns, seen by a camera a little above it.
    static func solid() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = backdrop

        let shape = SCNBox(width: 1.2, height: 1.2, length: 1.2, chamferRadius: 0.12)
        shape.firstMaterial?.diffuse.contents = UIColor.systemOrange
        let box = SCNNode(geometry: shape)
        box.runAction(.repeatForever(.rotateBy(x: 0, y: 2 * .pi, z: 0, duration: 6)))
        scene.rootNode.addChildNode(box)

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.position = SCNVector3(0, 1.4, 3.4)
        camera.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(camera)

        return scene
    }
}

@available(iOS 18, *)
private struct RealityBox: View {
    var body: some View {
        RealityView { content in
            // No camera picture behind the scene: a camera of the scene's own.
            content.camera = .virtual

            let box = ModelEntity(
                mesh: .generateBox(size: 0.5, cornerRadius: 0.05),
                materials: [SimpleMaterial(color: .systemOrange, roughness: 0.5, isMetallic: false)]
            )
            content.add(box)
            let turn = FromToByAnimation<Transform>(
                from: Transform(rotation: simd_quatf(angle: 0, axis: [0, 1, 0])),
                to: Transform(rotation: simd_quatf(angle: .pi * 0.99, axis: [0, 1, 0])),
                duration: 3,
                timing: .linear,
                bindTarget: .transform,
                repeatMode: .cumulative
            )
            if let animation = try? AnimationResource.generate(with: turn) {
                box.playAnimation(animation.repeat())
            }

            let light = DirectionalLight()
            light.light.intensity = 4000
            light.look(at: .zero, from: [1.5, 2, 2.5], relativeTo: nil)
            content.add(light)

            let camera = PerspectiveCamera()
            camera.look(at: .zero, from: [0, 0.7, 1.6], relativeTo: nil)
            content.add(camera)
        }
        .background(Color(GameScenes.backdrop))
    }
}

// MARK: - PLC-53

struct DrawingAndDocumentsRow: View {
    @State private var strokes = 0
    @State private var clears = 0

    var body: some View {
        Element(
            id: "PLC-53",
            title: "Drawing and documents",
            note: "A canvas that keeps ink as strokes of its own, and a document viewer that lays out and draws PDF pages."
        ) {
            Caption("PencilKit: PKCanvasView. A finger draws too")
            InkCanvas(strokes: $strokes, clears: clears)
                .contentFrame(height: 200)
                .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .accessibilityIdentifier("PLC-53-canvas")
            Readout("strokes: \(strokes)")
            Button("Clear") {
                clears += 1
            }
            .buttonStyle(.bordered)
            .disabled(strokes == 0)
            .accessibilityIdentifier("PLC-53-clear")

            Caption("PDFKit: PDFView, with a two-page receipt the app makes when the row appears")
            ReceiptPDF()
                .contentFrame(height: 320)
                .accessibilityIdentifier("PLC-53-pdf")
        }
    }
}

private struct InkCanvas: UIViewRepresentable {
    @Binding var strokes: Int
    let clears: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(strokes: $strokes)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: .label, width: 5)
        canvas.isOpaque = false
        canvas.backgroundColor = .clear
        // The canvas is a scroll view. Its paper is as large as the view, so it does not scroll.
        canvas.isScrollEnabled = false
        canvas.delegate = context.coordinator
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        if context.coordinator.clears != clears {
            context.coordinator.clears = clears
            canvas.drawing = PKDrawing()
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var clears = 0
        private let strokes: Binding<Int>

        init(strokes: Binding<Int>) {
            self.strokes = strokes
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let count = canvasView.drawing.strokes.count
            // The canvas also reports a change from inside a view update, when it is cleared.
            Task { @MainActor in
                strokes.wrappedValue = count
            }
        }
    }
}

private struct ReceiptPDF: UIViewRepresentable {
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.autoScales = true
        view.backgroundColor = .secondarySystemBackground
        view.document = PDFDocument(data: Self.receipt())
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {}

    /// A made-up receipt of two small pages, drawn with UIKit into PDF data.
    private static func receipt() -> Data {
        let page = CGRect(x: 0, y: 0, width: 360, height: 420)
        let title: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: UIColor.black]
        let body: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 14), .foregroundColor: UIColor.darkGray]
        // Each line is a text and, for the lines with money, an amount set against the right edge.
        let pages: [(String, [(String, String?)])] = [
            ("Receipt, order 1042", [
                ("Linen shirt, blue, size M", "$49.00"),
                ("Canvas tote bag", "$24.50"),
                ("Delivery", "$4.00"),
                ("", nil),
                ("Total", "$77.50"),
            ]),
            ("Returns", [
                ("Send anything back within 30 days.", nil),
                ("The label is in the parcel.", nil),
                ("", nil),
                ("Page 2 of 2", nil),
            ]),
        ]
        return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            for (heading, lines) in pages {
                context.beginPage()
                UIColor.white.setFill()
                context.fill(page)
                heading.draw(at: CGPoint(x: 28, y: 32), withAttributes: title)
                for (index, line) in lines.enumerated() {
                    let y = 84 + CGFloat(index) * 26
                    line.0.draw(at: CGPoint(x: 28, y: y), withAttributes: body)
                    if let amount = line.1 {
                        let width = amount.size(withAttributes: body).width
                        amount.draw(at: CGPoint(x: page.width - 28 - width, y: y), withAttributes: body)
                    }
                }
            }
        }
    }
}
