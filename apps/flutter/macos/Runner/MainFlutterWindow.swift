import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    // The app's own native views and native sheet (catalog rows PLC-01 and NAV-21).
    NativeViews.register(with: flutterViewController.registrar(forPlugin: "RRMobileDemoNativeViews"))

    super.awakeFromNib()
  }
}
