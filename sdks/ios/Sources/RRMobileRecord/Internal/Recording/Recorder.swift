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
    /// The language that was reported with it, or nil when it is not known or no keyboard is open.
    var keyboardLanguage: String?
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
      token: Int, options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void,
      onStop: (@Sendable () -> Void)?,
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
  let queue = DispatchQueue(label: "rrmobile.recorder")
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

  func start(
    options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void,
    onStop: (@Sendable () -> Void)? = nil
  ) -> StopHandle {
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
    let started = Session(
      token: nextToken, options: options, emit: emit, onStop: onStop, startedBy: Guests.shared.next)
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
    let watcher = Watcher(interval: TimeInterval(options.sampling.mutation) / 1000) {
      [weak self, weak started] in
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
      for stop in stops { stop() }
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

  /// The name of the screen in front (specs/platforms/ios.md#screen-names). Main thread only.
  func name(of window: UIWindow) -> String {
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

  // MARK: Delivery

  func isActive(_ recording: Session) -> Bool {
    current === recording
  }

  /// Hands one event to `emit`. Runs on the recorder's queue.
  private func deliver(_ event: Event, isCheckout: Bool, in recording: Session) {
    // An event's timestamp is never lower than the one before it.
    let timestamp = max(event.timestamp, recording.lastTimestamp)
    recording.lastTimestamp = timestamp
    let ordered =
      timestamp == event.timestamp
      ? event : Event(type: event.type, data: event.data, timestamp: timestamp)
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

  func onMain(_ work: @escaping () -> Void) {
    if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
  }

  static func now() -> Int64 {
    Int64((Date().timeIntervalSince1970 * 1000).rounded())
  }
}
