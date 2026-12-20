import ExpoModulesCore
import UIKit

/// Catalog row PLC-01: a UILabel of the app's own, inside an Expo view.
final class DemoNativeLabelView: ExpoView {
  let label = UILabel()

  required init(appContext: AppContext? = nil) {
    super.init(appContext: appContext)
    label.numberOfLines = 2
    label.font = .systemFont(ofSize: 16)
    addSubview(label)
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    label.frame = bounds
  }
}

/// Catalog row PLC-01: the DemoNativeLabel view, with its text, color and size.
public final class DemoNativeLabelModule: Module {
  public func definition() -> ModuleDefinition {
    Name("DemoNativeLabel")

    View(DemoNativeLabelView.self) {
      Prop("text") { (view: DemoNativeLabelView, text: String?) in
        view.label.text = text
      }
      Prop("textColor") { (view: DemoNativeLabelView, color: UIColor?) in
        view.label.textColor = color ?? .label
      }
      Prop("fontSize") { (view: DemoNativeLabelView, size: Double?) in
        let points = size.map { CGFloat($0) } ?? 0
        view.label.font = .systemFont(ofSize: points > 0 ? points : 16)
      }
    }
  }
}
