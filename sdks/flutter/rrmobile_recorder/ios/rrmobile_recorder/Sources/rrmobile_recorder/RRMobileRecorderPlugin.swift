import Flutter
import UIKit
@_spi(Guest) import RRMobileRecorder

/// The iOS side of the Flutter recorder: the guest of the iOS SDK's recorder (feature spec 012). One
/// for each Flutter engine (rule 4). It reads nothing itself. Dart reads the Flutter screen, masks it
/// and hands over what changed; this class passes it on to the host, and tells the host which native
/// view shows this engine.
public final class RRMobileRecorderPlugin: NSObject, FlutterPlugin, @unchecked Sendable {
    private static let tree = 0
    private static let change = 1
    private static let natives = 2
    /// How often a native view that Flutter has not put on the screen yet is looked for again.
    private static let nativeTries = 20
    private static let lookAgain: TimeInterval = 0.1
    /// How often in a row the view is looked for. An engine with no view shows nothing to record.
    private static let lookLimit = 50

    /// What the host tells the guest. The host keeps no hold on it: this plugin does.
    private final class Listener: GuestListener {
        weak var plugin: RRMobileRecorderPlugin?
        func recordingChanged(_ options: [String: Any]?) { plugin?.recordingChanged(options) }
        func treeWanted() { plugin?.treeWanted() }
    }

    private let listener = Listener()
    private weak var registrar: FlutterPluginRegistrar?
    private var control: FlutterMethodChannel?
    private var handover: FlutterBasicMessageChannel?

    private let lock = NSLock()
    // Guarded by `lock`: the hand-over reads them away from the main thread.
    private var joined: Guest?
    private var hasView = false
    // Main thread only.
    private var looking = false
    private var looks = 0
    /// The native views Dart named last, and which list that is.
    private var named: [[String: Any]] = []
    private var namedCount = 0
    /// The native view of each platform view that was found, by Flutter's ID for it.
    private var found: [Int: Found] = [:]
    /// What the host was told last, so that it is told again only when something changed.
    private var told = ""

    private struct Found {
        weak var view: UIView?
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let messenger = registrar.messenger()
        let plugin = RRMobileRecorderPlugin()
        plugin.listener.plugin = plugin
        plugin.registrar = registrar
        let control = FlutterMethodChannel(name: "io.rrmobile.recorder/control", binaryMessenger: messenger)
        registrar.addMethodCallDelegate(plugin, channel: control)
        plugin.control = control
        // What Dart hands over is decoded and passed on away from the main thread (rule 22).
        let handover: FlutterBasicMessageChannel
        if let queue = messenger.makeBackgroundTaskQueue?() {
            handover = FlutterBasicMessageChannel(
                name: "io.rrmobile.recorder/handover", binaryMessenger: messenger, codec: FlutterStandardMessageCodec.sharedInstance(),
                taskQueue: queue
            )
        } else {
            handover = FlutterBasicMessageChannel(
                name: "io.rrmobile.recorder/handover", binaryMessenger: messenger, codec: FlutterStandardMessageCodec.sharedInstance()
            )
        }
        handover.setMessageHandler { [weak plugin] message, reply in
            // What cannot be read is dropped. The host asks for the whole subtree when its copy no longer fits.
            plugin?.handed(message)
            reply(nil)
        }
        plugin.handover = handover
    }

