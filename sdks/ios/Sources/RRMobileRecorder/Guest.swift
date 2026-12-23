import UIKit

/// What the host tells a guest. A system programming interface for rrmobile's own Flutter packages:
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

/// A toolkit that draws its own screens inside a native view and reads them itself, such as Flutter.
/// The native recorder is its host: it owns the recording and makes every event (feature spec 012,
/// rule 2). The guest hands over what its view shows, already masked.
@_spi(Guest)
public final class Guest: @unchecked Sendable {
    /// Added to every wireframe ID the guest makes, so its IDs never meet the host's (rule 21).
    public let idBase: Int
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

    init(idBase: Int, listener: GuestListener) {
        self.idBase = idBase
        self.listener = listener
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

    /// Any thread. What a record plugin that runs in the guest observed (rule 26).
    public func plugin(_ name: String, payload: JSONValue) { Guests.shared.plugin(name, payload) }

    /// Main thread. The guest leaves: its view is a placeholder from the next reading on (rule 10).
    public func leave() { Guests.shared.leave(self) }
}

/// Where a guest joins the native recorder.
@_spi(Guest)
public enum GuestHost {
    /// Main thread. The guest is in every recording from now on, until it leaves.
    public static func join(_ listener: GuestListener) -> Guest { Guests.shared.join(listener) }

    /// Main thread. Runs `start`, in which the guest's own code starts a recording: its meta event then
    /// names `platform` and not `ios` (rule 48). `appVersion` and `appBuild` win over what the platform
    /// says, when given (rule 50).
    public static func starting<T>(platform: String, appVersion: String?, appBuild: String?, _ start: () -> T) -> T {
        Guests.shared.next = Guests.Description(platform: platform, appVersion: appVersion, appBuild: appBuild)
        defer { Guests.shared.next = nil }
        return start()
    }
}
