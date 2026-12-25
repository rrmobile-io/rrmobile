import Foundation

/// What guests hand over (feature spec 012).
extension Recorder {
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
    queue.async {
      recording.pipeline?.guestTree(guest, node, toolkit: toolkit, timestamp: timestamp)
    }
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
      if case .array(let positions)? = fields["positions"] {
        fields["positions"] = .array(positions.map(moved))
      }
      return .object(fields)
    default:
      return data
    }
  }
}
