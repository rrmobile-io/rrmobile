// The widgets under test come from Flutter's own copy of Material and Cupertino, which is
// deprecated in favor of packages this package must not depend on.
// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoCheckbox, CupertinoSwitch;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/fonts/icons.dart';

import 'support/reading.dart';

class _Shapes extends CustomPainter {
  static int painted = 0;

  @override
  void paint(Canvas canvas, Size size) {
    painted++;
    final Paint line = Paint()
      ..color = const Color(0xff112233)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(4, 4), const Offset(36, 36), line);
    canvas.drawCircle(
      const Offset(20, 20),
      10,
      Paint()..color = const Color(0xffff0000),
    );
    canvas.drawPath(
      Path()
        ..moveTo(4, 36)
        ..quadraticBezierTo(20, 4, 36, 36),
      line,
    );
  }

  @override
  bool shouldRepaint(_Shapes oldDelegate) => false;
}

class _Tick extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, size.height),
      Paint()
        ..color = const Color(0xff000000)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      4,
      Paint()..color = const Color(0xff00ff00),
    );
  }

  @override
  bool shouldRepaint(_Tick oldDelegate) => false;
}

class _Throws extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => throw StateError('no painting today');

  @override
  bool shouldRepaint(_Throws oldDelegate) => false;
}

