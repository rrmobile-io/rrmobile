import os
import UIKit
import WebKit

/// The guests that joined (feature spec 012, rule 4), and the recording they are in. A guest outlives
/// a recording: it is in each one that starts while it is here.
final class Guests: @unchecked Sendable {
    static let shared = Guests()

    /// What the code that starts a recording for a guest says about it.
    struct Description {
        let platform: String
        let appVersion: String?
        let appBuild: String?
    }

    private static let idRange = 1_000_000_000
    private static let wait: CFTimeInterval = 0.3
    private static let noGuest: CFTimeInterval = 5
    /// How long a web view to record may take to appear inside its native view before that is reported.
    private static let webWait: CFTimeInterval = 2
    private static let log = Logger(subsystem: "io.rrmobile", category: "recorder")

    private let lock = NSLock()
    private var joined: [Guest] = []
    private var count = 0
    private var recording: Recorder.Session?
    // Main thread only.
    private var warned: Set<String> = []
    private var noGuestSince: CFTimeInterval?
    private var warnedHidden: Set<String> = []
    private var toolkits: [ObjectIdentifier: String] = [:]

    /// For the next recording, when a guest's code starts it. Main thread.
    var next: Description?

    private func locked<T>(_ work: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return work()
    }

    // MARK: The guest's calls

    func join(_ listener: GuestListener, traits: GuestTraits = GuestTraits()) -> Guest {
        // Main thread, as the warning is.
        noGuestSince = nil
        return locked {
            count += 1
            let guest = Guest(idBase: count * Guests.idRange, listener: listener, traits: traits)
            joined.append(guest)
            return guest
        }
    }

    func leave(_ guest: Guest) {
        let recording: Recorder.Session? = locked {
            guard !guest.left else { return nil }
            guest.left = true
            guest.view = nil
            joined.removeAll { $0 === guest }
            return self.recording
        }
        guest.natives = []
        for web in guest.webs.values { stop(web) }
        guest.webs.removeAll()
        for prepared in guest.prepared.values { prepared.handle.stop() }
        guest.prepared.removeAll()
        if let recording { Recorder.shared.guestLeft(guest, in: recording) }
    }

    /// Main thread.
    func setNativeViews(_ views: [GuestNativeView], of guest: Guest) {
        guard !locked({ guest.left }) else { return }
        guest.natives = views
        // The pages of a web view that is no longer named, or named with other options, are no longer
        // recorded (feature spec 012, rule 43).
        var named: [Int: GuestNativeView] = [:]
        for view in views where view.web != nil { named[view.id] = view }
        for (id, web) in guest.webs {
            if let now = named[id], now.view === web.native.view, now.web == web.native.web { continue }
            stop(web)
            guest.webs[id] = nil
        }
        let now = CACurrentMediaTime()
        for (id, view) in named where guest.webs[id] == nil {
            let web = Web(native: view, since: now)
            guest.webs[id] = web
            find(web, of: guest)
        }
        if let recording = locked({ self.recording }) { Recorder.shared.guestsChanged(recording) }
    }

    func setView(_ view: UIView?, of guest: Guest) {
        let recording: Recorder.Session? = locked {
            guard !guest.left, guest.view !== view else { return nil }
            guest.view = view
            return self.recording
        }
        if let recording { Recorder.shared.guestsChanged(recording) }
    }

    func options() -> [String: Any]? {
        locked { recording }.map { Recorder.guestOptions($0.options) }
    }

    func tree(_ node: JSONValue?, toolkit: String, of guest: Guest) {
        guard let recording = active(for: guest) else { return }
        Recorder.shared.guestTree(guest, node, toolkit: toolkit, in: recording)
        // After the subtree is on its way, so the first reading that waited for it finds it there.
        locked { guest.hasTree = true }
    }

    func change(_ data: JSONValue, of guest: Guest) {
        guard let recording = active(for: guest) else { return }
        let origin = locked { guest.origin }
        Recorder.shared.guestChange(guest, data, origin: origin, in: recording)
    }

    func plugin(_ name: String, _ payload: JSONValue) {
        guard let recording = locked({ self.recording }) else { return }
        Recorder.shared.guestPlugin(name, payload, in: recording)
    }

    /// The recording a guest that has not left hands things to. What it hands over while none runs is dropped.
    private func active(for guest: Guest) -> Recorder.Session? {
        locked { guest.left ? nil : recording }
    }

    // MARK: Web views inside what a guest shows (feature spec 012, rule 42). Main thread.

    /// A web view inside what a guest shows, whose pages are recorded.
    final class Web {
        let native: GuestNativeView
        let since: CFTimeInterval
        weak var view: WKWebView?
        var handle: WebViewHandle?
        var reported = false

        init(native: GuestNativeView, since: CFTimeInterval) {
            self.native = native
            self.since = since
        }
    }

