import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/allowed_redirects.dart';
import 'package:rrmobile_upload/src/redirects.dart';
import 'package:rrmobile_upload/src/sha1.dart';

/// specs/api/uploader.md, Redirects and cookies: the decision the `dart:io` network makes.
void main() {
  final Uri asked = Uri.parse('https://api.example.com/recordings/abc/events');

  group('any', () {
    test('follows every redirect, relative or not', () {
      expect(
        followRedirect(
          from: asked,
          location: '/moved',
          allowed: AllowedRedirects.any,
        ),
        Uri.parse('https://api.example.com/moved'),
      );
      expect(
        followRedirect(
          from: asked,
          location: 'https://other.example/in',
          allowed: AllowedRedirects.any,
        ),
        Uri.parse('https://other.example/in'),
      );
    });

    test(
      'never to a scheme that is not http or https, nor without a location',
      () {
        expect(
          followRedirect(
            from: asked,
            location: 'ftp://x.example/',
            allowed: AllowedRedirects.any,
          ),
          isNull,
        );
        expect(
          followRedirect(
            from: asked,
            location: null,
            allowed: AllowedRedirects.any,
          ),
          isNull,
        );
        expect(
          followRedirect(
            from: asked,
            location: '',
            allowed: AllowedRedirects.any,
          ),
          isNull,
        );
      },
    );
  });

  group('sameHost', () {
    test('follows a redirect to the same scheme, host and port', () {
      expect(
        followRedirect(
          from: asked,
          location: '/moved',
          allowed: AllowedRedirects.sameHost,
        ),
        Uri.parse('https://api.example.com/moved'),
      );
      expect(
        followRedirect(
          from: asked,
          location: 'https://API.example.com:443/x',
          allowed: AllowedRedirects.sameHost,
        ),
        isNotNull,
      );
    });

    test('follows none to another scheme, host or port', () {
      for (final String location in <String>[
        'http://api.example.com/moved',
        'https://other.example.com/moved',
        'https://api.example.com:8443/moved',
      ]) {
        expect(
          followRedirect(
            from: asked,
            location: location,
            allowed: AllowedRedirects.sameHost,
          ),
          isNull,
          reason: location,
        );
      }
    });
  });

  test('none follows no redirect', () {
    expect(
      followRedirect(
        from: asked,
        location: '/moved',
        allowed: AllowedRedirects.none,
      ),
      isNull,
    );
  });

  test('the key goes only to the scheme, host and port that were asked', () {
    expect(
      carriesKey(
        asked: asked,
        target: Uri.parse('https://api.example.com/other'),
      ),
      isTrue,
    );
    expect(
      carriesKey(asked: asked, target: Uri.parse('https://cdn.example.com/in')),
      isFalse,
    );
    expect(
      carriesKey(asked: asked, target: Uri.parse('http://api.example.com/in')),
      isFalse,
    );
  });

  test('the method after a redirect is the one fetch uses', () {
    expect(methodAfterRedirect('POST', 307), 'POST');
    expect(methodAfterRedirect('POST', 308), 'POST');
    expect(methodAfterRedirect('POST', 301), 'GET');
    expect(methodAfterRedirect('POST', 302), 'GET');
    expect(methodAfterRedirect('POST', 303), 'GET');
    expect(methodAfterRedirect('GET', 301), 'GET');
  });

  group('SHA-1 for the opening of a WebSocket', () {
    String hex(List<int> bytes) =>
        bytes.map((int byte) => byte.toRadixString(16).padLeft(2, '0')).join();

    test('known digests', () {
      expect(hex(sha1(<int>[])), 'da39a3ee5e6b4b0d3255bfef95601890afd80709');
      expect(
        hex(sha1(ascii.encode('abc'))),
        'a9993e364706816aba3e25717850c26c9cd0d89d',
      );
      expect(
        hex(
          sha1(
            ascii.encode(
              'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
            ),
          ),
        ),
        '84983e441c3bd26ebaae4aa1f95129e5e54670f1',
      );
      expect(
        hex(sha1(List<int>.filled(1000, 0x61))),
        '291e9a6c66994949b57ba5e650361e98fc36b1ba',
      );
    });

    test('the example of RFC 6455', () {
      expect(
        base64Encode(
          sha1(
            ascii.encode(
              'dGhlIHNhbXBsZSBub25jZQ==258EAFA5-E914-47DA-95CA-C5AB0DC85B11',
            ),
          ),
        ),
        's3pPLMBiTxaQ9kYGzzhZRbK+xOo=',
      );
    });
  });
}
