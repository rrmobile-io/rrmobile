import Flutter
import SwiftUI
import UIKit

// The app's own native views and native screen, for catalog rows PLC-01, PLC-02, PLC-F01,
// SDK-F03 and NAV-21. They hold made-up text only. Creation parameters come with the
// StandardMessageCodec.

enum NativeViews {
  static let labelType = "io.rrmobile.demo/native-label"
  static let circlesType = "io.rrmobile.demo/native-circles"
  static let screenType = "io.rrmobile.demo/native-screen"
  static let screenChannel = "io.rrmobile.demo/native-screen"

  /// Registers the three view types and the channel that opens the native screen of NAV-21.
  static func register(with registrar: FlutterPluginRegistrar) {
    registrar.register(LabelFactory(), withId: labelType)
    registrar.register(CirclesFactory(messenger: registrar.messenger()), withId: circlesType)
    registrar.register(ScreenFactory(registrar: registrar), withId: screenType)
    let channel = FlutterMethodChannel(name: screenChannel, binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "open" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let title = (call.arguments as? [String: Any])?["title"] as? String ?? "A native screen"
      NativeScreenPresenter.open(title: title, over: registrar.viewController, result: result)
    }
  }
}

/// The creation parameters as a dictionary, or an empty one.
private func params(_ args: Any?) -> [String: Any] { args as? [String: Any] ?? [:] }

/// A 32-bit ARGB integer as a UIColor.
private func color(_ value: Any?) -> UIColor? {
  guard let number = value as? NSNumber else { return nil }
  let argb = UInt32(truncatingIfNeeded: number.int64Value)
  return UIColor(
    red: CGFloat((argb >> 16) & 0xFF) / 255, green: CGFloat((argb >> 8) & 0xFF) / 255,
    blue: CGFloat(argb & 0xFF) / 255, alpha: CGFloat((argb >> 24) & 0xFF) / 255)
}

/// A platform view that is one UIView.
private final class SimplePlatformView: NSObject, FlutterPlatformView {
  private let content: UIView
  init(_ content: UIView) { self.content = content }
  func view() -> UIView { content }
}

// MARK: - PLC-01, PLC-F01 and SDK-F03: the label

/// A plain UILabel with the text, color and size Flutter sends.
private final class LabelFactory: NSObject, FlutterPlatformViewFactory {
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    let values = params(args)
    let label = UILabel(frame: frame)
    label.text = values["text"] as? String
    label.textColor = color(values["textColor"]) ?? .label
    label.font = .systemFont(ofSize: CGFloat((values["fontSize"] as? NSNumber)?.doubleValue ?? 16))
    // As many lines as the text needs in the box Flutter gives, as the Android text view does.
    label.numberOfLines = 0
    return SimplePlatformView(label)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

// MARK: - PLC-01: the circles

/// A UIView that draws five circles in draw(_:), and reports each tap on its channel.
private final class CirclesFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    let colors = (params(args)["colors"] as? [Any] ?? []).compactMap(color)
    let channel = FlutterMethodChannel(
      name: "io.rrmobile.demo/native-circles/\(viewId)", binaryMessenger: messenger)
    let view = CirclesView(frame: frame, colors: colors) { shift in
      channel.invokeMethod("shift", arguments: shift)
    }
    return SimplePlatformView(view)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

/// Five circles drawn on the view's own context. A tap moves their colors one place along.
private final class CirclesView: UIView {
  private let colors: [UIColor]
  private let onShift: (Int) -> Void
  private var shift = 0