    /// A web view the guest had recorded before it named it (feature spec 012, rule 52): no wireframe
    /// of the guest's stands for it yet.
    final class Prepared {
        weak var view: WKWebView?
        let options: WebViewOptions
        let handle: WebViewHandle
        /// When a reading first saw it unnamed while the guest's subtree was here, or 0.
        var since: CFTimeInterval = 0

        init(view: WKWebView, options: WebViewOptions, handle: WebViewHandle) {
            self.view = view
            self.options = options
            self.handle = handle
        }
    }

    /// Main thread.
    func prepareWebView(in view: UIView, options: WebViewOptions, of guest: Guest) -> Bool {
        guard !locked({ guest.left }), let web = Guests.firstWebView(in: view) else { return false }
        // Named already: its pages are recorded.
        if webIds.object(forKey: web) != nil { return true }
        let key = ObjectIdentifier(web)
        if let prepared = guest.prepared[key], prepared.view === web, prepared.options == options { return true }
        guest.prepared[key] = Prepared(view: web, options: options, handle: WebViewRegistry.shared.record(web, options: options))
        return true
    }

    /// Main thread.
    func forgetWebView(in view: UIView, of guest: Guest) {
        guard let web = Guests.firstWebView(in: view) else { return }
        guest.prepared.removeValue(forKey: ObjectIdentifier(web))?.handle.stop()
    }

    /// Main thread. True for a web view a guest prepared and has not named: what its page sends waits,
    /// since the wireframe it belongs to is not known (rule 53).
    func holds(_ webView: WKWebView) -> Bool {
        let key = ObjectIdentifier(webView)
        return locked({ joined }).contains { $0.prepared[key]?.view === webView }
    }

    /// The wireframe of the guest's that stands for each recorded web view. Held weakly.
    private let webIds = NSMapTable<WKWebView, NSNumber>(keyOptions: .weakMemory, valueOptions: .strongMemory)

    /// The ID a web view's page events carry, when the web view is inside what a guest shows.
    func webId(_ webView: WKWebView) -> Int? {
        webIds.count == 0 ? nil : webIds.object(forKey: webView)?.intValue
    }

    /// In each reading that finds the guest's view. Starts recording the pages of the web views that
    /// could not be found before, and notes each one in `found`, blocked while the guest's own view is
    /// hidden: their pages are then not recorded, as those of a web view in a blocked view are not.
    func readWebs(_ guest: Guest, hidden: Bool, into found: inout [ObjectIdentifier: Bool]) {
        guard !guest.webs.isEmpty || !guest.prepared.isEmpty else { return }
        let now = CACurrentMediaTime()
        if !guest.prepared.isEmpty {
            let hasTree = locked { guest.hasTree }
            for (key, prepared) in guest.prepared {
                guard prepared.view != nil else {
                    guest.prepared[key] = nil
                    continue
                }
                // A prepared web view the guest does not name within two seconds of its subtree is one
                // it does not record, such as one inside a block marker: its pages are not recorded.
                if hidden {
                    found[key] = true
                } else if !hasTree {
                    prepared.since = 0
                } else {
                    if prepared.since == 0 { prepared.since = now }
                    if now - prepared.since >= Guests.webWait { found[key] = true }
                }
            }
        }
        for web in guest.webs.values {
            if web.handle == nil { find(web, of: guest) }
            if let view = web.view {
                found[ObjectIdentifier(view)] = hidden
            } else if !web.reported, now - web.since >= Guests.webWait {
                web.reported = true
                WebViewRegistry.shared.report(.webView("RRWebView: no web view was found inside the native view, so its pages are not recorded"))
            }
        }
    }

    /// The first web view inside the native view, and the recording of its pages.
    private func find(_ web: Web, of guest: Guest) {
        guard let options = web.native.web, let view = Guests.firstWebView(in: web.native.view) else { return }
        web.view = view
        webIds.setObject(NSNumber(value: web.native.id), forKey: view)
        // One the guest prepared with the same options is recorded already, and stays so (rule 52).
        if let prepared = guest.prepared.removeValue(forKey: ObjectIdentifier(view)), prepared.view === view, prepared.options == options {
            web.handle = prepared.handle
        } else {
            web.handle = WebViewRegistry.shared.record(view, options: options)
        }
    }

    private func stop(_ web: Web) {
        web.handle?.stop()
        if let view = web.view { webIds.removeObject(forKey: view) }
    }

    private static func firstWebView(in view: UIView) -> WKWebView? {
        if let webView = view as? WKWebView { return webView }
        for sub in view.subviews {
            if let found = firstWebView(in: sub) { return found }
        }
        return nil
    }

    // MARK: The host's reading. Main thread.

    /// The guest that `view` shows.
    func guest(of view: UIView) -> Guest? {
        locked {
            guard !joined.isEmpty else { return nil }
            return joined.first { $0.view === view }
        }
    }

