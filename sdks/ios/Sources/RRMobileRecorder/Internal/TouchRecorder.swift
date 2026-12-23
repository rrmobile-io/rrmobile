import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Sees every touch of one window and takes none (specs/platforms/ios.md#touches). It never recognizes a
/// gesture, cancels and delays no touch, and runs alongside every other recognizer.
final class TouchObserver: UIGestureRecognizer, UIGestureRecognizerDelegate {
    enum Phase {
        case began, moved, ended, cancelled
    }

    var onTouches: ((Set<UITouch>, Phase) -> Void)?

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        requiresExclusiveTouchType = false
        delegate = self
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouches?(touches, .began)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouches?(touches, .moved)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouches?(touches, .ended)
        failWhenAllTouchesAreGone(event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouches?(touches, .cancelled)
        failWhenAllTouchesAreGone(event)
    }

    /// Fails once the last finger is up or taken away: by then every touch has been seen. A recognizer
    /// that requires this one to fail, as React Native's touch handler requires of every recognizer
    /// outside its view, would otherwise wait for it. After a cancelled touch UIKit does not always fail
    /// a recognizer left possible, and the one waiting is never reset and takes no touch again.
    private func failWhenAllTouchesAreGone(_ event: UIEvent) {
        guard state == .possible else { return }
        let touches = event.allTouches?.filter { $0.gestureRecognizers?.contains(self) == true } ?? []
        if touches.allSatisfy({ $0.phase == .ended || $0.phase == .cancelled }) {
            state = .failed
        }
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func shouldRequireFailure(of otherGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func shouldBeRequiredToFail(by otherGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}

/// Records touches: gives each finger its number, takes positions no more often than the sampling
/// allows and collects them. Main thread only.
final class TouchRecorder {
    struct Output {
        /// A finger went down, came up or was taken away.
        var touch: (TouchInteraction, CGPoint, _ pointerType: Int, _ finger: Int, _ timestamp: Int64) -> Void
        /// Where the fingers went, oldest first.
        var moves: ([TouchPosition], _ timestamp: Int64) -> Void
        /// A finger did something, so the UI may be about to change.
        var activity: () -> Void
    }

    // rrweb's PointerTypes.
    static let mouse = 0
    static let pen = 1
    static let finger = 2

    private let sampling: Sampling
    private let output: Output
    private let now: () -> Int64
    private var observers: [(window: UIWindow, observer: TouchObserver)] = []
    /// Where the key window is on the screen. Touches are measured from its top left corner.
    private var keyOrigin = CGPoint.zero

    /// The touches that are down, at the place of the number the format gives each.
    private var fingers: [ObjectIdentifier?] = []
    private var lastMoveAt: [Int: Int64] = [:]
    private var positions: [TouchPosition] = []
    private var collectingSince: Int64 = 0
    /// The touches that began on the view of a guest. The guest hands those over itself, so they are
    /// not recorded here (feature spec 012, rule 23).
    private var guestTouches: Set<ObjectIdentifier> = []

    init(sampling: Sampling, output: Output, now: @escaping () -> Int64 = Recorder.now) {
        self.sampling = sampling
        self.output = output
        self.now = now
    }

    /// True while positions wait to be emitted.
    var isCollecting: Bool { !positions.isEmpty }

    /// Puts an observer on every window of `windows` that has none, and takes it off windows that are gone.
    func attach(to windows: [UIWindow], key: UIWindow) {
        keyOrigin = key.frame.origin
        if observers.count == windows.count, zip(observers, windows).allSatisfy({ $0.window === $1 }) { return }
        observers.removeAll { entry in
            guard !windows.contains(where: { $0 === entry.window }) else { return false }
            entry.window.removeGestureRecognizer(entry.observer)
            return true
        }
        for window in windows where !observers.contains(where: { $0.window === window }) {
            let observer = TouchObserver()
            observer.onTouches = { [weak self, weak window] touches, phase in
                guard let self, let window else { return }
                let own = touches.filter { !self.isGuests($0, phase) }
                guard !own.isEmpty else {
                    self.output.activity()
                    return
                }
                self.handle(own.map { touch in
                    (ObjectIdentifier(touch), touch.location(in: window), TouchRecorder.pointerType(of: touch), window.frame.origin)
                }, phase)
            }
            window.addGestureRecognizer(observer)
            observers.append((window, observer))
        }
        observers.sort { first, second in
            (windows.firstIndex { $0 === first.window } ?? 0) < (windows.firstIndex { $0 === second.window } ?? 0)
        }
    }

    /// True for a touch that began on the view of a guest, from when it goes down until it is gone.
    private func isGuests(_ touch: UITouch, _ phase: TouchObserver.Phase) -> Bool {
        let key = ObjectIdentifier(touch)
        switch phase {
        case .began:
            guard Guests.shared.owns(touch.view) else { return false }
            guestTouches.insert(key)
            return true
        case .moved:
            return guestTouches.contains(key)
        case .ended, .cancelled:
            return guestTouches.remove(key) != nil
        }
    }

    func detachAll() {
        for entry in observers { entry.window.removeGestureRecognizer(entry.observer) }
        observers.removeAll()
        fingers.removeAll()
        positions.removeAll()
        lastMoveAt.removeAll()
        guestTouches.removeAll()
    }

    /// Emits the collected positions once they have been collected for long enough.
    func tick() {
        if !positions.isEmpty, now() - collectingSince >= Int64(sampling.touchMoveCallback) { flushMoves() }
    }

    static func pointerType(of touch: UITouch) -> Int {
        switch touch.type {
        case .pencil: return pen
        case .indirectPointer, .indirect: return mouse
        default: return finger
        }
    }

    /// - Parameter touches: each touch, where it is in its window, what it is, and where its window is on the screen.
    func handle(_ touches: [(touch: ObjectIdentifier, location: CGPoint, pointerType: Int, windowOrigin: CGPoint)], _ phase: TouchObserver.Phase) {
        let time = now()
        output.activity()
        for touch in touches {
            let point = CGPoint(x: touch.location.x + touch.windowOrigin.x - keyOrigin.x, y: touch.location.y + touch.windowOrigin.y - keyOrigin.y)
            switch phase {
            case .began:
                guard !fingers.contains(touch.touch) else { continue }
                let finger = take(touch.touch)
                output.touch(.touchStart, point, touch.pointerType, finger, time)
            case .moved:
                guard let every = sampling.touchMove, let finger = fingers.firstIndex(of: touch.touch) else { continue }
                if let last = lastMoveAt[finger], time - last < Int64(every) { continue }
                lastMoveAt[finger] = time
                if positions.isEmpty { collectingSince = time }
                positions.append(TouchPosition(point: point, at: time, finger: finger))
            case .ended, .cancelled:
                guard let finger = fingers.firstIndex(of: touch.touch) else { continue }
                // Where the finger went comes before the event that says it left.
                flushMoves()
                output.touch(phase == .ended ? .touchEnd : .touchCancel, point, touch.pointerType, finger, time)
                fingers[finger] = nil
                lastMoveAt[finger] = nil
            }
        }
        while let last = fingers.last, last == nil { fingers.removeLast() }
    }

    /// The lowest number that no finger on the screen has.
    private func take(_ touch: ObjectIdentifier) -> Int {
        if let free = fingers.firstIndex(of: nil) {
            fingers[free] = touch
            return free
        }
        fingers.append(touch)
        return fingers.count - 1
    }

    private func flushMoves() {
        guard !positions.isEmpty else { return }
        let batch = positions
        positions.removeAll()
        output.moves(batch, now())
    }
}
