import UIKit

/// What a recording listens to besides the UI: the plugins' observers, the keyboard, the touches and the
/// app's lifecycle.
extension Recorder {
  /// Calls each plugin's observer once, on the recorder's queue (specs/api/plugins.md#observer).
  func observe(
    with plugins: [RecordPlugin], in recording: Session, application: UIApplication
  ) {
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

  /// Reports the keyboard when it opens, closes or changes height (specs/format/events.md#plugin).
  /// Main thread only.
  func observeKeyboard(of recording: Session) {
    let center = NotificationCenter.default
    let changed: (Notification) -> Void = { [weak self, weak recording] notification in
      guard let self, let recording, self.isActive(recording), !recording.inBackground else {
        return
      }
      var height: CGFloat = 0
      if notification.name != UIResponder.keyboardWillHideNotification,
        let frame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?
          .cgRectValue,
        let window = TreeReader.windows()?.key
      {
        // The keyboard's frame is given on the screen. The height is what it covers of the app's window.
        let inWindow = window.convert(frame, from: window.screen.coordinateSpace)
        height = max(0, inWindow.intersection(window.bounds).height)
        if !height.isFinite { height = 0 }
      }
      guard abs(height - recording.keyboardHeight) >= 0.5 else { return }
      recording.keyboardHeight = height
      self.addPlugin(
        "rrmobile/keyboard@1", ["visible": .bool(height > 0), "height": .number(r1(height))],
        to: recording)
    }
    for name in [
      UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillChangeFrameNotification,
      UIResponder.keyboardWillHideNotification,
    ] {
      recording.observers.append(
        center.addObserver(forName: name, object: nil, queue: .main, using: changed))
    }
  }

  func touchOutput(of recording: Session) -> TouchRecorder.Output {
    TouchRecorder.Output(
      touch: { [weak self, weak recording] interaction, point, pointerType, finger, timestamp in
        guard let self, let recording, self.isActive(recording) else { return }
        self.queue.async {
          recording.pipeline?.touch(
            interaction, at: point, pointerType: pointerType, finger: finger, timestamp: timestamp)
        }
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
  func observeLifecycle(of recording: Session) {
    let center = NotificationCenter.default
    recording.observers += [
      center.addObserver(
        forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
      ) { [weak self, weak recording] _ in
        guard let self, let recording, self.isActive(recording), !recording.inBackground else {
          return
        }
        recording.inBackground = true
        self.addLifecycle("background", to: recording)
      },
      center.addObserver(
        forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
      ) { [weak self, weak recording] _ in
        guard let self, let recording else { return }
        self.cameToFront(recording)
      },
      // An app that is launched is active without having entered the foreground first, on some
      // releases of iOS. After a return from the background this finds nothing left to do.
      center.addObserver(
        forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
      ) { [weak self, weak recording] _ in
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

  func addPlugin(_ plugin: String, _ payload: JSONValue, to recording: Session) {
    let data: JSONValue = ["plugin": .string(plugin), "payload": payload]
    let timestamp = Recorder.now()
    queue.async { recording.pipeline?.extra(Event(type: 6, data: data, timestamp: timestamp)) }
  }
}
