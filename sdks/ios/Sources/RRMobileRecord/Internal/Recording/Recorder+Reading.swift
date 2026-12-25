import UIKit

/// How the UI is read and handed to the queue. Main thread only.
extension Recorder {
  /// Reads the UI and emits a meta event and a full snapshot. Main thread only.
  func snapshot(_ recording: Session, isCheckout: Bool) {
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [self] in
          snapshot(recording, isCheckout: isCheckout)
        }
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
      screenName: name, size: key.bounds.size, window: key,
      includePii: recording.options.includePii, toolkit: toolkit,
      startedBy: recording.startedBy
    )
    let timestamp = Recorder.now()
    queue.async {
      recording.pipeline?.snapshot(
        root, meta: meta, timestamp: timestamp, isCheckout: isCheckout, guestsOnly: guestsOnly)
    }
    // After the UI it read, so a web view's events follow its wireframe.
    WebViewRegistry.shared.afterRead(recording, found: recording.reader.webViews)
    recording.watcher?.poke()
  }

  /// Looks at the UI and, when something may have changed, reads it and emits the difference
  /// (specs/platforms/ios.md#how-the-ui-is-observed). Main thread only.
  /// - Returns: true when something was found, or is still on its way.
  func tick(_ recording: Session) -> Bool {
    guard isActive(recording), !recording.inBackground else { return false }
    recording.touches?.tick()
    let waiting = recording.touches?.isCollecting ?? false
    // Until the first full snapshot there is nothing to compare with.
    guard let emittedName = recording.emittedName, let (key, windows) = TreeReader.windows() else {
      return waiting
    }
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

  /// The class name of the view controller in front, when that class is the app's own.
  static func ownControllerName(in window: UIWindow) -> String? {
    guard let front = frontController(in: window), Bundle(for: type(of: front)) == Bundle.main
    else { return nil }
    return String(describing: type(of: front))
  }

  /// The view controller in front: presented over the others, on top of a navigation stack, or
  /// the selected tab. One that is being dismissed is left.
  static func frontController(in window: UIWindow) -> UIViewController? {
    var front = window.rootViewController
    while let current = front {
      if let presented = current.presentedViewController, !presented.isBeingDismissed {
        front = presented
      } else if let navigation = current as? UINavigationController,
        let top = navigation.topViewController
      {
        front = top
      } else if let tabs = current as? UITabBarController,
        let selected = tabs.selectedViewController
      {
        front = selected
      } else {
        break
      }
    }
    return front
  }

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
}
