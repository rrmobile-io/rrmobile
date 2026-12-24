import UIKit

/// The one recorder of the process (specs/api/recorder.md). It reads the UI on the main thread, does
/// everything else on one queue of its own, and calls `emit` one event at a time and in order.
final class Recorder: @unchecked Sendable {
    static let shared = Recorder()

    /// One recording, from `record` to `stop`.
    final class Session: @unchecked Sendable {
        let token: Int
        let options: RecordOptions
        let emit: @Sendable (Event, Bool) -> Void
        /// Called once when the recording has stopped, whoever stopped it.
        let onStop: (@Sendable () -> Void)?
        /// What the guest's code that started this recording says about it, or nil (feature spec 012, rule 48).
        let startedBy: Guests.Description?
        // Used on the main thread only.
        /// True while a full snapshot waits for a guest's subtree.
        var waitingForGuest = false
        let ids = IDStore()
        let pictures = Pictures()
        lazy var reader = TreeReader(options: options, ids: ids, pictures: pictures)
        var failures = 0
        var waitingForUI = false
        /// The screen name of the last full snapshot. Nil until the first one was read.
        var emittedName: String?
        /// The size of the app's window in the last full snapshot.
        var size = CGSize.zero
        /// What the last look at the UI gave. The UI is read again when a look gives something else.
        var signature: Int?
        var watcher: Watcher?
        var touches: TouchRecorder?
        /// How much of the app's window the keyboard covered when it was last reported.
        var keyboardHeight: CGFloat = 0
        /// True from the app going to the background until it returns. The UI is not read meanwhile.
        var inBackground = false
        /// True from the app's return until the checkout that follows it was read.
        var returned = false
        var observers: [NSObjectProtocol] = []
        // Guarded by `delivery`.
        var stopped = false
        // Used on the recorder's queue only.
        var lastTimestamp: Int64 = 0
        var pipeline: Pipeline?
        /// What stops each plugin's observer.
        var pluginStops: [RecordPlugin.Stop] = []
        /// The pages of the recorded web views (feature 004).
        lazy var webPages = WebPages(transform: options.transformImageUrlFn)
        // Used on the main thread only.
        /// The recording's options as a recorded page takes them.
        lazy var pageOptions = WebPageOptions.options(options)

        init(
            token: Int, options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void, onStop: (@Sendable () -> Void)?,
            startedBy: Guests.Description? = nil
        ) {
            self.token = token
            self.options = options
            self.emit = emit
            self.onStop = onStop
            self.startedBy = startedBy
        }
    }

    private let state = NSLock()
    /// Held while `emit` runs, so that `stop` returns only when no call of `emit` is under way.
    /// It can be taken again on the same thread, so `stop` can be called from inside `emit`.
    private let delivery = NSRecursiveLock()
    private let queue = DispatchQueue(label: "rrmobile.recorder")
    private var session: Session?
    private var nextToken = 1
    /// The name set with `setScreenName`. It is kept while no recording is active.
    private var screenName: String?
    /// True from a call of `setScreenName` until the name is next worked out.
    private var nameWasSet = false
    // Used on the main thread only.
    /// The view controller of the app's own that was in front when the name was set.
    private var controllerWhenSet: String?
    /// The last name a screen had, for a screen that has none of its own.
    private var lastName: String?

    private var current: Session? {
        state.lock()
        defer { state.unlock() }
        return session
    }

    // MARK: Starting and stopping

