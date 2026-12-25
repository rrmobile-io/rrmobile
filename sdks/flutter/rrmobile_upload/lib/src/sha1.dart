import 'dart:typed_data';

/// The SHA-1 digest of [message]. Used only to check the `Sec-WebSocket-Accept` header of a
/// WebSocket's opening (RFC 6455, section 4.1), which `dart:io` does not expose.
Uint8List sha1(List<int> message) {
  final int bitLength = message.length * 8;
  final int padded = ((message.length + 8) ~/ 64 + 1) * 64;
  final Uint8List data = Uint8List(padded)
    ..setRange(0, message.length, message)
    ..[message.length] = 0x80;
  final ByteData view = ByteData.sublistView(data);
  view.setUint32(padded - 8, (bitLength ~/ 0x100000000) & 0xFFFFFFFF);
  view.setUint32(padded - 4, bitLength & 0xFFFFFFFF);

  int h0 = 0x67452301,
      h1 = 0xEFCDAB89,
      h2 = 0x98BADCFE,
      h3 = 0x10325476,
      h4 = 0xC3D2E1F0;
  final Uint32List w = Uint32List(80);
  for (int chunk = 0; chunk < padded; chunk += 64) {
    for (int i = 0; i < 16; i++) {
      w[i] = view.getUint32(chunk + i * 4);
    }
    for (int i = 16; i < 80; i++) {
      w[i] = _rotate(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }
    int a = h0, b = h1, c = h2, d = h3, e = h4;
    for (int i = 0; i < 80; i++) {
      final int f, k;
      if (i < 20) {
        f = (b & c) | (~b & 0xFFFFFFFF & d);
        k = 0x5A827999;
      } else if (i < 40) {
        f = b ^ c ^ d;
        k = 0x6ED9EBA1;
      } else if (i < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8F1BBCDC;
      } else {
        f = b ^ c ^ d;
        k = 0xCA62C1D6;
      }
      final int temp = (_rotate(a, 5) + f + e + k + w[i]) & 0xFFFFFFFF;
      e = d;
      d = c;
      c = _rotate(b, 30);
      b = a;
      a = temp;
    }
    h0 = (h0 + a) & 0xFFFFFFFF;
    h1 = (h1 + b) & 0xFFFFFFFF;
    h2 = (h2 + c) & 0xFFFFFFFF;
    h3 = (h3 + d) & 0xFFFFFFFF;
    h4 = (h4 + e) & 0xFFFFFFFF;
  }
  final Uint8List digest = Uint8List(20);
  final ByteData out = ByteData.sublistView(digest);
  for (final (int index, int value) in <(int, int)>[
    (0, h0),
    (1, h1),
    (2, h2),
    (3, h3),
    (4, h4),
  ]) {
    out.setUint32(index * 4, value);
  }
  return digest;
}

int _rotate(int value, int bits) =>
    ((value << bits) | (value >> (32 - bits))) & 0xFFFFFFFF;
