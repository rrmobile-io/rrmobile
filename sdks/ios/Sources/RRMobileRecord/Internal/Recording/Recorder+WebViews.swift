import Foundation

/// The events of the pages in recorded web views (feature 004).
extension Recorder {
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
    queue.async {
      recording.pipeline?.extra(Recorder.web(recording.webPages.left(id: id), timestamp))
    }
  }

  /// A web page event: a plugin event, which does not count towards a checkout (specs/format/events.md#web-pages).
  private static func web(_ payload: JSONValue, _ timestamp: Int64) -> Event {
    Event(
      type: 6, data: ["plugin": .string(WebPages.plugin), "payload": payload], timestamp: timestamp)
  }

  /// Main thread. A web view became recorded or stopped being, so its wireframe changed: the UI is read again.
  func webViewsChanged(_ recording: Session) {
    guard isActive(recording) else { return }
    recording.signature = nil
    recording.watcher?.poke()
  }
}
