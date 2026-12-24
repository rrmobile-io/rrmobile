import 'dart:typed_data';

/// Big-endian reads from a font's bytes, each checked against the end of the data.
///
/// A read past the end throws a [FormatException], which the public methods of the font reader turn into null.
class FontBytes {
  /// Reads from [bytes].
  FontBytes(this.bytes);

  /// The bytes read.
  final Uint8List bytes;

  /// The number of bytes.
  int get length => bytes.length;

  void _check(int offset, int size) {
    if (offset < 0 || offset + size > bytes.length) {
      throw const FormatException('Font data out of range');
    }
  }

  /// An unsigned byte.
  int u8(int offset) {
    _check(offset, 1);
    return bytes[offset];
  }

  /// A signed byte.
  int i8(int offset) {
    final value = u8(offset);
    return value >= 0x80 ? value - 0x100 : value;
  }

  /// An unsigned 16-bit number.
  int u16(int offset) {
    _check(offset, 2);
    return (bytes[offset] << 8) | bytes[offset + 1];
  }

  /// A signed 16-bit number.
  int i16(int offset) {
    final value = u16(offset);
    return value >= 0x8000 ? value - 0x10000 : value;
  }

  /// An unsigned 32-bit number.
  int u32(int offset) {
    _check(offset, 4);
    return (bytes[offset] << 24) |
        (bytes[offset + 1] << 16) |
        (bytes[offset + 2] << 8) |
        bytes[offset + 3];
  }

  /// A signed 32-bit number.
  int i32(int offset) {
    final value = u32(offset);
    return value >= 0x80000000 ? value - 0x100000000 : value;
  }

  /// An unsigned number of [size] bytes, 1 to 4.
  int uN(int offset, int size) {
    _check(offset, size);
    var value = 0;
    for (var i = 0; i < size; i++) {
      value = (value << 8) | bytes[offset + i];
    }
    return value;
  }

  /// A 2.14 fixed-point number.
  double f2dot14(int offset) => i16(offset) / 16384.0;
}

/// The four-byte tag of a table, such as `head`, as a number.
int fontTag(String tag) =>
    (tag.codeUnitAt(0) << 24) |
    (tag.codeUnitAt(1) << 16) |
    (tag.codeUnitAt(2) << 8) |
    tag.codeUnitAt(3);
