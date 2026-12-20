import React
import React_RCTAppDelegate
import UIKit

// The app's own native code for catalog rows PLC-01, PLC-09 and NAV-21. NativeRows.h declares
// the two classes the Objective-C++ files call; their @objc names must stay as they are there.

// MARK: - PLC-01

/// A UIView that draws five circles in draw(_:), the same as the Android app's CirclesView. A tap
/// moves their colors one place along.
@objc(DemoCirclesView)
final class DemoCirclesView: UIView {
  @objc var colors: [UIColor] = [.label] {
    didSet { setNeedsDisplay() }
  }

  /// Called with the number of places the colors have moved, after each tap.
  @objc var onShift: ((Int) -> Void)?

  private var shift = 0

  override init(frame: CGRect) {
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

  @objc func reset() {
    shift = 0
    setNeedsDisplay()
  }

  @objc private func tapped() {
    shift += 1
    setNeedsDisplay()
    onShift?(shift)
  }

  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    setNeedsDisplay()
  }

  override func draw(_ rect: CGRect) {
    guard !colors.isEmpty else { return }
    let count = 5
    let step = bounds.width / CGFloat(count)
    let radius = min(step, bounds.height) * 0.4
    for index in 0..<count {
      colors[(index + shift) % colors.count].setFill()
      let center = CGPoint(x: step * CGFloat(index) + step / 2, y: bounds.midY)
      UIBezierPath(
        ovalIn: CGRect(
          x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        .fill()
    }
  }
}

// MARK: - The native screens

/// Presents the native screens of PLC-09 and NAV-21 over whatever shows, and reports how each was
/// closed.
@objc(DemoNativeScreensPresenter)
final class DemoNativeScreensPresenter: NSObject {
  @objc(openSecondScreen:failure:)
  static func openSecondScreen(
    _ completion: @escaping (String, Int) -> Void,
    failure: @escaping (String) -> Void
  ) {
    guard let top = topViewController() else {
      failure("There is no window to present the screen in.")
      return
    }
    present(SecondViewController(completion: completion), over: top)
  }

  @objc(openEmbeddingScreen:failure:)
  static func openEmbeddingScreen(
    _ completion: @escaping (String, Int) -> Void,
    failure: @escaping (String) -> Void
  ) {
    guard let top = topViewController(),
      let factory = (top.view.window?.windowScene?.delegate as? SceneDelegate)?.reactNativeFactory
    else {
      failure("There is no window to present the screen in.")
      return
    }
    let root = factory.rootViewFactory.view(
      withModuleName: embeddedRootName, initialProperties: nil)
    present(EmbeddingViewController(root: root, completion: completion), over: top)
  }

  /// The component index.js registers for the root of PLC-09, as embeddedRootName.
  private static let embeddedRootName = "RRMobileDemoEmbedded"

  private static func present(_ screen: NativeScreenController, over top: UIViewController) {
    let navigation = UINavigationController(rootViewController: screen)
    // The app's layout direction is React Native's, which can differ from the phone's.
    if RCTI18nUtil.sharedInstance().isRTL() {
      navigation.view.semanticContentAttribute = .forceRightToLeft
      navigation.navigationBar.semanticContentAttribute = .forceRightToLeft
    }
    navigation.presentationController?.delegate = screen
    top.present(navigation, animated: true)
  }

  private static func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

/// What the two native screens share: the app's colors, a close icon in the navigation bar, a
/// Close button, and one report of how the screen was closed, by a button or a swipe down.
class NativeScreenController: UIViewController, UIAdaptivePresentationControllerDelegate {
  private let completion: (String, Int) -> Void
  private var reported = false
  private let idPrefix: String
  var taps = 0

  let stack = UIStackView()

  init(title: String, idPrefix: String, completion: @escaping (String, Int) -> Void) {
    self.completion = completion
    self.idPrefix = idPrefix
    super.init(nibName: nil, bundle: nil)
    self.title = title
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = NativeColors.background
    view.accessibilityIdentifier = "\(idPrefix)-screen"
    let close = UIBarButtonItem(
      systemItem: .close,
      primaryAction: UIAction { [weak self] _ in self?.close(by: "the close icon") })
    close.accessibilityIdentifier = "\(idPrefix)-close-icon"
    navigationItem.leftBarButtonItem = close

    stack.axis = .vertical
    stack.spacing = 8
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
      stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
      stack.trailingAnchor.constraint(
        equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
    ])
  }

  func heading(_ text: String) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = UIFont.preferredFont(forTextStyle: .title2).bold()
    label.adjustsFontForContentSizeCategory = true
    label.textColor = NativeColors.onSurface
    label.numberOfLines = 0
    label.accessibilityIdentifier = "\(idPrefix)-heading"
    return label
  }

  func body(_ text: String) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = UIFont.preferredFont(forTextStyle: .body)
    label.adjustsFontForContentSizeCategory = true
    label.textColor = NativeColors.onSurfaceVariant
    label.numberOfLines = 0
    return label
  }

  func button(_ title: String, filled: Bool, action: @escaping () -> Void) -> UIButton {
    var configuration: UIButton.Configuration = filled ? .filled() : .bordered()
    configuration.title = title
    configuration.cornerStyle = .capsule
    configuration.baseBackgroundColor = filled ? NativeColors.primary : .clear
    configuration.baseForegroundColor = filled ? NativeColors.onPrimary : NativeColors.onSurface
    if !filled {
      configuration.background.strokeColor = NativeColors.outline
      configuration.background.strokeWidth = 1
    }
    configuration.contentInsets = NSDirectionalEdgeInsets(
      top: 12, leading: 24, bottom: 12, trailing: 24)
    return UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
  }

