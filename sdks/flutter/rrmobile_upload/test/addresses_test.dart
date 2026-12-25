import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/addresses.dart';

/// specs/api/uploader.md, Addresses.
void main() {
  test('the usual form', () {
    final Addresses addresses = Addresses.of(
      'https://host.example/recordings/{recordingId}/events/ws',
      'abc',
      'key_1',
    )!;
    expect(
      addresses.socket.toString(),
      'wss://host.example/recordings/abc/events/ws?token=key_1',
    );
    expect(
      addresses.post.toString(),
      'https://host.example/recordings/abc/events',
    );
    expect(addresses.idInAddress, isTrue);
  });

  test('without a place for the recording ID it goes in the query', () {
    final Addresses addresses = Addresses.of(
      'http://10.0.2.2:4100/ingest',
      'abc',
      '',
    )!;
    expect(
      addresses.socket.toString(),
      'ws://10.0.2.2:4100/ingest?recordingId=abc',
    );
    expect(
      addresses.post.toString(),
      'http://10.0.2.2:4100/ingest?recordingId=abc',
    );
    expect(addresses.idInAddress, isFalse);
  });

  test('a WebSocket address is read as http', () {
    final Addresses addresses = Addresses.of(
      'wss://host.example/r/{recordingId}/ws',
      'abc',
      'k',
    )!;
    expect(addresses.socket.toString(), 'wss://host.example/r/abc/ws?token=k');
    expect(addresses.post.toString(), 'https://host.example/r/abc');
    final Addresses plain = Addresses.of(
      'WS://host.example:81/ws',
      'abc',
      'k',
    )!;
    expect(
      plain.socket.toString(),
      'ws://host.example:81/ws?recordingId=abc&token=k',
    );
    expect(plain.post.toString(), 'http://host.example:81/?recordingId=abc');
  });

  test('an encoded placeholder is replaced too', () {
    final Addresses addresses = Addresses.of(
      'https://h.example/r/%7BrecordingId%7D',
      'abc',
      'k',
    )!;
    expect(addresses.post.toString(), 'https://h.example/r/abc');
    expect(addresses.idInAddress, isTrue);
  });

  test('the POST address has no token, and other parameters are kept', () {
    final Addresses addresses = Addresses.of(
      'https://h.example/r/{recordingId}/ws?token=old&env=prod',
      'abc',
      'key',
    )!;
    expect(addresses.post.toString(), 'https://h.example/r/abc?env=prod');
    expect(addresses.socket.queryParameters, <String, String>{
      'token': 'key',
      'env': 'prod',
    });
  });

  test('not a URL', () {
    expect(Addresses.of('host.example/recordings', 'abc', 'k'), isNull);
    expect(
      Addresses.of('ftp://host.example/{recordingId}', 'abc', 'k'),
      isNull,
    );
    expect(Addresses.of('https:///nohost', 'abc', 'k'), isNull);
    expect(Addresses.of('', 'abc', 'k'), isNull);
  });
}
