import UIKit

/// What the meta event says about where the recording was made (specs/format/events.md#meta,
/// specs/platforms/ios.md#meta-event). Read on the main thread.
enum Meta {
    /// The format version this SDK emits.
    static let formatVersion = 1

    /// - Parameter startedBy: what a guest's code that started the recording says about it (feature spec 012, rules 48 and 50).
    static func data(
        screenName: String, size: CGSize, window: UIWindow?, includePii: Bool, toolkit: String = "swiftui", startedBy: Guests.Description? = nil
    ) -> JSONValue {
        let info = Bundle.main.infoDictionary ?? [:]
        let rightToLeft = window.map { $0.effectiveUserInterfaceLayoutDirection == .rightToLeft }
            ?? (UIApplication.shared.userInterfaceLayoutDirection == .rightToLeft)
        var rrmobile: [String: JSONValue] = [
            "version": .number(Double(formatVersion)),
            "platform": "ios",
            "toolkit": .string(toolkit),
            "sdk": .string(RRMobile.version),
            "appVersion": .string(info["CFBundleShortVersionString"] as? String ?? ""),
            "appBuild": .string(info["CFBundleVersion"] as? String ?? ""),
            "osVersion": .string(UIDevice.current.systemVersion),
            "density": .number(Double(window?.screen.scale ?? UIScreen.main.scale)),
            "layoutDirection": .string(rightToLeft ? "rtl" : "ltr"),
            // iOS draws its system font under private names, so these are the names Apple publishes.
            "fonts": ["sans-serif": "SF Pro", "serif": "New York", "monospace": "SF Mono"],
        ]
        if let startedBy {
            rrmobile["platform"] = .string(startedBy.platform)
            rrmobile["os"] = "ios"
            // What the guest's code gave wins over what the platform says.
            if let version = startedBy.appVersion { rrmobile["appVersion"] = .string(version) }
            if let build = startedBy.appBuild { rrmobile["appBuild"] = .string(build) }
        }
        if let language = Locale.preferredLanguages.first { rrmobile["locale"] = .string(language) }
        if includePii { rrmobile["deviceModel"] = .string(deviceModel()) }
        return [
            "href": .string(screenName),
            "width": .number(r1(size.width)),
            "height": .number(r1(size.height)),
            "rrmobile": .object(rrmobile),
        ]
    }

    /// The hardware name, such as `iPhone17,1`. A simulator says which device it stands for.
    static func deviceModel() -> String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return simulated }
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    static func appName() -> String {
        let info = Bundle.main.infoDictionary ?? [:]
        return info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? ""
    }
}
