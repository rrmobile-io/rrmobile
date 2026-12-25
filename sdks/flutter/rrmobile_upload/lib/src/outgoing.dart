/// One event on its way to the backend, already written as JSON.
class Outgoing {
  Outgoing(this.json, {this.isRecordingMeta = false, this.isMeta = false})
    : bytes = utf8Length(json);

  final String json;

  /// A `recording-meta` event. It is never dropped (Queue limit, rule 3).
  final bool isRecordingMeta;

  /// A meta event. A checkout starts with one, so sending can carry on from it after a gap
  /// (Queue limit, rule 4).
  final bool isMeta;

  /// The length of [json] in UTF-8.
  final int bytes;

  /// The number of bytes [text] takes in UTF-8, without encoding it.
  static int utf8Length(String text) {
    int count = 0;
    for (int i = 0; i < text.length; i++) {
      final int unit = text.codeUnitAt(i);
      if (unit < 0x80) {
        count += 1;
      } else if (unit < 0x800) {
        count += 2;
      } else if (unit >= 0xD800 &&
          unit <= 0xDBFF &&
          i + 1 < text.length &&
          (text.codeUnitAt(i + 1) & 0xFC00) == 0xDC00) {
        count += 4;
        i++;
      } else {
        count += 3;
      }
    }
    return count;
  }
}