void main() {
  testWidgets('a drawing with more path data than the limit is left out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(CustomPaint(size: const Size(40, 40), painter: _Shapes())),
    );
    Iterable<Map<String, Object?>> drawings(RecordOptions options) => ofType(
      TestReader(options).read(tester),
      'image',
    ).where((Map<String, Object?> image) => image.containsKey('vector'));
    expect(drawings(const RecordOptions()), hasLength(1));
    expect(drawings(const RecordOptions(maxDrawingLength: 20)), isEmpty);
    expect(drawings(const RecordOptions(maxDrawingLength: 0)), isEmpty);
  });

  testWidgets(
    'a text, a box with a style and a network image, in the order they are painted',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        screen(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Hello',
                style: TextStyle(fontSize: 20, color: Color(0xff102030)),
              ),
              Container(
                width: 120,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xff00ff00),
                  border: Border.all(color: const Color(0xff0000ff), width: 3),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              SizedBox(
                width: 50,
                height: 50,
                child: Image(
                  image: const NetworkImage('https://example.com/a.png'),
                  fit: BoxFit.cover,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) =>
                          const SizedBox(),
                  frameBuilder:
                      (
                        BuildContext context,
                        Widget child,
                        int? frame,
                        bool sync,
                      ) => child,
                ),
              ),
            ],
          ),
        ),
      );
      final Map<String, Object?> root = TestReader().read(tester);
      final List<Map<String, Object?>> found = all(
        root,
      ).where((Map<String, Object?> w) => w['type'] != 'root').toList();
      // The view of the app, then the three.
      expect(found.map((Map<String, Object?> w) => w['type']), <String>[
        'view',
        'text',
        'view',
        'image',
      ]);
      expect(found[1]['text'], 'Hello');
      expect(styleOf(found[1])['fontSize'], 20);
      expect(styleOf(found[1])['color'], '#102030');
      expect(found[1]['lineBreaks'], isEmpty);
      expect(styleOf(found[2]), <String, Object?>{
        'backgroundColor': '#00ff00',
        'borderRadius': 8,
        'borderWidth': 3,
        'borderColor': '#0000ff',
      });
      expect(found[2]['y'], 20);
      expect(found[3]['src'], 'https://example.com/a.png');
      expect(found[3]['fit'], 'cover');
    },
  );

  testWidgets('widgets that only lay out are left out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        const Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: Column(children: <Widget>[Text('One')]),
          ),
        ),
      ),
    );
    final Map<String, Object?> root = TestReader().read(tester);
    expect(all(root).map((Map<String, Object?> w) => w['type']), <String>[
      'root',
      'view',
      'text',
    ]);
  });

  testWidgets('a route under an opaque one is not recorded', (
    WidgetTester tester,
  ) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const Scaffold(body: Text('Under')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const Scaffold(body: Text('Over')),
      ),
    );
    await tester.pumpAndSettle();
    final Map<String, Object?> root = TestReader().read(tester);
    final List<Object?> texts = ofType(
      root,
      'text',
    ).map((Map<String, Object?> w) => w['text']).toList();
    expect(texts, contains('Over'));
    expect(texts, isNot(contains('Under')));
  });

  testWidgets('line breaks are where the device broke the lines', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        const SizedBox(
          width: 100,
          child: Text(
            'aaaa bbbb cccc dddd eeee ffff',
            style: TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
    final Map<String, Object?> text = ofType(
      TestReader().read(tester),
      'text',
    ).single;
    final List<Object?> breaks = text['lineBreaks']! as List<Object?>;
    // The test font is as wide as it is high: five letters fit in 100 points.
    expect(breaks, <int>[5, 10, 15, 20, 25]);
  });

  testWidgets('a bold word and a link are spans', (WidgetTester tester) async {
    final TapGestureRecognizer tap = TapGestureRecognizer()..onTap = () {};
    addTearDown(tap.dispose);
    await tester.pumpWidget(
      screen(
        Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 10, color: Color(0xff000000)),
            children: <InlineSpan>[
              const TextSpan(text: 'plain '),
              const TextSpan(
                text: 'bold',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' '),
              TextSpan(
                text: 'link',
                style: const TextStyle(decoration: TextDecoration.underline),
                recognizer: tap,
              ),
            ],
          ),
        ),
      ),
    );
    final Map<String, Object?> text = ofType(
      TestReader().read(tester),
      'text',
    ).single;
    expect(text['text'], 'plain bold link');
    expect(text['spans'], <Object?>[
      <String, Object?>{
        'start': 6,
        'end': 10,
        'style': <String, Object?>{'fontWeight': 700},
      },
      <String, Object?>{
        'start': 11,
        'end': 15,
        'style': <String, Object?>{'textDecoration': 'underline'},
        'link': true,
      },
    ]);
    expect(styleOf(text).containsKey('textDecoration'), isFalse);
  });

  testWidgets('a widget among the letters is an inline box', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        const Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 10),
            children: <InlineSpan>[
              TextSpan(text: 'a'),
              WidgetSpan(
                child: SizedBox(
                  width: 12,
                  height: 12,
                  child: ColoredBox(color: Color(0xffff0000)),
                ),
              ),
              TextSpan(text: 'b'),
            ],
          ),
        ),
      ),
    );
    final Map<String, Object?> text = ofType(
      TestReader().read(tester),
      'text',
    ).single;
    expect(text['text'], 'a￼b');
    final Map<String, Object?> box =
        (text['inline']! as List<Object?>).single! as Map<String, Object?>;
    expect(box['offset'], 1);
    expect(box['width'], 12);
    final Map<String, Object?> inside =
        (box['children']! as List<Object?>).single! as Map<String, Object?>;
    expect(inside['type'], 'view');
    expect(inside['x'], 0);
    expect(styleOf(inside)['backgroundColor'], '#ff0000');
  });

  testWidgets('three kinds of checkbox are controls that hold a drawing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              Checkbox(value: true, onChanged: (bool? value) {}),
              CupertinoCheckbox(value: false, onChanged: (bool? value) {}),
              Semantics(
                checked: true,
                child: CustomPaint(size: const Size(24, 24), painter: _Tick()),
              ),
              Switch(value: true, onChanged: (bool value) {}),
              CupertinoSwitch(value: false, onChanged: (bool value) {}),
              RadioGroup<int>(
                groupValue: 1,
                onChanged: (int? value) {},
                child: const Radio<int>(value: 1),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Map<String, Object?> root = TestReader().read(tester);
    final List<Map<String, Object?>> boxes = ofType(root, 'checkbox');
    expect(boxes.map((Map<String, Object?> w) => w['checked']), <bool>[
      true,
      false,
      true,
    ]);
    for (final Map<String, Object?> box in boxes) {
      expect(
        all(box).any(
          (Map<String, Object?> w) =>
              w['type'] == 'image' && w['vector'] != null,
        ),
        isTrue,
        reason: '$box',
      );
      // One control, whatever says the same again inside it.
      expect(ofType(box, 'checkbox'), hasLength(1));
    }
    expect(
      ofType(root, 'switch').map((Map<String, Object?> w) => w['checked']),
      <bool>[true, false],
    );
    expect(ofType(root, 'radio').single['checked'], true);
  });

  testWidgets('a slider at half its track has the value 0.5', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Slider(
            value: 30,
            min: 10,
            max: 50,
            onChanged: (double value) {},
          ),
        ),
      ),
    );
    final Map<String, Object?> slider = ofType(
      TestReader().read(tester),
      'slider',
    ).single;
    expect(slider['value'], 0.5);
    expect(slider['min'], 0);
    expect(slider['max'], 1);
    expect(ofType(slider, 'image').single['vector'], isNotNull);
  });

  testWidgets(
    'a progress indicator holds a still frame while only its animation runs',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(),
                ),
                LinearProgressIndicator(value: 0.25),
              ],
            ),
          ),
        ),
      );
      final TestReader reader = TestReader();
      final List<Map<String, Object?>> first = ofType(
        reader.read(tester),
        'progress',
      );
      expect(first, hasLength(2));
      expect(first[0]['shape'], 'circular');
      expect(first[0].containsKey('value'), isFalse);
      expect(ofType(first[0], 'image').single['vector'], isNotNull);
      expect(first[1]['shape'], 'linear');
      expect(first[1]['value'], 0.25);
      // The spinner turns, and what it holds stays.
      await tester.pump(const Duration(milliseconds: 300));
      reader.now = 300;
      expect(ofType(reader.read(tester), 'progress')[0], first[0]);
      // One more reading a second after it appeared, and then it is kept again.
      await tester.pump(const Duration(milliseconds: 900));
      reader.now = 1200;
      final Map<String, Object?> second = ofType(
        reader.read(tester),
        'progress',
      )[0];
      expect(second, isNot(first[0]));
      await tester.pump(const Duration(milliseconds: 300));
      reader.now = 1500;
      expect(ofType(reader.read(tester), 'progress')[0], second);
    },
  );

  testWidgets('a password field is a password input whose value is masked', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: 'hunter2',
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TextField(controller: controller, obscureText: true),
              const TextField(keyboardType: TextInputType.emailAddress),
              const TextField(maxLines: 3),
            ],
          ),
        ),
      ),
    );
    final List<Map<String, Object?>> inputs = ofType(
      TestReader().read(tester),
      'input',
    );
    expect(inputs.map((Map<String, Object?> w) => w['inputType']), <String>[
      'password',
      'email',
      'textarea',
    ]);
    expect(inputs[0]['value'], '*******');
    expect(inputs[0]['masked'], true);
  });

  testWidgets(
    'an unmask marker around one field shows its value, and a password with it',
    (WidgetTester tester) async {
      final TextEditingController city = TextEditingController(text: 'Berlin');
      final TextEditingController secret = TextEditingController(
        text: 'hunter2',
      );
      final TextEditingController other = TextEditingController(text: 'abc');
      addTearDown(city.dispose);
      addTearDown(secret.dispose);
      addTearDown(other.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                RRUnmask(child: TextField(controller: city)),
                RRUnmask(
                  child: TextField(controller: secret, obscureText: true),
                ),
                // Around more than one field the marker is not on the password itself.
                RRUnmask(
                  child: Column(
                    children: <Widget>[
                      TextField(controller: other),
                      TextField(controller: secret, obscureText: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final List<Map<String, Object?>> inputs = ofType(
        TestReader().read(tester),
        'input',
      );
      expect(inputs.map((Map<String, Object?> w) => w['value']), <String>[
        'Berlin',
        'hunter2',
        'abc',
        '*******',
      ]);
    },
  );

  testWidgets(
    'an unmask marker shows a password only when the field is alone in it',
    (WidgetTester tester) async {
      final TextEditingController secret = TextEditingController(
        text: 'hunter2',
      );
      addTearDown(secret.dispose);
      Widget field({InputDecoration? decoration}) => TextField(
        controller: secret,
        obscureText: true,
        decoration: decoration ?? const InputDecoration(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                // Alone, in a box with a border: shown.
                RRUnmask(
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all()),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: field(),
                    ),
                  ),
                ),
                // With a label of its own: masked.
                RRUnmask(
                  child: field(
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                ),
                // With a text beside it: masked.
                RRUnmask(
                  child: Column(children: <Widget>[const Text('PIN'), field()]),
                ),
                // With a picture beside it: masked.
                RRUnmask(
                  child: Row(
                    children: <Widget>[
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: Placeholder(),
                      ),
                      RawImage(width: 20, height: 20),
                      Expanded(child: field()),
                    ],
                  ),
                ),
                // A mask marker nearer to the field wins.
                RRUnmask(child: RRMask(child: field())),
              ],
            ),
          ),
        ),
      );
      final List<Map<String, Object?>> inputs = ofType(
        TestReader().read(tester),
        'input',
      );
      expect(inputs.map((Map<String, Object?> w) => w['value']), <String>[
        'hunter2',
        '*******',
        '*******',
        '*******',
        '*******',
      ]);
    },
  );

  testWidgets('icons of an icon font are images with the outline of their letter', (
    WidgetTester tester,
  ) async {
    final File font = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (!font.existsSync()) {
      markTestSkipped('no Material Icons font on this machine');
      return;
    }
    IconFonts.reset();
    addTearDown(IconFonts.reset);
    final Uint8List bytes = font.readAsBytesSync();
    Future<ByteData?> load(String key) async {
      if (key == 'FontManifest.json') {
        const String manifest =
            '[{"family":"MaterialIcons","fonts":[{"asset":"fonts/MaterialIcons-Regular.otf"}]}]';
        return ByteData.sublistView(Uint8List.fromList(manifest.codeUnits));
      }
      return key == 'fonts/MaterialIcons-Regular.otf'
          ? ByteData.sublistView(bytes)
          : null;
    }

    await tester.runAsync(() async {
      final FontLoader loader = FontLoader('MaterialIcons')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    });
    int ready = 0;
    final IconFonts icons = IconFonts(loadAsset: load)..onReady = () => ready++;
    await tester.pumpWidget(
      screen(const Icon(Icons.add, size: 24, color: Color(0xff336699))),
    );
    final TestReader reader = TestReader(const RecordOptions(), icons);
    // Until the font is loaded the icon is an image with no picture.
    final bool waiting = reader.reading(tester).waiting;
    expect(waiting, isTrue);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(ready, 1);
    final Map<String, Object?> image = ofType(
      reader.read(tester),
      'image',
    ).single;
    expect(image['width'], 24);
    expect(image.containsKey('src'), isFalse);
    final Map<String, Object?> vector =
        image['vector']! as Map<String, Object?>;
    expect(vector['tint'], '#336699');
    expect(vector['width'], 24);
    final Map<String, Object?> path =
        (vector['children']! as List<Object?>).single! as Map<String, Object?>;
    // With more path data than the option allows, the icon has no outline.
    final TestReader short = TestReader(
      const RecordOptions(maxDrawingLength: 10, inlineIconSize: 0),
      icons,
    );
    expect(
      ofType(short.read(tester), 'image').single.containsKey('vector'),
      isFalse,
    );
    // The plus sign: twelve corners, inside the box.
    expect('L'.allMatches(path['d']! as String).length, 11);
    final Iterable<double> numbers = RegExp(r'-?\d+(\.\d+)?')
        .allMatches(path['d']! as String)
        .map((RegExpMatch m) => double.parse(m.group(0)!));
    expect(
      numbers.every((double n) => n >= 0 && n <= 24),
      isTrue,
      reason: path['d']! as String,
    );
  });

  testWidgets('a custom paint is an image with one path for each shape', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(CustomPaint(size: const Size(40, 40), painter: _Shapes())),
    );
    final Map<String, Object?> image = ofType(
      TestReader().read(tester),
      'image',
    ).single;
    expect(image['width'], 40);
    final Map<String, Object?> vector =
        image['vector']! as Map<String, Object?>;
    final List<Object?> paths = vector['children']! as List<Object?>;
    expect(paths, hasLength(3));
    final Map<String, Object?> line = paths[0]! as Map<String, Object?>;
    expect(line['d'], 'M4 4L36 36');
    expect(line['stroke'], '#112233');
    expect(line['strokeWidth'], 2);
    expect((paths[1]! as Map<String, Object?>)['fill'], '#ff0000');
    // A curve is followed with short lines.
    expect(
      'L'
          .allMatches((paths[2]! as Map<String, Object?>)['d']! as String)
          .length,
      greaterThan(4),
    );
  });

  testWidgets('a colored box is a view, not an image', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        const SizedBox(
          width: 30,
          height: 20,
          child: ColoredBox(color: Color(0x80ff0000)),
        ),
      ),
    );
    final Map<String, Object?> root = TestReader().read(tester);
    expect(ofType(root, 'image'), isEmpty);
    final Map<String, Object?> view = ofType(root, 'view').last;
    expect(view['width'], 30);
    expect(styleOf(view)['backgroundColor'], '#ff000080');
  });

  testWidgets('a scrolling column is a scrolling wireframe', (
    WidgetTester tester,
  ) async {
    final ScrollController controller = ScrollController(
      initialScrollOffset: 120,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      screen(
        SizedBox(
          height: 200,
          width: 100,
          child: SingleChildScrollView(
            controller: controller,
            child: const Column(
              children: <Widget>[
                SizedBox(height: 300),
                Text('Low'),
                SizedBox(height: 300),
              ],
            ),
          ),
        ),
      ),
    );
    final TestReader reader = TestReader();
    Map<String, Object?> scrolling = ofType(
      reader.read(tester),
      'view',
    ).firstWhere((Map<String, Object?> w) => w.containsKey('scrollY'));
    expect(scrolling['scrollY'], 120);
    expect(scrolling['height'], 200);
    expect(
      scrolling['contentHeight'],
      300 + 300 + (ofType(scrolling, 'text').single['height']! as num),
    );
    // The text is placed in the content, and stays there when the view scrolls.
    expect(ofType(scrolling, 'text').single['y'], 300);
    controller.jumpTo(40);
    await tester.pump();
    scrolling = ofType(
      reader.read(tester),
      'view',
    ).firstWhere((Map<String, Object?> w) => w.containsKey('scrollY'));
    expect(scrolling['scrollY'], 40);
    expect(ofType(scrolling, 'text').single['y'], 300);
  });

  testWidgets('a list records only the rows that are painted', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        SizedBox(
          height: 200,
          width: 100,
          child: ListView.builder(
            itemCount: 1000,
            itemExtent: 50,
            itemBuilder: (BuildContext context, int index) =>
                Text('Row $index'),
          ),
        ),
      ),
    );
    final Map<String, Object?> root = TestReader().read(tester);
    final int rows = ofType(root, 'text').length;
    expect(rows, greaterThanOrEqualTo(4));
    expect(rows, lessThan(20));
    final Map<String, Object?> list = ofType(
      root,
      'view',
    ).firstWhere((Map<String, Object?> w) => styleOf(w)['clip'] == true);
    expect(list.containsKey('scrollY'), isFalse);
    expect(list['height'], 200);
  });

  testWidgets('an opacity, a turn and a clip are on views', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        Opacity(
          opacity: 0.5,
          child: Transform.rotate(
            angle: 3.141592653589793 / 2,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const SizedBox(
                width: 40,
                height: 20,
                child: ColoredBox(color: Color(0xff0000ff)),
              ),
            ),
          ),
        ),
      ),
    );
    final List<Map<String, Object?>> views = ofType(
      TestReader().read(tester),
      'view',
    );
    expect(
      views.any((Map<String, Object?> w) => styleOf(w)['opacity'] == 0.5),
      isTrue,
    );
    final Map<String, Object?> turned = views.firstWhere(
      (Map<String, Object?> w) => styleOf(w).containsKey('transform'),
    );
    expect(styleOf(turned)['transform'], <String, Object?>{'rotation': 90});
    // Recorded with the place and size it has before the turn.
    expect(turned['x'], 0);
    expect(turned['width'], 40);
    final Map<String, Object?> clip = views.firstWhere(
      (Map<String, Object?> w) => styleOf(w)['clip'] == true,
    );
    expect(styleOf(clip)['borderRadius'], 6);
  });

  testWidgets('a blocked widget is a placeholder and its painter is not run', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        RRBlock(
          child: CustomPaint(size: const Size(40, 40), painter: _Shapes()),
        ),
      ),
    );
    final int before = _Shapes.painted;
    final Map<String, Object?> root = TestReader().read(tester);
    expect(_Shapes.painted, before);
    final Map<String, Object?> blocked = ofType(root, 'placeholder').single;
    expect(blocked['label'], 'blocked');
    expect(blocked['width'], 40);
    expect(ofType(root, 'image'), isEmpty);
  });

  testWidgets('a page is read as its widgets while it opens and closes', (
    WidgetTester tester,
  ) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        debugShowCheckedModeBanner: false,
        // Paints a picture of each page while it moves.
        theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: <TargetPlatform, PageTransitionsBuilder>{
              TargetPlatform.android: ZoomPageTransitionsBuilder(),
            },
          ),
        ),
        home: const Scaffold(body: Text('First page')),
      ),
    );
    final TestReader reader = TestReader();
    Set<Object?> texts(Map<String, Object?> root) => <Object?>{
      for (final Map<String, Object?> text in ofType(root, 'text'))
        text['text'],
    };
    // While pages move, both are there as what they show and never as a picture. A page that is
    // still all transparent is left out.
    final Set<Object?> seen = <Object?>{};
    void moving() {
      final Map<String, Object?> root = reader.read(tester);
      expect(ofType(root, 'image'), isEmpty);
      seen.addAll(texts(root));
    }

    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Second page')),
      ),
    );
    await tester.pump();
    for (int frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      moving();
    }
    expect(seen, <Object?>{'First page', 'Second page'});
    await tester.pumpAndSettle();
    expect(texts(reader.read(tester)), <Object?>{'Second page'});
    seen.clear();
    navigator.currentState!.pop();
    await tester.pump();
    for (int frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      moving();
    }
    expect(seen, <Object?>{'First page', 'Second page'});
    await tester.pumpAndSettle();
    expect(texts(reader.read(tester)), <Object?>{'First page'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('what is inside SensitiveContent is masked, and nothing else', (
    WidgetTester tester,
  ) async {
    // It shows its child once the platform has answered.
    const MethodChannel channel = MethodChannel('flutter/sensitivecontent');
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Widget card(ContentSensitivity sensitivity, Widget child) =>
        SensitiveContent(sensitivity: sensitivity, child: child);
    await tester.pumpWidget(
      screen(
        Column(
          children: <Widget>[
            const Text('Beside it'),
            card(ContentSensitivity.sensitive, const Text('Card number')),
            card(ContentSensitivity.autoSensitive, const Text('By itself')),
            card(ContentSensitivity.notSensitive, const Text('Not at all')),
            // The marker decides, on the widget itself and inside it.
            RRUnmask(
              child: card(ContentSensitivity.sensitive, const Text('Shown')),
            ),
            card(
              ContentSensitivity.sensitive,
              const RRUnmask(child: Text('Shown too')),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final TestReader reader = TestReader();
    expect(
      <Object?>[
        for (final Map<String, Object?> text in ofType(
          reader.read(tester),
          'text',
        ))
          text['text'],
      ],
      <Object?>[
        'Beside it',
        '**** ******',
        'By itself',
        'Not at all',
        'Shown',
        'Shown too',
      ],
    );
    expect(reader.reader.scan.sensitive, isTrue);
    await tester.pumpWidget(screen(const Text('Beside it')));
    reader.read(tester);
    expect(reader.reader.scan.sensitive, isFalse);
  });

  testWidgets('a string key is an identifier that selectors match', (
    WidgetTester tester,
  ) async {
    Widget app() => screen(
      Column(
        children: <Widget>[
          const SizedBox(
            key: Key('pay'),
            width: 80,
            height: 30,
            child: Center(child: Text('Pay')),
          ),
          RRIdentifier(
            identifier: 'outer',
            child: Semantics(
              identifier: 'middle',
              child: const Text('Named', key: Key('inner')),
            ),
          ),
          const Text('user@example.com'),
          const Text('Secret', key: Key('account_number')),
          const RRMask(child: Text('Hidden')),
          const RRUnmask(child: Text('other@example.com')),
        ],
      ),
    );
    await tester.pumpWidget(app());
    Map<String, Object?> root = TestReader().read(tester);
    final Map<String, Object?> pay = all(
      root,
    ).firstWhere((Map<String, Object?> w) => w['identifier'] == 'pay');
    // A widget that only lays out is a view so that the identifier has a wireframe.
    expect(pay['type'], 'view');
    expect(pay['width'], 80);
    expect(
      all(root).where((Map<String, Object?> w) => w['identifier'] == 'outer'),
      hasLength(1),
    );
    final Map<String, Object?> texts = <String, Object?>{
      for (final Map<String, Object?> w in ofType(root, 'text'))
        (w['text']! as String): w['masked'],
    };
    expect(texts, <String, Object?>{
      'Pay': null,
      'Named': null,
      // A pattern, a keyword and a marker.
      '****************': true,
      '******': true,
      'other@example.com': null,
    });
    root = TestReader(
      const RecordOptions(blockSelector: <Object>['pay']),
    ).read(tester);
    final Map<String, Object?> blocked = all(
      root,
    ).firstWhere((Map<String, Object?> w) => w['identifier'] == 'pay');
    expect(blocked['type'], 'placeholder');
    expect(blocked['label'], 'blocked');
    expect(
      ofType(root, 'text').any((Map<String, Object?> w) => w['text'] == 'Pay'),
      isFalse,
    );
  });

  testWidgets(
    'painting code that throws is left out, and the rest is recorded',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        screen(
          Column(
            children: <Widget>[
              const Text('Before'),
              CustomPaint(size: const Size(10, 10), painter: _Throws()),
              const Text('After'),
            ],
          ),
        ),
      );
      // Flutter itself reports the painter's error for its own frame.
      expect(tester.takeException(), isStateError);
      TestReader.errors.clear();
      final Map<String, Object?> root = TestReader().read(tester);
      expect(
        ofType(root, 'text').map((Map<String, Object?> w) => w['text']),
        <String>['Before', 'After'],
      );
      expect(TestReader.errors, isEmpty);
    },
  );

  testWidgets(
    'a reading leaves the layers as they were, and the next frame draws',
    (WidgetTester tester) async {
      bool on = false;
      late StateSetter set;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                set = setState;
                return Column(
                  children: <Widget>[
                    Opacity(opacity: 0.4, child: Text(on ? 'On' : 'Off')),
                    RepaintBoundary(
                      child: Switch(value: on, onChanged: (bool value) {}),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: BackdropFilter(
                        filter: ColorFilter.mode(
                          const Color(0xff000000),
                          BlendMode.srcOver,
                        ),
                        child: const SizedBox(width: 10, height: 10),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      final RenderView view = tester.binding.renderViews.first;
      final String before = view.debugLayer!.toStringDeep();
      final TestReader reader = TestReader();
      reader.read(tester);
      reader.read(tester);
      expect(view.debugLayer!.toStringDeep(), before);
      set(() => on = true);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('On'), findsOneWidget);
      final Map<String, Object?> root = reader.read(tester);
      expect(ofType(root, 'text').single['text'], 'On');
      expect(ofType(root, 'switch').single['checked'], true);
    },
  );

  testWidgets(
    'a reading moves no layer that a widget keeps: a text field, a follower, a shader mask',
    (WidgetTester tester) async {
      final LayerLink link = LayerLink();
      final TextEditingController controller = TextEditingController(
        text: 'Typed',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Fields')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                const SizedBox(height: 40),
                TextField(controller: controller),
                Opacity(opacity: 0.5, child: TextField(controller: controller)),
                RepaintBoundary(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CompositedTransformTarget(
                      link: link,
                      child: const Text('Leader'),
                    ),
                  ),
                ),
                CompositedTransformFollower(
                  link: link,
                  offset: const Offset(0, 20),
                  child: const Text('Follower'),
                ),
                ShaderMask(
                  shaderCallback: (Rect bounds) => const LinearGradient(
                    colors: <Color>[Color(0xff000000), Color(0xffffffff)],
                  ).createShader(bounds),
                  child: const Text('Masked by a shader'),
                ),
                Transform.rotate(
                  angle: 0.2,
                  filterQuality: FilterQuality.low,
                  child: const Text('Turned'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final RenderView view = tester.binding.renderViews.first;
      // The text of the layers, without the shaders, which are new objects at every paint.
      String layers() => view.debugLayer!.toStringDeep().replaceAll(
        RegExp(r"Instance of '[^']*'|#[0-9a-f]{5}"),
        '',
      );
      final String before = layers();
      expect(before, contains('LeaderLayer'));
      expect(before, contains('FollowerLayer'));
      expect(before, contains('ShaderMaskLayer'));
      final TestReader reader = TestReader();
      final Map<String, Object?> root = reader.read(tester);
      expect(layers(), before);
      reader.read(tester);
      expect(layers(), before);
      expect(ofType(root, 'input'), hasLength(2));
      final List<Object?> texts = ofType(
        root,
        'text',
      ).map((Map<String, Object?> w) => w['text']).toList();
      expect(texts, containsAll(<String>['Leader', 'Follower', 'Turned']));
    },
  );

  testWidgets(
    'a gradient that repeats is one gradient with its stops repeated',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        screen(
          const SizedBox(
            width: 100,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment(-0.5, 0),
                  colors: <Color>[Color(0xffff0000), Color(0xff0000ff)],
                  stops: <double>[0.5, 0.5],
                  tileMode: TileMode.repeated,
                ),
              ),
            ),
          ),
        ),
      );
      final Map<String, Object?> view = ofType(
        TestReader().read(tester),
        'view',
      ).last;
      final Map<String, Object?> gradient =
          styleOf(view)['backgroundGradient']! as Map<String, Object?>;
      // The gradient is a quarter of the box wide, so it is there four times.
      expect(gradient['from'], <num>[0, 0.5]);
      expect(gradient['to'], <num>[1, 0.5]);
      expect(
        (gradient['stops']! as List<Object?>).map(
          (Object? stop) => (stop! as Map<String, Object?>)['offset'],
        ),
        <num>[0.125, 0.125, 0.375, 0.375, 0.625, 0.625, 0.875, 0.875],
      );
    },
  );

  testWidgets(
    'a wireframe keeps its ID between readings, and no ID is used twice',
    (WidgetTester tester) async {
      Widget app(bool second) => screen(
        Column(
          children: <Widget>[
            const Text('Stays'),
            if (second) const Text('Comes'),
            CustomPaint(
              size: const Size(10, 10),
              painter: _Tick(),
              child: const SizedBox(width: 10, height: 10),
            ),
          ],
        ),
      );
      await tester.pumpWidget(app(false));
      final TestReader reader = TestReader();
      final Map<String, Object?> first = reader.read(tester);
      await tester.pumpWidget(app(true));
      final Map<String, Object?> second = reader.read(tester);
      int idOf(Map<String, Object?> root, String text) =>
          ofType(
                root,
                'text',
              ).firstWhere((Map<String, Object?> w) => w['text'] == text)['id']!
              as int;
      expect(idOf(second, 'Stays'), idOf(first, 'Stays'));
      expect(
        ofType(second, 'image').single['id'],
        ofType(first, 'image').single['id'],
      );
      final List<Object?> ids = all(
        second,
      ).map((Map<String, Object?> w) => w['id']).toList();
      expect(ids.toSet().length, ids.length);
      expect(
        all(first).map((Map<String, Object?> w) => w['id']),
        isNot(contains(idOf(second, 'Comes'))),
      );
    },
  );

  testWidgets('a decoration with sides that differ, a gradient and a shadow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      screen(
        Column(
          children: <Widget>[
            Container(
              width: 100,
              height: 50,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xffff0000), width: 2),
                ),
              ),
            ),
            Container(
              width: 100,
              height: 50,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Color(0xff000000), Color(0xffffffff)],
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final Map<String, Object?> root = TestReader().read(tester);
    // The one side is a drawing over the box (feature spec 011, rule 21).
    final Map<String, Object?> side = ofType(root, 'image').single;
    expect(side['width'], 100);
    expect(side['height'], 50);
    final Map<String, Object?> path =
        ((side['vector']! as Map<String, Object?>)['children']!
                    as List<Object?>)
                .single!
            as Map<String, Object?>;
    expect(path['fill'] ?? path['stroke'], '#ff0000');
    final Map<String, Object?> filled = ofType(root, 'view').firstWhere(
      (Map<String, Object?> w) => styleOf(w).containsKey('backgroundGradient'),
    );
    expect(styleOf(filled)['backgroundGradient'], <String, Object?>{
      'type': 'linear',
      'stops': <Object?>[
        <String, Object?>{'offset': 0, 'color': '#000000'},
        <String, Object?>{'offset': 1, 'color': '#ffffff'},
      ],
      'from': <num>[0, 0.5],
      'to': <num>[1, 0.5],
    });
    final Map<String, Object?> shadow =
        styleOf(filled)['shadow']! as Map<String, Object?>;
    expect(shadow['color'], '#00000040');
    expect(shadow['offsetY'], 2);
    expect(shadow['blur'], closeTo(5.6, 0.05));
  });

  testWidgets('what is drawn between two children is recorded between them', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: _Between(children: <Widget>[Text('under'), Text('over')]),
        ),
      ),
    );
    final Map<String, Object?> root = TestReader().read(tester);
    final List<String> order = <String>[
      for (final Map<String, Object?> node in all(root))
        if (node['type'] == 'text')
          node['text']! as String
        else if (node['type'] == 'image')
          'drawing',
    ];
    expect(order, <String>['under', 'drawing', 'over']);
  });
}

