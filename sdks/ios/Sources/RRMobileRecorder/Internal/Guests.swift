import os
import UIKit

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
    private static let log = Logger(subsystem: "io.rrmobile", category: "recorder")

    private let lock = NSLock()
    private var joined: [Guest] = []
    private var count = 0
    private var recording: Recorder.Session?
    // Main thread only.
    private var warned = false
    private var noGuestSince: CFTimeInterval?
    private var warnedHidden = false
    private var flutter: [ObjectIdentifier: Bool] = [:]

    /// For the next recording, when a guest's code starts it. Main thread.
    var next: Description?

    private func locked<T>(_ work: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return work()
    }

    // MARK: The guest's calls

    func join(_ listener: GuestListener) -> Guest {
        // Main thread, as the warning is.
        noGuestSince = nil
        return locked {
            count += 1
            let guest = Guest(idBase: count * Guests.idRange, listener: listener)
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
        if let recording { Recorder.shared.guestLeft(guest, in: recording) }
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

    // MARK: The host's reading. Main thread.

    /// The guest that `view` shows.
    func guest(of view: UIView) -> Guest? {
        locked {
            guard !joined.isEmpty else { return nil }
            return joined.first { $0.view === view }
        }
    }

    /// True while there is a guest at all: a reading with none looks for no Flutter view.
    var isEmpty: Bool { locked { joined.isEmpty } }

    /// True for a view that shows Flutter. One with no guest is a placeholder (rule 10): nothing inside
    /// it says what Flutter drew.
    func isFlutter(_ view: UIView) -> Bool {
        let kind: AnyClass = type(of: view)
        let key = ObjectIdentifier(kind)
        if let known = flutter[key] { return known }
        var current: AnyClass? = kind
        var found = false
        while let known = current, known != UIView.self {
            if NSStringFromClass(known) == "FlutterView" {
                found = true
                break
            }
            current = known.superclass()
        }
        flutter[key] = found
        return found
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
                if joined.contains(where: { $0.view === view && !$0.hidden }) { return true }
                current = view.superview
            }
            return false
        }
    }

    /// One warning, when a Flutter view has been recorded with no guest for five seconds (rule 10). A
    /// recording that native code starts sees the view before Dart has attached.
    func warnNoGuest() {
        guard !warned else { return }
        let now = CACurrentMediaTime()
        let since = noGuestSince ?? now
        noGuestSince = since
        guard now - since >= Guests.noGuest else { return }
        warned = true
        Guests.log.warning("A Flutter view is recorded as a placeholder: call RRMobile.attach() in Dart to record what it shows.")
    }

    /// One warning, the first time a guest's view is hidden by a mask or an ignore of this SDK's.
    func warnHidden() {
        guard !warnedHidden else { return }
        warnedHidden = true
        Guests.log.warning("A Flutter view under a mask or an ignore marker of the iOS SDK is recorded as a placeholder: put the markers in Dart.")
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
