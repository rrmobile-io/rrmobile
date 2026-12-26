import Foundation

/// One event on its way to the backend.
struct Outgoing {
  let json: String
  /// A `recording-meta` event. It is never dropped.
  let isRecordingMeta: Bool
  /// A meta event. A checkout starts with one, so sending can carry on from it after a gap.
  let isMeta: Bool
  let bytes: Int
  /// The length as a web page counts it, which is what the socket's limit is given in.
  let characters: Int

  init(json: String, isRecordingMeta: Bool = false, isMeta: Bool = false) {
    self.json = json
    self.isRecordingMeta = isRecordingMeta
    self.isMeta = isMeta
    bytes = json.utf8.count
    characters = json.utf16.count
  }
}