/// Paints its first child, then a line of its own, then its second child, as a segmented
/// control paints its dividers, its thumb and its labels.
class _Between extends MultiChildRenderObjectWidget {
  const _Between({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBetween();
}

class _BetweenData extends ContainerBoxParentData<RenderBox> {}

class _RenderBetween extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BetweenData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BetweenData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BetweenData) {
      child.parentData = _BetweenData();
    }
  }

  @override
  void performLayout() {
    double y = 0;
    RenderBox? child = firstChild;
    while (child != null) {
      child.layout(const BoxConstraints(maxWidth: 200), parentUsesSize: true);
      (child.parentData! as _BetweenData).offset = Offset(0, y);
      y += child.size.height;
      child = childAfter(child);
    }
    size = constraints.constrain(Size(200, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final RenderBox first = firstChild!;
    final RenderBox second = childAfter(first)!;
    context.paintChild(first, offset);
    final Paint line = Paint()
      ..color = const Color(0xff112233)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    context.canvas.drawLine(
      offset + const Offset(2, 2),
      offset + const Offset(60, 20),
      line,
    );
    context.canvas.drawLine(
      offset + const Offset(60, 2),
      offset + const Offset(2, 20),
      line,
    );
    context.paintChild(
      second,
      offset + (second.parentData! as _BetweenData).offset,
    );
  }
}