    /// The engine is destroyed: the guest leaves (rule 4).
    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        handover?.setMessageHandler(nil)
        handover = nil
        control = nil
        onMain { self.leave() }
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "join":
            // Dart starts anew after a hot restart with the same engine: the guest it had left with it.
            leave()
            let guest = GuestHost.join(listener)
            lock.lock()
            joined = guest
            lock.unlock()
            looks = 0
            look()
            result(["idBase": guest.idBase, "recording": guest.recording as Any? ?? NSNull()] as [String: Any])
        case "leave":
            leave()
            result(nil)
        case "setScreenName":
            if let name = call.arguments as? String { RRMobile.setScreenName(name) }
            result(nil)
        case "addCustomEvent":
            let arguments = call.arguments as? [Any] ?? []
            if let tag = arguments.first as? String { RRMobile.addCustomEvent(tag, payload: Values.json(arguments.count > 1 ? arguments[1] : nil)) }
            result(nil)
        case "addAnnotation":
            if let annotation = RRMobileRecorderPlugin.annotation(call.arguments) { RRMobile.addAnnotation(annotation) }
            result(nil)
        case "takeFullSnapshot":
            RRMobile.takeFullSnapshot(isCheckout: call.arguments as? Bool == true)
            result(nil)
        case "plugin":
            let arguments = call.arguments as? [Any] ?? []
            if let name = arguments.first as? String { guest?.plugin(name, payload: Values.json(arguments.count > 1 ? arguments[1] : nil)) }
            result(nil)
        case "webView":
            let arguments = call.arguments as? [String: Any]
            guard let guest, let viewId = (arguments?["view"] as? NSNumber)?.intValue,
                  let options = RRMobileRecorderPlugin.webOptions(arguments?["options"])
            else {
                result(false)
                return
            }
            prepare(guest, viewId, box: RRMobileRecorderPlugin.box(arguments?["box"]), options, tries: RRMobileRecorderPlugin.nativeTries, result)
        case "webViewGone":
            if let viewId = (call.arguments as? NSNumber)?.intValue, let view = found[viewId]?.view { guest?.forgetWebView(in: view) }
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    /// Main thread. Has the host record the pages of the web view Flutter made for `viewId`, and answers
    /// Dart when it does, so the app loads the first page after that (rule 52). Flutter may still be
    /// making the view: it is looked for again, for two seconds.
    private func prepare(_ guest: Guest, _ viewId: Int, box: CGRect?, _ options: WebViewOptions, tries: Int, _ result: @escaping FlutterResult) {
        guard self.guest === guest else {
            result(false)
            return
        }
        if let flutterView = registrar?.viewController.flatMap({ $0.isViewLoaded ? $0.view : nil }) {
            var view = found[viewId]?.view
            if let kept = view, !kept.isDescendant(of: flutterView) { view = nil }
            if view == nil {
                view = RRMobileRecorderPlugin.nativeView(viewId, box: box, in: flutterView, not: found.values.compactMap { $0.view.map(ObjectIdentifier.init) })
                found[viewId] = view.map { Found(view: $0) }
            }
            if let view, guest.prepareWebView(in: view, options: options) {
                result(true)
                return
            }
        }
        guard tries > 0 else {
            result(false)
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + RRMobileRecorderPlugin.lookAgain) { [weak self] in
            guard let self else {
                result(false)
                return
            }
            self.prepare(guest, viewId, box: box, options, tries: tries - 1, result)
        }
    }

    // MARK: What the host tells the guest. Both go to Dart on the main thread.

    private func recordingChanged(_ options: [String: Any]?) {
        control?.invokeMethod("recording", arguments: options)
        if options != nil {
            looks = 0
            look()
        }
    }

    private func treeWanted() {
        onMain { self.control?.invokeMethod("treeWanted", arguments: nil) }
    }

    // MARK: The hand-over

    private var guest: Guest? {
        lock.lock()
        defer { lock.unlock() }
        return joined
    }

    /// One message of the hand-over, on the channel's background queue.
    private func handed(_ message: Any?) {
        guard let list = message as? [Any], let kind = (list.first as? NSNumber)?.intValue, let guest else { return }
        switch kind {
        case RRMobileRecorderPlugin.tree:
            let node = Values.json(list.count > 1 ? list[1] : nil)
            guest.tree(node == .null ? nil : node, toolkit: list.count > 2 ? list[2] as? String ?? "" : "")
            // A subtree with no view to show it in: the view was made after the guest joined.
            lock.lock()
            let missing = !hasView
            lock.unlock()
            if missing {
                DispatchQueue.main.async {
                    self.looks = 0
                    self.look()
                }
            }
        case RRMobileRecorderPlugin.change:
            guard list.count > 1 else { return }
            let data = Values.json(list[1])
            if case .object = data { guest.change(data) }
        case RRMobileRecorderPlugin.natives:
            let list = (list.count > 1 ? list[1] as? [Any] : nil)?.compactMap { $0 as? [String: Any] } ?? []
            DispatchQueue.main.async {
                self.named = list
                self.namedCount += 1
                self.tellNatives(self.namedCount, tries: RRMobileRecorderPlugin.nativeTries)
            }
        default:
            break
        }
    }

    // MARK: Native views inside the Flutter screen