    func start(options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void, onStop: (@Sendable () -> Void)? = nil) -> StopHandle {
        guard Thread.isMainThread else {
            options.errorHandler?(RRMobileError.notOnMainThread)
            return StopHandle(token: 0)
        }
        state.lock()
        if session != nil {
            state.unlock()
            options.errorHandler?(RRMobileError.alreadyRecording)
            return StopHandle(token: 0)
        }
        let (checked, invalid) = Recorder.valid(options)
        var options = checked
        // A name that starts with rrmobile/ is the recorder's own (specs/api/plugins.md#names).
        let reserved = options.plugins.map(\.name).filter(Recorder.isReserved)
        options.plugins.removeAll { Recorder.isReserved($0.name) }
        let started = Session(token: nextToken, options: options, emit: emit, onStop: onStop, startedBy: Guests.shared.next)
        Guests.shared.next = nil
        nextToken += 1
        session = started
        state.unlock()

        let pipeline = Pipeline(options: options) { [weak self, weak started] event, isCheckout in
            guard let self, let started else { return }
            self.deliver(event, isCheckout: isCheckout, in: started)
        }
        pipeline.onTreeWanted = { Guests.shared.wantTree($0) }
        started.pipeline = pipeline
        for text in invalid { report(RRMobileError.invalidOption(text), in: started) }
        for name in reserved { report(RRMobileError.reservedPluginName(name), in: started) }
        observe(with: options.plugins, in: started, application: UIApplication.shared)
        started.inBackground = UIApplication.shared.applicationState == .background
        observeLifecycle(of: started)
        observeKeyboard(of: started)
        started.touches = TouchRecorder(sampling: options.sampling, output: touchOutput(of: started))
        let watcher = Watcher(interval: TimeInterval(options.sampling.mutation) / 1000) { [weak self, weak started] in
            guard let self, let started else { return false }
            return self.tick(started)
        }
        started.watcher = watcher
        WebViewRegistry.shared.recordingStarted(started)
        // Before the first reading, which waits for what the guests hand over.
        Guests.shared.recordingStarted(started)
        snapshot(started, isCheckout: false)
        watcher.start()
        return StopHandle(token: started.token)
    }

    static func isReserved(_ name: String) -> Bool {
        name.hasPrefix("rrmobile/")
    }

    /// Calls each plugin's observer once, on the recorder's queue (specs/api/plugins.md#observer).
    private func observe(with plugins: [RecordPlugin], in recording: Session, application: UIApplication) {
        guard plugins.contains(where: { $0.observer != nil }) else { return }
        queue.async { [weak self] in
            for plugin in plugins {
                guard let observer = plugin.observer else { continue }
                let name = plugin.name
                let callback: RecordPlugin.Callback = { [weak self, weak recording] payload in
                    guard let self, let recording, self.isActive(recording) else { return }
                    self.addPlugin(name, payload, to: recording)
                }
                do {
                    recording.pluginStops.append(try observer(callback, application, plugin.options))
                } catch {
                    recording.options.errorHandler?(error)
                }
            }
        }
    }

    /// An option with a value it cannot have is replaced by its default, and named (specs/api/recorder.md#errors).
    static func valid(_ given: RecordOptions) -> (RecordOptions, invalid: [String]) {
        var options = given
        var invalid: [String] = []
        let defaults = RecordOptions()
        if options.inlineIconSize < 0 {
            invalid.append("inlineIconSize is \(options.inlineIconSize)")
            options.inlineIconSize = defaults.inlineIconSize
        }
        if let nth = options.checkoutEveryNth, nth <= 0 {
            invalid.append("checkoutEveryNth is \(nth)")
            options.checkoutEveryNth = nil
        }
        if let nms = options.checkoutEveryNms, nms <= 0 {
            invalid.append("checkoutEveryNms is \(nms)")
            options.checkoutEveryNms = nil
        }
        if let move = options.sampling.touchMove, move < 0 {
            invalid.append("sampling.touchMove is \(move)")
            options.sampling.touchMove = defaults.sampling.touchMove
        }
        func check(_ name: String, _ key: WritableKeyPath<Sampling, Int>) {
            guard options.sampling[keyPath: key] < 0 else { return }
            invalid.append("sampling.\(name) is \(options.sampling[keyPath: key])")
            options.sampling[keyPath: key] = defaults.sampling[keyPath: key]
        }
        check("touchMoveCallback", \.touchMoveCallback)
        check("scroll", \.scroll)
        check("mutation", \.mutation)
        return (options, invalid)
    }

