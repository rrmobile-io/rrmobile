import UIKit

/// What the host tells a guest. A system programming interface for rrmobile's own Flutter packages,
/// and for its Kotlin Multiplatform SDK through the Objective-C face (`Face.swift`):
/// `@_spi(Guest) import RRMobileRecorder` (feature spec 012, rule 3). It is not part of the SDK's API
/// and changes without notice.
@_spi(Guest)
public protocol GuestListener: AnyObject {
    /// Main thread. A recording started: `options` holds its options that are data (rule 30), as
    /// numbers, strings, lists and maps. Nil when the recording stopped. A guest hands over its whole
    /// subtree after each start.
    func recordingChanged(_ options: [String: Any]?)

    /// Any thread. The host's copy of the guest's subtree is of no use: hand over the whole subtree again.
    func treeWanted()
}

/// What a guest's toolkit asks of the host, said once when the guest joins
/// (specs/platforms/ios.md#a-guest, rules 20 to 22). The defaults are Flutter's.
@_spi(Guest)
public struct GuestTraits: Sendable {
    /// The toolkit's name: the label of the placeholder that stands for the guest's view while a mask or
    /// an ignore of the host's hides it.
    public var label: String
    /// True when the host records the touches on the guest's view as it records any touch, and finds
    /// the wireframe under each in its copy of the guest's subtree. False when the guest hands its
    /// touches over itself.
    public var hostRecordsTouches: Bool

    public init(label: String = "flutter", hostRecordsTouches: Bool = false) {
        self.label = label
        self.hostRecordsTouches = hostRecordsTouches
    }
}

/// A toolkit that draws its own screens inside a native view and reads them itself, such as Flutter.
/// The native recorder is its host: it owns the recording and makes every event (feature spec 012,
/// rule 2). The guest hands over what its view shows, already masked.
@_spi(Guest)
public final class Guest: @unchecked Sendable {
    /// Added to every wireframe ID the guest makes, so its IDs never meet the host's (rule 21).
    public let idBase: Int
    public let traits: GuestTraits
    weak var listener: GuestListener?

    // Guarded by `Guests.shared`.
    weak var view: UIView?
    /// True once the guest handed over a subtree in the active recording.
    var hasTree = false
    /// When the host began to wait for that subtree.
    var waitSince: CFTimeInterval?
    /// Where `view` starts in the root wireframe, in points, at the host's last reading.
    var origin = CGPoint.zero
    /// True while a mask or an ignore of the host's hides what the guest shows (rule 20).
    var hidden = false
    var left = false

    // Main thread only.
    /// The native views inside what the guest shows, as the guest last named them.
    var natives: [GuestNativeView] = []
    /// The web views among `natives` whose pages are recorded, by the ID of their wireframe.
    var webs: [Int: Guests.Web] = [:]
    /// The web views the guest prepared, which it has not named among `natives` yet.
    var prepared: [ObjectIdentifier: Guests.Prepared] = [:]

    init(idBase: Int, listener: GuestListener, traits: GuestTraits = GuestTraits()) {
        self.idBase = idBase
        self.listener = listener
        self.traits = traits
    }

    /// Main thread. The options that are data of the active recording, or nil when none is active.
    public var recording: [String: Any]? { Guests.shared.options() }

    /// Main thread. The native view that shows the guest, or nil while it has none.
    public func setView(_ view: UIView?) { Guests.shared.setView(view, of: self) }

    /// Any thread. The guest's whole subtree: `node` is a `view` wireframe with everything inside it,
    /// in the shape of specs/format/wireframes.md, placed at 0, 0 of the guest's view. Nil when the
    /// guest shows nothing. `toolkit` is the guest's part of the meta event's `toolkit`.
    public func tree(_ node: JSONValue?, toolkit: String) { Guests.shared.tree(node, toolkit: toolkit, of: self) }

    /// Any thread. The `data` of one incremental event about the guest's subtree, as
    /// specs/format/events.md defines it: a UI change, a scroll, an input, a touch interaction or a
    /// touch move. The places of touches are measured in the guest's view.
    public func change(_ data: JSONValue) { Guests.shared.change(data, of: self) }

    /// Main thread. The native views inside what the guest shows, all of them: the list replaces the one
    /// before. The host reads each by its own rules and puts what it finds inside the guest's wireframe
    /// with `GuestNativeView.id` (feature spec 012, rule 33).
    public func setNativeViews(_ views: [GuestNativeView]) { Guests.shared.setNativeViews(views, of: self) }

    /// Main thread. Has the pages of the first web view inside `view` recorded from now on, with or
    /// without a recording, before the guest names the view in `setNativeViews`: a page that starts to
    /// load after this call is recorded from its start (feature spec 012, rule 52). Its events wait for
    /// the guest to name the view. False when `view` holds no web view yet.
    public func prepareWebView(in view: UIView, options: WebViewOptions) -> Bool {
        Guests.shared.prepareWebView(in: view, options: options, of: self)
    }

    /// Main thread. The guest no longer shows the web view inside `view`, which it prepared and has not named.
    public func forgetWebView(in view: UIView) { Guests.shared.forgetWebView(in: view, of: self) }

    /// Any thread. What a record plugin that runs in the guest observed (rule 26).
    public func plugin(_ name: String, payload: JSONValue) { Guests.shared.plugin(name, payload) }

    /// Main thread. The guest leaves: its view is a placeholder from the next reading on (rule 10).
    public func leave() { Guests.shared.leave(self) }
}

/// A native view inside what a guest shows (feature spec 012, rules 31 to 44).
@_spi(Guest)
public struct GuestNativeView {
    /// The ID of the guest's wireframe that stands for the view: a `view`, or a `web` when `web` is given.
    public let id: Int
    /// The native view.
    public let view: UIView
    /// What the guest's markers around the view say about masking: true to mask, false to unmask, nil
    /// for neither (rule 35).
    public let mask: Bool?
    /// True when a marker of the guest's ignores the inputs inside the view (rule 35).
    public let ignore: Bool
    /// Not nil for a web view to record: the pages of the first web view inside `view` are recorded with
    /// these options, and nothing else inside it is read (rule 42).
    public let web: WebViewOptions?

    public init(id: Int, view: UIView, mask: Bool? = nil, ignore: Bool = false, web: WebViewOptions? = nil) {
        self.id = id
        self.view = view
        self.mask = mask
        self.ignore = ignore
        self.web = web
    }
}

/// Where a guest joins the native recorder.
@_spi(Guest)
public enum GuestHost {
    /// Main thread. The guest is in every recording from now on, until it leaves.
    public static func join(_ listener: GuestListener, traits: GuestTraits = GuestTraits()) -> Guest {
        Guests.shared.join(listener, traits: traits)
    }

    /// Main thread. Runs `start`, in which the guest's own code starts a recording: its meta event then
    /// names `platform` and not `ios` (rule 48). `appVersion` and `appBuild` win over what the platform
    /// says, when given (rule 50).
    public static func starting<T>(platform: String, appVersion: String?, appBuild: String?, _ start: () -> T) -> T {
        Guests.shared.next = Guests.Description(platform: platform, appVersion: appVersion, appBuild: appBuild)
        defer { Guests.shared.next = nil }
        return start()
    }
}
