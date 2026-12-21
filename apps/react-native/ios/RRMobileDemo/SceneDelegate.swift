import React
import React_RCTAppDelegate
import ReactAppDependencyProvider
import UIKit

class SceneDelegate: RCTDefaultReactNativeFactoryDelegate, UIWindowSceneDelegate {
  var window: UIWindow?
  var reactNativeFactory: RCTReactNativeFactory?

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else {
      return
    }

    dependencyProvider = RCTAppDependencyProvider()
    reactNativeFactory = RCTReactNativeFactory(delegate: self)
    window = UIWindow(windowScene: windowScene)
    
    #if DEBUG
    let devMenuConfiguration = RCTDevMenuConfiguration(
      devMenuEnabled: true,
      shakeGestureEnabled: true,
      keyboardShortcutsEnabled: true
    )
    reactNativeFactory?.devMenuConfiguration = devMenuConfiguration
    #endif
    
    reactNativeFactory?.startReactNative(
      withModuleName: "RRMobileDemo",
      in: window,
      initialProperties: Self.initialProperties(),
      connectionOptions: connectionOptions
    )
  }

  /// The app's root gets two properties from here (src/App.tsx): `collectorUrl`, where recordings
  /// are sent, the build setting `COLLECTOR_URL` through `Info.plist`, and `rrmobileDemo`, the token of
  /// the website's live demo, a launch parameter that the simulator puts in the standard user defaults.
  private static func initialProperties() -> [String: String] {
    var properties: [String: String] = [:]
    if let url = Bundle.main.object(forInfoDictionaryKey: "CollectorURL") as? String, !url.isEmpty {
      properties["collectorUrl"] = url
    }
    if let token = UserDefaults.standard.string(forKey: "rrmobileDemo") {
      properties["rrmobileDemo"] = token
    }
    return properties
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    RCTLinkingManager.scene(scene, openURLContexts: URLContexts)
  }

  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    RCTLinkingManager.scene(scene, continue: userActivity)
  }

  override func bundleURL() -> URL? {
    #if DEBUG
    RCTBundleURLProvider.sharedSettings().jsBundleURL(forBundleRoot: "index")
    #else
    Bundle.main.url(forResource: "main", withExtension: "jsbundle")
    #endif
  }
}