    /// Reports the keyboard when it opens, closes or changes height (specs/format/events.md#plugin).
    /// Main thread only.
    private func observeKeyboard(of recording: Session) {
        let center = NotificationCenter.default
        let changed: (Notification) -> Void = { [weak self, weak recording] notification in
            guard let self, let recording, self.isActive(recording), !recording.inBackground else { return }
            var height: CGFloat = 0
            if notification.name != UIResponder.keyboardWillHideNotification,
               let frame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue,
               let window = TreeReader.windows()?.key {
                // The keyboard's frame is given on the screen. The height is what it covers of the app's window.
                let inWindow = window.convert(frame, from: window.screen.coordinateSpace)
                height = max(0, inWindow.intersection(window.bounds).height)
                if !height.isFinite { height = 0 }
            }
            guard abs(height - recording.keyboardHeight) >= 0.5 else { return }
            recording.keyboardHeight = height
            self.addPlugin("rrmobile/keyboard@1", ["visible": .bool(height > 0), "height": .number(r1(height))], to: recording)
        }
        for name in [UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardWillHideNotification] {
            recording.observers.append(center.addObserver(forName: name, object: nil, queue: .main, using: changed))
        }
    }

    private func touchOutput(of recording: Session) -> TouchRecorder.Output {
        TouchRecorder.Output(
            touch: { [weak self, weak recording] interaction, point, pointerType, finger, timestamp in
                guard let self, let recording, self.isActive(recording) else { return }
                self.queue.async { recording.pipeline?.touch(interaction, at: point, pointerType: pointerType, finger: finger, timestamp: timestamp) }
            },
            moves: { [weak self, weak recording] positions, timestamp in
                guard let self, let recording, self.isActive(recording) else { return }
                self.queue.async { recording.pipeline?.moves(positions, timestamp: timestamp) }
            },
            activity: { [weak recording] in recording?.watcher?.poke() }
        )
    }

