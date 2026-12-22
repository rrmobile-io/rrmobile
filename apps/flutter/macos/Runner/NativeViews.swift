import Cocoa
import FlutterMacOS
import SwiftUI

// The app's own native views and native sheet on macOS, for catalog rows PLC-01, PLC-F01,
// SDK-F03 and NAV-21. They hold made-up text only. Creation parameters come with the
// StandardMessageCodec. PLC-02 (Compose and SwiftUI inside a platform view) is Android and iOS
// only, so there is no screen view type here.

enum NativeViews {
  static let labelType = "io.rrmobile.demo/native-label"
  static let circlesType = "io.rrmobile.demo/native-circles"
  static let screenChannel = "io.rrmobile.demo/native-screen"

  /// Registers the two view types and the channel that opens the native sheet of NAV-21.
  static func register(with registrar: FlutterPluginRegistrar) {
    registrar.register(LabelFactory(), withId: labelType)
    registrar.register(CirclesFactory(messenger: registrar.messenger), withId: circlesType)
    let channel = FlutterMethodChannel(name: screenChannel, binaryMessenger: registrar.messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "open" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let flutter = registrar.viewController else {
        result(
          FlutterError(code: "no-window", message: "There is no window to show it in.", details: nil)
        )
        return
      }
      let title = (call.arguments as? [String: Any])?["title"] as? String ?? "A native sheet"
      NativeSheet.open(title: title, over: flutter, result: result)
    }
  }
}

/// The creation parameters as a dictionary, or an empty one.
private func params(_ args: Any?) -> [String: Any] { args as? [String: Any] ?? [:] }

/// A 32-bit ARGB integer as an NSColor.
private func color(_ value: Any?) -> NSColor? {
  guard let number = value as? NSNumber else { return nil }
  let argb = UInt32(truncatingIfNeeded: number.int64Value)
  return NSColor(
    srgbRed: CGFloat((argb >> 16) & 0xFF) / 255, green: CGFloat((argb >> 8) & 0xFF) / 255,
    blue: CGFloat(argb & 0xFF) / 255, alpha: CGFloat((argb >> 24) & 0xFF) / 255)
}

// MARK: - PLC-01, PLC-F01 and SDK-F03: the label

/// A plain NSTextField label with the text, color and size Flutter sends.
private final class LabelFactory: NSObject, FlutterPlatformViewFactory {
  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let values = params(args)
    let label = NSTextField(wrappingLabelWithString: values["text"] as? String ?? "")
    label.textColor = color(values["textColor"]) ?? .labelColor
    label.font = .systemFont(ofSize: CGFloat((values["fontSize"] as? NSNumber)?.doubleValue ?? 16))
    // The label sits in a container that Flutter sizes, centered from top to bottom.
    let container = NSView()
    label.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(label)
    NSLayoutConstraint.activate([
      label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      label.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      label.centerYAnchor.constraint(equalTo: container.centerYAnchor),
    ])
    return container
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

// MARK: - PLC-01: the circles

/// An NSView that draws five circles in draw(_:), and reports each click on its channel.
private final class CirclesFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let colors = (params(args)["colors"] as? [Any] ?? []).compactMap(color)
    let channel = FlutterMethodChannel(
      name: "io.rrmobile.demo/native-circles/\(viewId)", binaryMessenger: messenger)
    return CirclesView(colors: colors) { shift in
      channel.invokeMethod("shift", arguments: shift)
    }
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

/// Five circles drawn on the view's own context. A click moves their colors one place along.
private final class CirclesView: NSView {
  private let colors: [NSColor]
  private let onShift: (Int) -> Void
  private var shift = 0

  init(colors: [NSColor], onShift: @escaping (Int) -> Void) {
    self.colors = colors
    self.onShift = onShift
    super.init(frame: .zero)
    setAccessibilityLabel("Five circles drawn by a custom NSView")
    setAccessibilityRole(.button)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

  override func mouseUp(with event: NSEvent) {
    shift += 1
    needsDisplay = true
    onShift(shift)
  }

  override func draw(_ dirtyRect: NSRect) {
    guard !colors.isEmpty else { return }
    let count = 5
    let step = bounds.width / CGFloat(count)
    let radius = min(step, bounds.height) * 0.4
    for index in 0..<count {
      colors[(index + shift) % colors.count].setFill()
      let x = step * CGFloat(index) + step / 2
      NSBezierPath(
        ovalIn: NSRect(
          x: x - radius, y: bounds.midY - radius, width: radius * 2, height: radius * 2)
      ).fill()
    }
  }
}

// MARK: - NAV-21: a sheet Flutter does not own

/// Shows the SwiftUI sheet of NAV-21 over the Flutter view, and answers the channel's call with
/// the number of taps when the sheet closes.
private enum NativeSheet {
  static func open(title: String, over flutter: NSViewController, result: @escaping FlutterResult)
  {
    var host: NSHostingController<SheetScreen>?
    let screen = SheetScreen(title: title) { taps in
      if let host { flutter.dismiss(host) }
      host = nil
      result(taps)
    }
    host = NSHostingController(rootView: screen)
    flutter.presentAsSheet(host!)
  }
}

private struct SheetScreen: View {
  let title: String
  let onClose: (Int) -> Void
  @State private var taps = 0
  @State private var note = ""

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title).font(.title2.bold())
      Text("This sheet is not Flutter's: SwiftUI draws it.").foregroundColor(.secondary)
      TextField("A note", text: $note).textFieldStyle(.roundedBorder)
      Button("Tap me: \(taps)") { taps += 1 }
      Text("A short list").font(.headline)
      ForEach(["First item", "Second item", "Third item"], id: \.self) { item in
        Text(item).padding(.vertical, 4)
        Divider()
      }
      HStack {
        Spacer()
        Button("Close") { onClose(taps) }.keyboardShortcut(.cancelAction)
      }
    }
    .padding(24)
    .frame(width: 360)
  }
}