  /// Puts a view in the stack at its own width, lined up at the leading edge.
  func addLeading(_ view: UIView, spacingBefore: CGFloat = 8) {
    let row = UIStackView(arrangedSubviews: [view, UIView()])
    row.axis = .horizontal
    if let last = stack.arrangedSubviews.last {
      stack.setCustomSpacing(spacingBefore, after: last)
    }
    stack.addArrangedSubview(row)
  }

  func close(by closedBy: String) {
    report(closedBy)
    dismiss(animated: true)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    report("a swipe down")
  }

  private func report(_ closedBy: String) {
    guard !reported else { return }
    reported = true
    completion(closedBy, taps)
  }
}

// MARK: - NAV-21

/// A screen React Native does not own: a UIViewController of UIKit views. React Navigation knows
/// nothing about it. It reports what closed it and how many taps it counted.
final class SecondViewController: NativeScreenController {
  private let tapsLabel = UILabel()

  init(completion: @escaping (String, Int) -> Void) {
    super.init(title: "Second view controller", idPrefix: "NAV-21", completion: completion)
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    stack.addArrangedSubview(heading("This is SecondViewController"))
    stack.addArrangedSubview(
      body(
        "A UIViewController written in Swift, presented by a Turbo Module from catalog row NAV-21. React Navigation knows nothing about it, and the screen under it stays as it was."
      ))

    let count = button("Count a tap", filled: false) { [weak self] in self?.countTap() }
    count.accessibilityIdentifier = "NAV-21-count"
    addLeading(count, spacingBefore: 24)

    tapsLabel.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
    tapsLabel.textColor = NativeColors.onSurfaceVariant
    tapsLabel.accessibilityIdentifier = "NAV-21-taps"
    stack.addArrangedSubview(tapsLabel)
    showTaps()

    let close = button("Close this screen", filled: true) { [weak self] in
      self?.close(by: "the Close button")
    }
    close.accessibilityIdentifier = "NAV-21-close"
    addLeading(close, spacingBefore: 24)
  }

  private func countTap() {
    taps += 1
    showTaps()
  }

  private func showTaps() {
    tapsLabel.text = "taps: \(taps)"
  }
}

// MARK: - PLC-09

/// UIKit views around a second React Native root, which the app's React Native factory makes, so
/// it runs in the same JavaScript as the app.
final class EmbeddingViewController: NativeScreenController {
  private let root: UIView

  init(root: UIView, completion: @escaping (String, Int) -> Void) {
    self.root = root
    super.init(title: "A native screen", idPrefix: "PLC-09", completion: completion)
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    stack.addArrangedSubview(heading("This is EmbeddingViewController"))
    stack.addArrangedSubview(
      body(
        "The navigation bar, this text and the button below are UIKit views. Inside the dashed frame is a second React Native root."
      ))

    let frame = DashedFrameView()
    frame.accessibilityIdentifier = "PLC-09-frame"
    frame.translatesAutoresizingMaskIntoConstraints = false
    root.backgroundColor = .clear
    root.translatesAutoresizingMaskIntoConstraints = false
    frame.addSubview(root)
    view.addSubview(frame)

    let close = button("Close this screen", filled: true) { [weak self] in
      self?.close(by: "the Close button")
    }
    close.accessibilityIdentifier = "PLC-09-close"
    close.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(close)

    let guide = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      frame.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 24),
      frame.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
      frame.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -24),
      root.topAnchor.constraint(equalTo: frame.topAnchor, constant: 8),
      root.leadingAnchor.constraint(equalTo: frame.leadingAnchor, constant: 8),
      root.trailingAnchor.constraint(equalTo: frame.trailingAnchor, constant: -8),
      root.bottomAnchor.constraint(equalTo: frame.bottomAnchor, constant: -8),
      close.topAnchor.constraint(equalTo: frame.bottomAnchor, constant: 24),
      close.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
      close.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -24),
    ])
  }
}

/// A frame with a dashed line, so the edge of the React Native root inside it shows.
private final class DashedFrameView: UIView {
  private let border = CAShapeLayer()

  override init(frame: CGRect) {
    super.init(frame: frame)
    border.fillColor = nil
    border.lineWidth = 1
    border.lineDashPattern = [6, 4]
    layer.addSublayer(border)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

  override func layoutSubviews() {
    super.layoutSubviews()
    border.frame = bounds
    border.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 16)
      .cgPath
    border.strokeColor = NativeColors.outline.resolvedColor(with: traitCollection).cgColor
  }

  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    setNeedsLayout()
  }
}

// MARK: - Colors

/// The app's colors for its native screens, the same values as src/theme/colors.ts.
private enum NativeColors {
  static let background = color(light: 0xFAF7F2, dark: 0x0F0E0D)
  static let onSurface = color(light: 0x121212, dark: 0xEDE8E1)
  static let onSurfaceVariant = color(light: 0x55504A, dark: 0xBEB8AF)
  static let primary = color(light: 0x121212, dark: 0xF3EEE7)
  static let onPrimary = color(light: 0xFFFFFF, dark: 0x1A1917)
  static let outline = color(light: 0x8A847C, dark: 0x8C867E)

  private static func color(light: UInt32, dark: UInt32) -> UIColor {
    UIColor { traits in
      rgb(traits.userInterfaceStyle == .dark ? dark : light)
    }
  }

  private static func rgb(_ value: UInt32) -> UIColor {
    UIColor(
      red: CGFloat((value >> 16) & 0xFF) / 255,
      green: CGFloat((value >> 8) & 0xFF) / 255,
      blue: CGFloat(value & 0xFF) / 255,
      alpha: 1)
  }
}

extension UIFont {
  fileprivate func bold() -> UIFont {
    guard let descriptor = fontDescriptor.withSymbolicTraits(.traitBold) else { return self }
    return UIFont(descriptor: descriptor, size: 0)
  }
}