    /// Emits a lifecycle event when the app goes to the background and when it returns, and takes a
    /// checkout after it returns (specs/api/recorder.md#app-lifecycle). Main thread only.
    private func observeLifecycle(of recording: Session) {
        let center = NotificationCenter.default
        recording.observers += [
            center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self, weak recording] _ in
                guard let self, let recording, self.isActive(recording), !recording.inBackground else { return }
                recording.inBackground = true
                self.addLifecycle("background", to: recording)
            },
            center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self, weak recording] _ in
                guard let self, let recording else { return }
                self.cameToFront(recording)
            },
            // An app that is launched is active without having entered the foreground first, on some
            // releases of iOS. After a return from the background this finds nothing left to do.
            center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self, weak recording] _ in
                guard let self, let recording else { return }
                self.cameToFront(recording)
            },
        ]
    }

    private func cameToFront(_ recording: Session) {
        guard isActive(recording), recording.inBackground else { return }
        recording.inBackground = false
        guard recording.emittedName != nil else {
            // The recording started before the app was in front, as one started while the app launches
            // is: iOS says such an app is in the background. It has shown nothing yet, so it has no
            // background to return from. It begins now (specs/platforms/ios.md, Lifecycle and keyboard,
            // rule 4).
            snapshot(recording, isCheckout: false)
            return
        }
        addLifecycle("foreground", to: recording)
        // The checkout is read at the next look, when SwiftUI has drawn again. Until then its list
        // holds what it drew last in the background, for the pictures iOS takes of the app there,
        // which can be the screen in the other appearance.
        recording.returned = true
        recording.watcher?.poke()
    }

    private func addLifecycle(_ state: String, to recording: Session) {
        addPlugin("rrmobile/lifecycle@1", ["state": .string(state)], to: recording)
    }

    private func addPlugin(_ plugin: String, _ payload: JSONValue, to recording: Session) {
        let data: JSONValue = ["plugin": .string(plugin), "payload": payload]
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.extra(Event(type: 6, data: data, timestamp: timestamp)) }
    }

    func stop(token: Int) {
        state.lock()
        guard let stopping = session, stopping.token == token else {
            state.unlock()
            return
        }
        session = nil
        state.unlock()
        delivery.lock()
        stopping.stopped = true
        delivery.unlock()
        queue.async {
            // After the observers were started: the queue runs one thing at a time, in order.
            let stops = stopping.pluginStops
            stopping.pluginStops = []
            stops.forEach { $0() }
        }
        stopping.onStop?()
        onMain {
            stopping.observers.forEach(NotificationCenter.default.removeObserver)
            stopping.observers = []
            stopping.watcher?.stop()
            stopping.touches?.detachAll()
            WebViewRegistry.shared.recordingStopped(stopping)
            Guests.shared.recordingStopped(stopping)
        }
    }

    // MARK: While recording

    func setScreenName(_ name: String) {
        state.lock()
        let changed = screenName != name
        screenName = name
        nameWasSet = true
        let recording = session
        state.unlock()
        // The next look at the UI finds the new name and takes the snapshot. Of several names set in
        // a row, only the last one is found.
        guard changed, let recording else { return }
        onMain { recording.watcher?.poke() }
    }

    func requestSnapshot(isCheckout: Bool) {
        guard let recording = current else { return }
        onMain { [self] in snapshot(recording, isCheckout: isCheckout) }
    }

    /// Adds an event that is not read from the UI: a custom event or an annotation.
    func add(type: Int, data: JSONValue) {
        guard let recording = current else { return }
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.extra(Event(type: type, data: data, timestamp: timestamp)) }
    }

    // MARK: Reading

    /// Reads the UI and emits a meta event and a full snapshot. Main thread only.
    private func snapshot(_ recording: Session, isCheckout: Bool) {
        guard isActive(recording) else { return }
        // In the background the UI is not read. The checkout the app's return takes shows what changed.
        guard !recording.inBackground else { return }
        guard let (key, windows) = TreeReader.windows() else {
            // No UI to read yet: the first two events are emitted when one appears.
            guard !recording.waitingForUI else { return }
            recording.waitingForUI = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [self] in
                recording.waitingForUI = false
                snapshot(recording, isCheckout: isCheckout)
            }
            return
        }
        recording.touches?.attach(to: windows, key: key)
        // A full snapshot does not hold an empty Flutter screen: it waits for the subtree of a guest that
        // is on the screen and has handed over none yet, for at most 300 ms (feature spec 012, rule 18).
        // That is the recording's first reading, or the one after a guest joined a recording that had
        // begun, as when native code starts the recording and Dart attaches later.
        if Guests.shared.waiting() {
            // One reading waits. Another that is asked for meanwhile is that same reading.
            guard !recording.waitingForGuest else { return }
            recording.waitingForGuest = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.016) { [self] in
                recording.waitingForGuest = false
                snapshot(recording, isCheckout: isCheckout)
            }
            return
        }
        let signature = Look.signature(of: windows, key: key)
        guard let root = read(recording, key: key, windows: windows) else {
            if isActive(recording) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [self] in snapshot(recording, isCheckout: isCheckout) }
            }
            return
        }
        let guestsOnly = Recorder.showsOnlyGuests(root)

        let name = name(of: key)
        recording.returned = false
        recording.emittedName = name
        recording.size = key.bounds.size
        recording.signature = signature
        // The toolkit of the screen in front (specs/feature-specs/009-uikit.md, rule 22): a screen
        // that is leaving, such as a SwiftUI screen popped off a UIKit one, does not count.
        let front = Recorder.frontController(in: key)?.viewIfLoaded
        let toolkit = recording.reader.sawSwiftUI(inside: front) ? "swiftui" : "uikit"
        let meta = Meta.data(
            screenName: name, size: key.bounds.size, window: key, includePii: recording.options.includePii, toolkit: toolkit,
            startedBy: recording.startedBy
        )
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.snapshot(root, meta: meta, timestamp: timestamp, isCheckout: isCheckout, guestsOnly: guestsOnly) }
        // After the UI it read, so a web view's events follow its wireframe.
        WebViewRegistry.shared.afterRead(recording, found: recording.reader.webViews)
        recording.watcher?.poke()
    }

    /// Looks at the UI and, when something may have changed, reads it and emits the difference
    /// (specs/platforms/ios.md#how-the-ui-is-observed). Main thread only.
    /// - Returns: true when something was found, or is still on its way.
    private func tick(_ recording: Session) -> Bool {
        guard isActive(recording), !recording.inBackground else { return false }
        recording.touches?.tick()
        let waiting = recording.touches?.isCollecting ?? false
        // Until the first full snapshot there is nothing to compare with.
        guard let emittedName = recording.emittedName, let (key, windows) = TreeReader.windows() else { return waiting }
        recording.touches?.attach(to: windows, key: key)

        if recording.returned {
            snapshot(recording, isCheckout: true)
            return true
        }
        let size = key.bounds.size
        if size != recording.size {
            let timestamp = Recorder.now()
            queue.async { recording.pipeline?.resize(size, timestamp: timestamp) }
            snapshot(recording, isCheckout: true)
            return true
        }
        if name(of: key) != emittedName {
            snapshot(recording, isCheckout: true)
            return true
        }

        let signature = Look.signature(of: windows, key: key)
        let timestamp = Recorder.now()
        if signature == recording.signature {
            // Nothing drew. The queue may still hold back a scroll position or a slider's value.
            queue.async { recording.pipeline?.tick(timestamp: timestamp) }
            WebViewRegistry.shared.afterLook(recording)
            return waiting
        }
        guard let root = read(recording, key: key, windows: windows) else { return true }
        recording.signature = signature
        let guestsOnly = Recorder.showsOnlyGuests(root)
        queue.async { recording.pipeline?.update(root, timestamp: timestamp, guestsOnly: guestsOnly) }
        WebViewRegistry.shared.afterRead(recording, found: recording.reader.webViews)
        return true
    }

    /// Reads the UI. A reading that fails is reported, and stops the recording when it cannot get better.
    private func read(_ recording: Session, key: UIWindow, windows: [UIWindow]) -> Node? {
        let failure: ReadFailure
        do {
            let root = try recording.reader.read(key: key, windows: windows)
            recording.failures = 0
            return root
        } catch let thrown as ReadFailure {
            failure = thrown
        } catch {
            failure = ReadFailure(unreadable: false, text: "\(error)")
        }
        recording.failures += 1
        if failure.unreadable {
            report(RRMobileError.unreadableSystem(failure.text), in: recording)
            stop(token: recording.token)
        } else {
            report(RRMobileError.readFailed(failure.text), in: recording)
            if recording.failures >= 5 { stop(token: recording.token) }
        }
        return nil
    }

    /// The name of the screen in front (specs/platforms/ios.md#screen-names). Main thread only.
    private func name(of window: UIWindow) -> String {
        let controller = Recorder.ownControllerName(in: window)
        state.lock()
        if nameWasSet {
            nameWasSet = false
            controllerWhenSet = controller
        } else if let controller, controller != controllerWhenSet {
            // A view controller of the app's own came to the front after the name was set: its name holds now.
            screenName = nil
        }
        let set = screenName
        state.unlock()
        let name = set ?? controller ?? lastName ?? Meta.appName()
        lastName = name
        return name
    }

    /// The class name of the view controller in front, when that class is the app's own.
    static func ownControllerName(in window: UIWindow) -> String? {
        guard let front = frontController(in: window), Bundle(for: type(of: front)) == Bundle.main else { return nil }
        return String(describing: type(of: front))
    }

    /// The view controller in front: presented over the others, on top of a navigation stack, or
    /// the selected tab. One that is being dismissed is left.
    static func frontController(in window: UIWindow) -> UIViewController? {
        var front = window.rootViewController
        while let current = front {
            if let presented = current.presentedViewController, !presented.isBeingDismissed {
                front = presented
            } else if let navigation = current as? UINavigationController, let top = navigation.topViewController {
                front = top
            } else if let tabs = current as? UITabBarController, let selected = tabs.selectedViewController {
                front = selected
            } else {
                break
            }
        }
        return front
    }

    // MARK: Web views

    /// Main thread. An event of the page of the web view whose wireframe has this `id`, as the message
    /// the page sent (feature 004).
    func webEvent(_ recording: Session, id: Int, message: String, timestamp: Int64) {
        queue.async {
            guard let payload = recording.webPages.event(id: id, message: message) else { return }
            recording.pipeline?.extra(Recorder.web(payload, timestamp))
        }
    }

    /// Main thread. The page of the web view whose wireframe has this `id` is no longer recorded.
    func webLeft(_ recording: Session, id: Int) {
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.extra(Recorder.web(recording.webPages.left(id: id), timestamp)) }
    }

    /// A web page event: a plugin event, which does not count towards a checkout (specs/format/events.md#web-pages).
    private static func web(_ payload: JSONValue, _ timestamp: Int64) -> Event {
        Event(type: 6, data: ["plugin": .string(WebPages.plugin), "payload": payload], timestamp: timestamp)
    }

    /// Main thread. A web view became recorded or stopped being, so its wireframe changed: the UI is read again.
    func webViewsChanged(_ recording: Session) {
        guard isActive(recording) else { return }
        recording.signature = nil
        recording.watcher?.poke()
    }

    // MARK: Guests (feature spec 012)

    /// True when a reading recorded the view of a guest and nothing else that a native view shows:
    /// only views with nothing in them around it.
    static func showsOnlyGuests(_ root: Node) -> Bool {
        var guests = false
        func onlyViews(_ node: Node) -> Bool {
            if node.guestKey != nil {
                guests = true
                // A native view inside what the guest shows is the host's toolkit, when it shows something.
                return (node.natives ?? []).allSatisfy { onlyViews($0.node) }
            }
            guard node.type == .view || node.type == .root else { return false }
            return node.children.allSatisfy(onlyViews)
        }
        return onlyViews(root) && guests
    }

    /// The options that are data, for a guest that joins a recording native code started (rule 30).
    static func guestOptions(_ options: RecordOptions) -> [String: Any] {
        // What a pattern was made with goes with its text, so that a guest matches as the host does:
        // `i` ignores case, `m` matches `^` and `$` at each line, `s` lets `.` match a line's end
        // (specs/platforms/ios.md, A guest, rule 7).
        func flags(_ expression: NSRegularExpression) -> String {
            var flags = ""
            if expression.options.contains(.caseInsensitive) { flags += "i" }
            if expression.options.contains(.anchorsMatchLines) { flags += "m" }
            if expression.options.contains(.dotMatchesLineSeparators) { flags += "s" }
            return flags
        }
        func selectors(_ list: [IdentifierMatcher]) -> [Any] {
            list.map { matcher -> Any in
                switch matcher {
                case .exact(let value): return value
                case .regex(let expression): return ["pattern": expression.pattern, "flags": flags(expression)]
                }
            }
        }
        let sampling = options.sampling
        return [
            "maskAllInputs": options.maskAllInputs,
            "maskInputOptions": Dictionary(uniqueKeysWithValues: options.maskInputOptions.map { ($0.key.rawValue, $0.value) }),
            "maskTextKeywords": options.maskTextKeywords,
            "maskTextPatterns": options.maskTextPatterns.map(\.pattern),
            "maskTextPatternFlags": options.maskTextPatterns.map(flags),
            "blockSelector": selectors(options.blockSelector),
            "ignoreSelector": selectors(options.ignoreSelector),
            "maskTextSelector": selectors(options.maskTextSelector),
            "inlineIconSize": options.inlineIconSize,
            "includePii": options.includePii,
            "sampling": [
                "touchMove": sampling.touchMove.map { $0 as Any } ?? NSNull(),
                "touchMoveCallback": sampling.touchMoveCallback,
                "touchInteraction": sampling.touchInteraction,
                "touchInteractions": Dictionary(uniqueKeysWithValues: sampling.touchInteractions.map { ($0.key.number, $0.value) }),
                "scroll": sampling.scroll,
                "input": sampling.input == .last ? "last" : "all",
                "mutation": sampling.mutation,
            ] as [String: Any],
        ]
    }

    /// Main thread. A guest got a view, lost it or joined: the next reading says so.
    func guestsChanged(_ recording: Session) {
        guard isActive(recording) else { return }
        onMain {
            recording.signature = nil
            recording.watcher?.poke()
        }
    }

    /// Main thread.
    func guestLeft(_ guest: Guest, in recording: Session) {
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.guestLeft(guest, timestamp: timestamp) }
        guestsChanged(recording)
    }

    /// Any thread.
    func guestTree(_ guest: Guest, _ node: JSONValue?, toolkit: String, in recording: Session) {
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.guestTree(guest, node, toolkit: toolkit, timestamp: timestamp) }
    }

    /// Any thread. `origin` is where the guest's view starts in the root wireframe.
    func guestChange(_ guest: Guest, _ data: JSONValue, origin: CGPoint, in recording: Session) {
        let placed = Recorder.place(data, at: origin)
        let timestamp = Recorder.now()
        queue.async { recording.pipeline?.guestChange(guest, placed, timestamp: timestamp) }
    }

    /// Any thread.
    func guestPlugin(_ name: String, _ payload: JSONValue, in recording: Session) {
        guard !Recorder.isReserved(name) else { return }
        addPlugin(name, payload, to: recording)
    }

    /// The places of a guest's touches are measured in its view. In the recording they are measured
    /// from the root wireframe, as every touch is.
    static func place(_ data: JSONValue, at origin: CGPoint) -> JSONValue {
        guard origin != .zero, case .object(var fields) = data else { return data }
        func moved(_ value: JSONValue) -> JSONValue {
            guard case .object(var fields) = value else { return value }
            if case .number(let x)? = fields["x"] { fields["x"] = .number(r1(CGFloat(x) + origin.x)) }
            if case .number(let y)? = fields["y"] { fields["y"] = .number(r1(CGFloat(y) + origin.y)) }
            return .object(fields)
        }
        switch fields["source"]?.integer {
        case 2:
            return fields["x"] == nil ? data : moved(data)
        case 6:
            if case .array(let positions)? = fields["positions"] { fields["positions"] = .array(positions.map(moved)) }
            return .object(fields)
        default:
            return data
        }
    }

    // MARK: Delivery

    private func isActive(_ recording: Session) -> Bool {
        current === recording
    }

    /// Hands one event to `emit`. Runs on the recorder's queue.
    private func deliver(_ event: Event, isCheckout: Bool, in recording: Session) {
        // An event's timestamp is never lower than the one before it.
        let timestamp = max(event.timestamp, recording.lastTimestamp)
        recording.lastTimestamp = timestamp
        let ordered = timestamp == event.timestamp ? event : Event(type: event.type, data: event.data, timestamp: timestamp)
        let call = { [delivery] in
            delivery.lock()
            defer { delivery.unlock() }
            guard !recording.stopped else { return }
            recording.emit(ordered, isCheckout)
        }
        if let emitQueue = recording.options.emitQueue {
            emitQueue.sync(execute: call)
        } else {
            call()
        }
    }

    func report(_ error: any Error, in recording: Session) {
        guard let handler = recording.options.errorHandler else { return }
        queue.async { handler(error) }
    }

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }

    static func now() -> Int64 {
        Int64((Date().timeIntervalSince1970 * 1000).rounded())
    }
}
