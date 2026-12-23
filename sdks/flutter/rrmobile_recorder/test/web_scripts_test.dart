import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_recorder/rrmobile_recorder.dart';
import 'package:rrmobile_recorder/src/internal/web/web_port.dart';

/// A page: what it holds, and what each address would bring into it.
class _Site {
  final Set<String> has = <String>{};
  final Map<String, List<String>> brings = <String, List<String>>{};
  final List<String> loaded = <String>[];

  Future<bool> add(String url, String integrity) async {
    loaded.add('$url $integrity');
    final List<String>? brought = brings[url];
    if (brought == null) {
      return false;
    }
    has.addAll(brought);
    return true;
  }

  ScriptSource rrweb({WebScript? named, WebScript? fallback}) => ScriptSource(
    name: 'rrweb\'s recorder',
    named: named,
    fallback: fallback,
    present: () => has.contains('rrweb'),
  );

  ScriptSource converter({WebScript? named, WebScript? fallback}) =>
      ScriptSource(
        name: 'the converter',
        named: named,
        fallback: fallback,
        present: () => has.contains('converter'),
      );
}

const WebScript _cdnRrweb = WebScript(
  url: 'https://cdn.example/rrweb.js',
  integrity: 'sha384-r',
);
const WebScript _cdnConverter = WebScript(
  url: 'https://cdn.example/converter.js',
  integrity: 'sha384-c',
);
const WebScript _ownRrweb = WebScript(
  url: 'https://app.example/rrweb.js',
  integrity: 'sha384-or',
);
const WebScript _ownConverter = WebScript(
  url: 'https://app.example/converter.js',
  integrity: 'sha384-oc',
);

void main() {
  late _Site site;

  setUp(() {
    site = _Site()
      ..brings[_cdnRrweb.url] = <String>['rrweb']
      ..brings[_cdnConverter.url] = <String>['converter']
      ..brings[_ownRrweb.url] = <String>['rrweb']
      ..brings[_ownConverter.url] = <String>['converter'];
  });

  test('with nothing named and nothing in the page, each script comes from '
      'its default address, with its hash (rule 39)', () async {
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(fallback: _cdnRrweb),
      site.converter(fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, isNull);
    expect(site.loaded, <String>[
      'https://cdn.example/rrweb.js sha384-r',
      'https://cdn.example/converter.js sha384-c',
    ]);
  });

  test('a script the page has is used, and nothing is loaded for it', () async {
    site.has.addAll(<String>['rrweb', 'converter']);
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(fallback: _cdnRrweb),
      site.converter(fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, isNull);
    expect(site.loaded, isEmpty);
  });

  test('a script the app names is loaded from its address, whatever the page '
      'has and whatever the default is', () async {
    site.has.add('converter');
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(fallback: _cdnRrweb),
      site.converter(named: _ownConverter, fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, isNull);
    expect(site.loaded, <String>[
      'https://cdn.example/rrweb.js sha384-r',
      'https://app.example/converter.js sha384-oc',
    ]);
  });

  test('a named script that cannot be loaded is an error, and the default is '
      'not tried in its place (rule 41)', () async {
    site.brings.remove(_ownRrweb.url);
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(named: _ownRrweb, fallback: _cdnRrweb),
      site.converter(fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, contains('address in the options'));
    expect(load.absent, isFalse);
    expect(site.loaded, <String>['https://app.example/rrweb.js sha384-or']);
  });

  test('a named script without an address or a hash is an error', () async {
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(
        named: const WebScript(url: 'https://app.example/r.js', integrity: ''),
      ),
      site.converter(fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, contains('integrity hash'));
    expect(site.loaded, isEmpty);
  });

  test('a named address that brings something else is an error', () async {
    site.brings[_ownConverter.url] = <String>['something'];
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.converter(named: _ownConverter, fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, contains('is not the converter'));
  });

  test('a default that cannot be loaded is an error that names its '
      'address', () async {
    site.brings.remove(_cdnConverter.url);
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(fallback: _cdnRrweb),
      site.converter(fallback: _cdnConverter),
    ], site.add);
    expect(load.problem, contains('https://cdn.example/converter.js'));
    expect(load.absent, isFalse);
  });

  test('a script with no default, not named and not in the page: the page '
      'was not set up, and nothing is loaded', () async {
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(fallback: _cdnRrweb),
      site.converter(),
    ], site.add);
    expect(load.absent, isTrue);
    expect(load.problem, contains('the converter is not in the page'));
    expect(site.loaded, isEmpty);
  });

  test('the same with another script named is an error', () async {
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(named: _ownRrweb, fallback: _cdnRrweb),
      site.converter(),
    ], site.add);
    expect(load.absent, isFalse);
    expect(load.problem, contains('the converter is not in the page'));
  });

  test('a named script may bring the other one with it', () async {
    site.brings[_ownRrweb.url] = <String>['rrweb', 'converter'];
    final WebLoad load = await loadScripts(<ScriptSource>[
      site.rrweb(named: _ownRrweb, fallback: _cdnRrweb),
      site.converter(),
    ], site.add);
    expect(load.problem, isNull);
    expect(site.loaded, <String>['https://app.example/rrweb.js sha384-or']);
  });

  test('the default of rrweb\'s recorder is the file and the hash that a '
      'recorded web view loads', () {
    expect(
      DefaultScripts.rrweb.url,
      'https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs',
    );
    expect(DefaultScripts.rrweb.integrity, startsWith('sha384-'));
  });

  test('the default of the converter is its build in one file, under its '
      'version, with its hash', () {
    expect(
      DefaultScripts.converter.url,
      'https://static.rrmobile.io/sdks/converter/0.2.0/rrmobile-converter.js',
    );
    expect(DefaultScripts.converter.integrity, startsWith('sha384-'));
  });
}
