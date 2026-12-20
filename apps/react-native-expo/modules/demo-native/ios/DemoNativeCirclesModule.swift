import ExpoModulesCore
import UIKit

/// Catalog row PLC-01: an Expo view that draws five circles in draw(_:), the same as the Android
/// app's CirclesView. A tap moves their colors one place along and sends onShift.
final class DemoNativeCirclesView: ExpoView {
  var colors: [UIColor] = [.label] {
    didSet { setNeedsDisplay() }
  }

  let onShift = EventDispatcher()
  private var shift = 0

  required init(appContext: AppContext? = nil) {
    super.init(appContext: appContext)
    backgroundColor = .clear
    isOpaque = false
    contentMode = .redraw
    isAccessibilityElement = true
    accessibilityLabel = "Five circles drawn by a custom UIView"
    accessibilityTraits = .button
    addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
  }

  @objc private func tapped() {
    shift += 1
    setNeedsDisplay()
    onShift(["shift": shift])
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

/// Catalog row PLC-01: the DemoNativeCircles view, with its colors and its onShift event.
public final class DemoNativeCirclesModule: Module {
  public func definition() -> ModuleDefinition {
    Name("DemoNativeCircles")

    View(DemoNativeCirclesView.self) {
      Events("onShift")
      Prop("colors") { (view: DemoNativeCirclesView, colors: [UIColor]?) in
        if let colors, !colors.isEmpty {
          view.colors = colors
        }
      }
    }
  }
}