    /// True while there is a guest at all.
    var isEmpty: Bool { locked { joined.isEmpty } }

    /// The classes by which the host knows a view that a guest's toolkit draws in, and the toolkit's
    /// name. Flutter's is `FlutterView`. Compose Multiplatform's is `CMPContainerView`, the class its
    /// own Objective-C code gives the view that holds a Compose screen, and the one that holds its
    /// dialogs and popups.
    private static let toolkitClasses = ["FlutterView": "flutter", "CMPContainerView": "compose"]

    /// The name of the guest's toolkit that draws in `view`, or nil for any other view. A view of such
    /// a toolkit with no guest is a placeholder (rule 10): nothing inside it says what the toolkit drew.
    func toolkit(of view: UIView) -> String? {
        let kind: AnyClass = type(of: view)
        let key = ObjectIdentifier(kind)
        if let known = toolkits[key] { return known.isEmpty ? nil : known }
        var current: AnyClass? = kind
        var found = ""
        while let known = current, known != UIView.self {
            if let name = Guests.toolkitClasses[NSStringFromClass(known)] {
                found = name
                break
            }
            current = known.superclass()
        }
        toolkits[key] = found
        return found.isEmpty ? nil : found
    }

    /// What the reading found out about a guest's view: where it is, and whether it is hidden.
    func place(_ guest: Guest, origin: CGPoint, hidden: Bool) {
        locked {
            guest.origin = origin
            guest.hidden = hidden
        }
    }

    /// True for a touch on the view of a guest that shows: it is the guest's to hand over (rule 23).
    func owns(_ touched: UIView?) -> Bool {
        locked {
            guard !joined.isEmpty else { return false }
            var current = touched
            while let view = current {
                // A guest that leaves its touches to the host owns none (specs/platforms/ios.md, A guest, rule 22).
                if joined.contains(where: { $0.view === view && !$0.hidden && !$0.traits.hostRecordsTouches }) { return true }
                current = view.superview
            }
            return false
        }
    }

    /// One warning for each toolkit, when a view of it has been recorded with no guest for five seconds
    /// (rule 10). A recording that native code starts sees the view before the guest's code has attached.
    func warnNoGuest(_ toolkit: String) {
        guard !warned.contains(toolkit) else { return }
        let now = CACurrentMediaTime()
        let since = noGuestSince ?? now
        noGuestSince = since
        guard now - since >= Guests.noGuest else { return }
        warned.insert(toolkit)
        if toolkit == "compose" {
            Guests.log.warning("A Compose view is recorded as a placeholder: call RRMobile.attach() in Kotlin, and put RRMobileRoot around the screen, to record what it shows.")
        } else {
            Guests.log.warning("A Flutter view is recorded as a placeholder: call RRMobile.attach() in Dart to record what it shows.")
        }
    }

    /// One warning for each toolkit, the first time a guest's view is hidden by a mask or an ignore of
    /// this SDK's.
    func warnHidden(_ toolkit: String) {
        guard warnedHidden.insert(toolkit).inserted else { return }
        if toolkit == "compose" {
            Guests.log.warning("A Compose view under a mask or an ignore marker of the iOS SDK is recorded as a placeholder: put the markers in Compose.")
        } else {
            Guests.log.warning("A Flutter view under a mask or an ignore marker of the iOS SDK is recorded as a placeholder: put the markers in Dart.")
        }
    }

    /// True while the host waits for a guest that is on the screen and has handed over no subtree yet
    /// in this recording: for at most 300 ms for each guest, from the first time it is asked (feature
    /// spec 012, rule 18).
    func waiting() -> Bool {
        let now = CACurrentMediaTime()
        return locked {
            var waiting = false
            for guest in joined where !guest.hasTree {
                guard let view = guest.view, view.window != nil, !view.isHidden else { continue }
                let since = guest.waitSince ?? now
                guest.waitSince = since
                if now - since < Guests.wait { waiting = true }
            }
            return waiting
        }
    }

    // MARK: Recordings

    /// Main thread.
    func recordingStarted(_ started: Recorder.Session) {
        let guests: [Guest] = locked {
            recording = started
            joined.forEach {
                $0.hasTree = false
                $0.waitSince = nil
            }
            return joined
        }
        let options = Recorder.guestOptions(started.options)
        for guest in guests { guest.listener?.recordingChanged(options) }
    }

    /// Main thread.
    func recordingStopped(_ stopped: Recorder.Session) {
        let guests: [Guest]? = locked {
            guard recording === stopped else { return nil }
            recording = nil
            joined.forEach {
                $0.hasTree = false
                $0.waitSince = nil
            }
            return joined
        }
        for guest in guests ?? [] { guest.listener?.recordingChanged(nil) }
    }

    /// Any thread.
    func wantTree(_ guest: Guest) {
        guest.listener?.treeWanted()
    }
}
