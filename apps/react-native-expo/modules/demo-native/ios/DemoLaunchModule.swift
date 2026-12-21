import ExpoModulesCore
import Foundation

// The token of the website's live demo, a launch parameter that the simulator puts in the app's
// standard user defaults as `rrmobileDemo` (src/sdk/DemoMode.ts). Nil when the app was not started
// with one.

public final class DemoLaunchModule: Module {
  public func definition() -> ModuleDefinition {
    Name("DemoLaunch")

    Function("token") { () -> String? in
      UserDefaults.standard.string(forKey: "rrmobileDemo")
    }
  }
}
