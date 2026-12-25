import CoreGraphics

/// Where a finger was, as the main thread saw it.
struct TouchPosition {
  /// Measured from the top left corner of the app's window.
  let point: CGPoint
  /// When, in milliseconds since the Unix epoch.
  let at: Int64
  /// The number the format gives the finger: 0 for the first one down.
  let finger: Int
}

/// The events of touches.
extension Pipeline {
  /// A finger went down, came up or was taken away.
  func touch(
    _ interaction: TouchInteraction, at point: CGPoint, pointerType: Int, finger: Int,
    timestamp: Int64
  ) {
    guard let tree, sampling.allows(interaction) else { return }
    incremental(
      [
        "source": .number(Double(Pipeline.sourceInteraction)),
        "type": .number(Double(interaction.number)),
        "id": .number(Double(HitTest.id(at: point, in: tree))),
        "x": .number(r1(point.x)),
        "y": .number(r1(point.y)),
        "pointerType": .number(Double(pointerType)),
        "pointerId": .number(Double(finger)),
      ], timestamp)
    finish(timestamp)
  }

  /// Where the fingers went, oldest first.
  func moves(_ positions: [TouchPosition], timestamp: Int64) {
    guard let tree, !positions.isEmpty else { return }
    let list: [JSONValue] = positions.map { position in
      var entry: [String: JSONValue] = [
        "x": .number(r1(position.point.x)),
        "y": .number(r1(position.point.y)),
        "id": .number(Double(HitTest.id(at: position.point, in: tree))),
        "timeOffset": .number(Double(min(0, position.at - timestamp))),
      ]
      // Left out for the first finger.
      if position.finger != 0 { entry["pointerId"] = .number(Double(position.finger)) }
      return .object(entry)
    }
    incremental(
      ["source": .number(Double(Pipeline.sourceTouchMove)), "positions": .array(list)], timestamp)
    finish(timestamp)
  }
}