    /// Main thread. Tells the host which native views are inside the Flutter screen (rules 32 and
    /// 41). A native view Flutter has not put on the screen yet is looked for again.
    private func tellNatives(_ count: Int, tries: Int) {
        guard count == namedCount, let guest else { return }
        guard let flutterView = registrar?.viewController.flatMap({ $0.isViewLoaded ? $0.view : nil }) else { return }
        var views: [GuestNativeView] = []
        var used: [ObjectIdentifier] = []
        var signature = ""
        var missing = false
        for item in named {
            guard let id = (item["id"] as? NSNumber)?.intValue, let viewId = (item["view"] as? NSNumber)?.intValue else { continue }
            var view = found[viewId]?.view
            if let kept = view, !kept.isDescendant(of: flutterView) { view = nil }
            if view == nil {
                view = RRMobileRecorderPlugin.nativeView(viewId, box: RRMobileRecorderPlugin.box(item["box"]), in: flutterView, not: used)
                found[viewId] = view.map { Found(view: $0) }
            }
            guard let view else {
                missing = true
                continue
            }
            used.append(ObjectIdentifier(view))
            let mask = (item["mask"] as? NSNumber)?.boolValue
            let ignore = (item["ignore"] as? NSNumber)?.boolValue ?? false
            let web = RRMobileRecorderPlugin.webOptions(item["web"])
            views.append(GuestNativeView(id: id, view: view, mask: mask, ignore: ignore, web: web))
            signature += "\(id) \(ObjectIdentifier(view).hashValue) \(String(describing: mask)) \(ignore) \(String(describing: web));"
        }
        // Dart names the views again whenever one moved. The host hears of it only when which views they are changed.
        if signature != told {
            told = signature
            guest.setNativeViews(views)
        }
        if missing, tries > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + RRMobileRecorderPlugin.lookAgain) { [weak self] in
                self?.tellNatives(count, tries: tries - 1)
            }
        }
    }

    /// The native view Flutter shows for the platform view `id`. Flutter puts each inside two views
    /// of its own in the Flutter view, and names it by its ID. A view whose name the app changed
    /// is found by its box in the Flutter view (rule 32).
    private static func nativeView(_ id: Int, box: CGRect?, in flutterView: UIView, not used: [ObjectIdentifier]) -> UIView? {
        var embedded: [UIView] = []
        for clip in flutterView.subviews {
            for interceptor in clip.subviews {
                embedded.append(contentsOf: interceptor.subviews)
            }
        }
        let name = "platform_view[\(id)]"
        if let view = embedded.first(where: { $0.accessibilityIdentifier == name }) { return view }
        guard let box else { return nil }
        return embedded.first { view in
            // A view that still has Flutter's name is another platform view.
            guard !used.contains(ObjectIdentifier(view)), view.accessibilityIdentifier?.hasPrefix("platform_view[") != true else { return false }
            let frame = view.convert(view.bounds, to: flutterView)
            return abs(frame.minX - box.minX) <= 1 && abs(frame.minY - box.minY) <= 1
                && abs(frame.width - box.width) <= 1 && abs(frame.height - box.height) <= 1
        }
    }

    private static func box(_ value: Any?) -> CGRect? {
        guard let numbers = value as? [NSNumber], numbers.count == 4 else { return nil }
        return CGRect(x: numbers[0].doubleValue, y: numbers[1].doubleValue, width: numbers[2].doubleValue, height: numbers[3].doubleValue)
    }

    private static func webOptions(_ value: Any?) -> WebViewOptions? {
        guard let map = value as? [String: Any], let origins = map["allowedOrigins"] as? [String] else { return nil }
        return WebViewOptions(
            allowedOrigins: origins,
            scriptUrl: map["scriptUrl"] as? String,
            scriptIntegrity: map["scriptIntegrity"] as? String,
            keepDataUrls: (map["keepDataUrls"] as? NSNumber)?.boolValue ?? false
        )
    }

    /// Finds the native view that shows this engine and tells the host (rule 20). Main thread.
    private func look() {
        guard let guest else { return }
        let controller = registrar?.viewController
        let view: UIView? = controller.flatMap { $0.isViewLoaded ? $0.view : nil }
        lock.lock()
        hasView = view != nil
        lock.unlock()
        guest.setView(view)
        guard view == nil, !looking, looks < RRMobileRecorderPlugin.lookLimit else { return }
        // The app gives the engine its view controller after the plugins are registered.
        looking = true
        looks += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + RRMobileRecorderPlugin.lookAgain) { [weak self] in
            guard let self else { return }
            self.looking = false
            self.lock.lock()
            let missing = !self.hasView
            self.lock.unlock()
            if missing { self.look() }
        }
    }

    private func leave() {
        lock.lock()
        let leaving = joined
        joined = nil
        hasView = false
        lock.unlock()
        named = []
        namedCount += 1
        found = [:]
        told = ""
        leaving?.leave()
    }

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }

    private static func annotation(_ value: Any?) -> Annotation? {
        guard let map = value as? [String: Any] else { return nil }
        let text = map["text"] as? String
        switch map["type"] as? String {
        case "caption": return .caption(text)
        case "timelineMarker": return text.flatMap { $0.isEmpty ? nil : .timelineMarker($0) }
        default: return nil
        }
    }
}