  init(frame: CGRect, colors: [UIColor], onShift: @escaping (Int) -> Void) {
    self.colors = colors
    self.onShift = onShift
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    contentMode = .redraw
    isAccessibilityElement = true
    accessibilityLabel = "Five circles drawn by a custom UIView"
    accessibilityTraits = .button
    addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

  @objc private func tapped() {
    shift += 1
    setNeedsDisplay()
    onShift(shift)
  }

  override func draw(_ rect: CGRect) {
    guard !colors.isEmpty else { return }
    let count = 5
    let step = bounds.width / CGFloat(count)
    let radius = min(step, bounds.height) * 0.4
    for index in 0..<count {
      colors[(index + shift) % colors.count].setFill()
      let x = step * CGFloat(index) + step / 2
      UIBezierPath(
        ovalIn: CGRect(
          x: x - radius, y: bounds.midY - radius, width: radius * 2, height: radius * 2)
      ).fill()
    }
  }
}

// MARK: - PLC-02: a SwiftUI screen inside a platform view

/// The view of a UIHostingController with a small SwiftUI screen. The controller is a child of
/// Flutter's view controller while the view shows.
private final class ScreenFactory: NSObject, FlutterPlatformViewFactory {
  private let registrar: FlutterPluginRegistrar
  init(registrar: FlutterPluginRegistrar) { self.registrar = registrar }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    let title = params(args)["title"] as? String ?? "A SwiftUI screen"
    return HostedScreen(title: title, parent: registrar.viewController)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

private final class HostedScreen: NSObject, FlutterPlatformView {
  private let host: UIHostingController<EmbeddedScreen>

  init(title: String, parent: UIViewController?) {
    host = UIHostingController(rootView: EmbeddedScreen(title: title))
    super.init()
    if let parent {
      parent.addChild(host)
      host.didMove(toParent: parent)
    }
  }

  deinit {
    host.willMove(toParent: nil)
    host.removeFromParent()
  }

  func view() -> UIView { host.view }
}

/// A text, a field and a button with a tap count: what both SwiftUI screens show.
private struct ScreenBody: View {
  let title: String
  let text: String
  @Binding var taps: Int
  @State private var note = ""

  var body: some View {
    Text(title).font(.title2.bold())
    Text(text).font(.body).foregroundColor(.secondary)
    TextField("A note", text: $note).textFieldStyle(.roundedBorder)
    Button("Tap me: \(taps)") { taps += 1 }.buttonStyle(.borderedProminent)
  }
}

private struct EmbeddedScreen: View {
  let title: String
  @State private var taps = 0

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      ScreenBody(title: title, text: "Drawn by SwiftUI in a UIHostingController.", taps: $taps)
      Spacer(minLength: 0)
    }
    .padding(12)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(Color(uiColor: .systemBackground))
  }
}

// MARK: - NAV-21: a screen Flutter does not own

/// Presents the SwiftUI screen of NAV-21 full screen over Flutter, and answers the channel's
/// call with the number of taps when the screen closes.
private enum NativeScreenPresenter {
  static func open(title: String, over flutter: UIViewController?, result: @escaping FlutterResult)
  {
    guard var top = flutter ?? keyWindowRoot() else {
      result(
        FlutterError(code: "no-window", message: "There is no window to show it in.", details: nil))
      return
    }
    while let presented = top.presentedViewController { top = presented }
    var host: UIHostingController<SecondScreen>?
    let screen = SecondScreen(title: title) { taps in
      host?.dismiss(animated: true) { result(taps) }
      host = nil
    }
    host = UIHostingController(rootView: screen)
    host?.modalPresentationStyle = .fullScreen
    top.present(host!, animated: true)
  }

  private static func keyWindowRoot() -> UIViewController? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)?
      .rootViewController
  }
}

private struct SecondScreen: View {
  let title: String
  let onClose: (Int) -> Void
  @State private var taps = 0

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        ScreenBody(
          title: title, text: "This screen is not Flutter's: SwiftUI draws it.", taps: $taps)
        Text("A short list").font(.headline)
        ForEach(["First item", "Second item", "Third item"], id: \.self) { item in
          Text(item).padding(.vertical, 8)
          Divider()
        }
        Button("Close") { onClose(taps) }.buttonStyle(.bordered)
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .background(Color(uiColor: .systemBackground))
  }
}
