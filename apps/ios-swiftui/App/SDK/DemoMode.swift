import Foundation

/// The live demo of www.rrmobile.io. The website runs this app in an online simulator and passes
/// it a one-time token as the launch parameter `rrmobileDemo`, which the simulator puts in the
/// app's standard user defaults: 32 lowercase hex characters. With it, the app opens the shop,
/// puts the token in its recording's metadata as `demo`, so the website can find the visitor's
/// own replay by it, and stops recording after `seconds`. Any other value is ignored, and without
/// the token the app is unchanged.
///
/// Demo mode is app code: the SDK and the uploader gain nothing for it.
@Observable
final class DemoMode {
    static let shared = DemoMode()

    /// The name of the launch parameter, and of its user default.
    nonisolated static let key = "rrmobileDemo"

    /// How long a demo records. The website's config holds the same length: change both together.
    nonisolated static let seconds = 30

    /// The token of the demo, or nil when the app is not in demo mode.
    let token: String?

    /// The demo's time is over and recording has stopped. The app shows a message until it is dismissed.
    var timeUp = false

    private var started = false

    private init() {
        let value = UserDefaults.standard.string(forKey: Self.key) ?? ""
        token = value.wholeMatch(of: /[0-9a-f]{32}/) != nil ? value : nil
    }

    /// Starts the demo when the app was launched with a token: joins the recording to it and
    /// stops recording after `seconds`. Once per launch; a new launch with the same token, as
    /// when the simulator starts the app again, records a new recording with it.
    func begin() {
        guard let token, !started else { return }
        started = true
        Recording.joinDemo(token)
        Task {
            try? await Task.sleep(for: .seconds(Self.seconds))
            end()
        }
    }

    private func end() {
        Recording.stop()
        timeUp = true
    }
}
