import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // The recording starts with the app, before any Flutter code runs. The Flutter screen joins it
    // when Dart calls `RRMobile.attach()`.
    if !DemoRecording.startsInDart { DemoRecording.start() }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // The app's own native views and native screen (catalog rows PLC-01, PLC-02 and NAV-21).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RRMobileDemoNativeViews") {
      NativeViews.register(with: registrar)
    }
    // The channel Dart starts and stops the recording over.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RRMobileDemoRecording") {
      DemoRecording.listen(on: registrar.messenger())
    }
  }
}
