import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/src/internal/privacy/masker.dart';
import 'package:rrmobile_record/src/internal/privacy/privacy_rules.dart';
import 'package:rrmobile_record/src/internal/privacy/mask_text_rules.dart';
import 'package:rrmobile_record/src/internal/tree/values.dart';
import 'package:rrmobile_record/src/internal/tree/wireframe.dart';
import 'package:rrmobile_record/src/options.dart';

/// The privacy rules that need no widget: specs/api/privacy.md.
void main() {
  late List<Object> errors;

  setUp(() => errors = <Object>[]);

  // Until RecordOptions defaults to the built-in lists, the tests name them.
  RecordOptions builtIn({
    bool maskAllInputs = true,
    Map<InputKind, bool> maskInputOptions = const <InputKind, bool>{},
    List<Object> blockSelector = const <Object>[],
    List<Object> ignoreSelector = const <Object>[],
    List<Object> maskTextSelector = const <Object>[],
    List<String> maskTextKeywords = builtInMaskTextKeywords,
    String Function(String, ViewInfo)? maskTextFn,
    String Function(String, ViewInfo)? maskInputFn,
    String? Function(String, ViewInfo)? transformImageUrlFn,
  }) => RecordOptions(
    maskAllInputs: maskAllInputs,
    maskInputOptions: maskInputOptions,
    blockSelector: blockSelector,
    ignoreSelector: ignoreSelector,
    maskTextSelector: maskTextSelector,
    maskTextKeywords: maskTextKeywords,
    maskTextPatterns: builtInMaskTextPatterns,
    maskTextFn: maskTextFn,
    maskInputFn: maskInputFn,
    transformImageUrlFn: transformImageUrlFn,
  );

  Wireframe text(String value, {MaskScope mask = MaskScope.byDefault}) =>
      Wireframe(2, WireframeType.text, 0, 0, 10, 10)
        ..text = value
        ..mask = mask;

  group('words of an identifier', () {
    test(
      'split at other characters, at a capital after a small letter, and at digits',
      () {
        expect(PrivacyRules.words('card_number'), <String>['card', 'number']);
        expect(PrivacyRules.words('cardNumber'), <String>['card', 'number']);
        expect(PrivacyRules.words('card-number-2'), <String>[
          'card',
          'number',
          '2',
        ]);
        expect(PrivacyRules.words('discard_button'), <String>[
          'discard',
          'button',
        ]);
        expect(PrivacyRules.words('shopping_cart'), <String>[
          'shopping',
          'cart',
        ]);
        expect(PrivacyRules.words('IBAN.field12a'), <String>[
          'iban',
          'field',
          '12',
          'a',
        ]);
        expect(PrivacyRules.words('pin2fa'), <String>['pin', '2', 'fa']);
        expect(PrivacyRules.words('Ünlü_Straße'), <String>['ünlü', 'straße']);
        expect(PrivacyRules.words('--'), isEmpty);
      },
    );
  });

  group('flags', () {
    test('keywords match whole words, ignoring case', () {
      final PrivacyRules rules = PrivacyRules(builtIn(), errors.add);
      expect(rules.flags('card_number') & PrivacyRules.keyword, isNot(0));
      expect(rules.flags('userEmail') & PrivacyRules.keyword, isNot(0));
      expect(rules.flags('PIN') & PrivacyRules.keyword, isNot(0));
      expect(rules.flags('otp2') & PrivacyRules.keyword, isNot(0));
      expect(rules.flags('discard_button'), 0);
      expect(rules.flags('shopping_cart'), 0);
      expect(rules.flags('spinner'), 0);
      expect(rules.flags(null), 0);
    });

    test(
      'keywords of the app replace the built-in list, and an empty list turns them off',
      () {
        final PrivacyRules own = PrivacyRules(
          builtIn(maskTextKeywords: <String>['Salary']),
          errors.add,
        );
        expect(own.flags('monthlySalary'), PrivacyRules.keyword);
        expect(own.flags('card_number'), 0);
        final PrivacyRules none = PrivacyRules(
          builtIn(maskTextKeywords: <String>[]),
          errors.add,
        );
        expect(none.flags('card_number'), 0);
      },
    );

    test('selectors match whole strings and regular expressions', () {
      final PrivacyRules rules = PrivacyRules(
        builtIn(
          blockSelector: <Object>['map', RegExp('^ad_')],
          ignoreSelector: <Object>['search'],
          maskTextSelector: <Object>[RegExp(r'total$')],
          maskTextKeywords: <String>[],
        ),
        errors.add,
      );
      expect(rules.flags('map'), PrivacyRules.block);
      expect(rules.flags('map_view'), 0);
      expect(rules.flags('ad_banner'), PrivacyRules.block);
      expect(rules.flags('bad_banner'), 0);
      expect(rules.flags('search'), PrivacyRules.ignore);
      expect(rules.flags('order_total'), PrivacyRules.mask);
      expect(rules.flags(null), 0);
      expect(errors, isEmpty);
    });

    test('a matcher of the wrong type is reported once and left out', () {
      final PrivacyRules rules = PrivacyRules(
        builtIn(blockSelector: <Object>[42, 'map']),
        errors.add,
      );
      expect(errors, hasLength(1));
      expect(errors.single, isA<RRMobileError>());
      expect(rules.flags('map'), PrivacyRules.block);
      expect(rules.flags('42'), 0);
      expect(errors, hasLength(1));
    });

    test(
      'inputs are masked by default, and by kind when maskAllInputs is false',
      () {
        expect(
          PrivacyRules(builtIn(), errors.add).masksInput(InputKind.text),
          isTrue,
        );
        final PrivacyRules some = PrivacyRules(
          builtIn(
            maskAllInputs: false,
            maskInputOptions: <InputKind, bool>{
              InputKind.email: true,
              InputKind.tel: false,
            },
          ),
          errors.add,
        );
        expect(some.masksInput(InputKind.email), isTrue);
        expect(some.masksInput(InputKind.tel), isFalse);
        expect(some.masksInput(InputKind.text), isFalse);
        expect(some.masksInput(InputKind.select), isFalse);
        expect(some.masksInput(null), isFalse);
      },
    );
  });

  group('which control wins', () {
    final PrivacyRules rules = PrivacyRules(builtIn(), (_) {});
    final PrivacyRules open = PrivacyRules(
      builtIn(maskAllInputs: false),
      (_) {},
    );

    test('rule 1: block wins over every other control', () {
      expect(
        PrivacyRules.blocks(PrivacyRules.block | PrivacyRules.mask),
        isTrue,
      );
      expect(PrivacyRules.blocks(0, marker: true), isTrue);
      expect(
        PrivacyRules.blocks(PrivacyRules.mask | PrivacyRules.ignore),
        isFalse,
      );
    });

    test(
      'rule 2: a password input is masked unless the unmask marker is on it',
      () {
        for (final MaskScope scope in MaskScope.values) {
          expect(
            open.inputScope(kind: InputKind.text, password: true, scope: scope),
            MaskScope.always,
            reason: 'an unmask marker around it does not unmask it ($scope)',
          );
        }
        expect(
          open.inputScope(
            kind: null,
            password: true,
            scope: MaskScope.never,
            unmaskMarker: true,
          ),
          MaskScope.never,
        );
        expect(
          open.inputScope(
            kind: null,
            password: true,
            scope: MaskScope.always,
            maskMarker: true,
            unmaskMarker: true,
          ),
          MaskScope.always,
        );
      },
    );

    test('rule 3: the marker on the widget decides', () {
      expect(PrivacyRules.ownScope(maskMarker: true), MaskScope.always);
      expect(PrivacyRules.ownScope(unmaskMarker: true), MaskScope.never);
      // An unmask marker wins over maskTextSelector and the toolkit's mark: rule 3 is first.
      expect(
        PrivacyRules.ownScope(
          unmaskMarker: true,
          flags: PrivacyRules.mask,
          sensitive: true,
        ),
        MaskScope.never,
      );
      expect(
        PrivacyRules.ownScope(maskMarker: true, unmaskMarker: true),
        MaskScope.always,
      );
    });

    test('rule 4: maskTextSelector or the mark of the toolkit masks', () {
      expect(PrivacyRules.ownScope(flags: PrivacyRules.mask), MaskScope.always);
      expect(PrivacyRules.ownScope(sensitive: true), MaskScope.always);
      expect(PrivacyRules.ownScope(), MaskScope.byDefault);
      // A keyword is no selector: it applies to texts only, at rule 7.
      expect(
        PrivacyRules.ownScope(flags: PrivacyRules.keyword),
        MaskScope.byDefault,
      );
    });

    test('rule 5: the nearest widget around that says something decides', () {
      expect(
        PrivacyRules.scopeOf(MaskScope.byDefault, MaskScope.never),
        MaskScope.never,
      );
      expect(
        PrivacyRules.scopeOf(MaskScope.byDefault, MaskScope.always),
        MaskScope.always,
      );
      expect(
        PrivacyRules.scopeOf(MaskScope.never, MaskScope.always),
        MaskScope.never,
      );
      expect(
        PrivacyRules.scopeOf(MaskScope.always, MaskScope.never),
        MaskScope.always,
      );
      // Inputs follow the scope around them before the options.
      expect(
        rules.inputScope(
          kind: InputKind.text,
          password: false,
          scope: MaskScope.never,
        ),
        MaskScope.never,
      );
      expect(
        open.inputScope(
          kind: InputKind.text,
          password: false,
          scope: MaskScope.always,
        ),
        MaskScope.always,
      );
    });

    test('rule 6: maskAllInputs and maskInputOptions decide for an input', () {
      expect(
        rules.inputScope(
          kind: InputKind.text,
          password: false,
          scope: MaskScope.byDefault,
        ),
        MaskScope.always,
      );
      expect(
        open.inputScope(
          kind: InputKind.text,
          password: false,
          scope: MaskScope.byDefault,
        ),
        MaskScope.never,
      );
      final PrivacyRules select = PrivacyRules(
        builtIn(
          maskAllInputs: false,
          maskInputOptions: <InputKind, bool>{InputKind.select: true},
        ),
        (_) {},
      );
      expect(
        select.inputScope(
          kind: InputKind.select,
          password: false,
          scope: MaskScope.byDefault,
        ),
        MaskScope.always,
      );
    });

    test('rule 7: other text is masked by a keyword or a pattern', () {
      expect(
        PrivacyRules.textScope(MaskScope.byDefault, PrivacyRules.keyword),
        MaskScope.always,
      );
      expect(
        PrivacyRules.textScope(MaskScope.byDefault, 0),
        MaskScope.byDefault,
      );
      // An unmask marker around it wins over a keyword.
      expect(
        PrivacyRules.textScope(MaskScope.never, PrivacyRules.keyword),
        MaskScope.never,
      );
      final Masker masker = Masker(builtIn(), (_) {});
      expect(masker.node(text('ada@example.com')).props['masked'], isTrue);
      expect(
        masker
            .node(text('ada@example.com', mask: MaskScope.never))
            .props['masked'],
        isNull,
      );
      expect(masker.node(text('3 items')).props['masked'], isNull);
    });

    test('ignore applies to inputs only', () {
      expect(PrivacyRules.ignores(PrivacyRules.ignore, isInput: true), isTrue);
      expect(PrivacyRules.ignores(0, isInput: true, marker: true), isTrue);
      expect(
        PrivacyRules.ignores(PrivacyRules.ignore, isInput: false),
        isFalse,
      );
      expect(PrivacyRules.ignores(0, isInput: true), isFalse);
    });
  });

  group('masker', () {
    test(
      'the built-in patterns find emails, card numbers and phone numbers',
      () {
        final Masker masker = Masker(builtIn(), errors.add);
        Object? shown(String value) => masker.node(text(value)).props['text'];
        expect(
          shown('Mail me at ada@example.com today'),
          '**** ** ** *************** *****',
        );
        expect(shown('4111 1111 1111 1111'), '**** **** **** ****');
        expect(shown('4111-1111-1111-1111'), '*******************');
        expect(shown('Call +44 20 7946 0958'), '**** *** ** **** ****');
        expect(shown('3 items'), '3 items');
        expect(shown('Total: 42.00'), 'Total: 42.00');
        // The phone expression also finds other long numbers. The spec says so.
        expect(shown('Order 1234567'), '***** *******');
        expect(shown('2026-12-11'), '**********');
      },
    );

    test('the email pattern is answered as the expression answers it', () {
      final RegExp email = builtInMaskTextPatterns.first;
      const List<String> texts = <String>[
        'ada@example.com',
        'Mail me at ada@example.com today',
        'a@b.c',
        '@example.com',
        'ada@',
        'ada@example',
        'ada@example.',
        'ada@.com',
        'ada @example.com',
        'ada@ example.com',
        'a@@b.co',
        'x@y@z.io',
        'no address here',
        'ada+tag%x_y.z-w@sub-domain.example.co.uk',
        'é@example.com',
        '',
        '@',
      ];
      for (final String value in texts) {
        expect(
          patternMatches(email, value),
          email.hasMatch(value),
          reason: value,
        );
      }
    });

    test('a long text with no email address in it is answered at once', () {
      final Masker masker = Masker(builtIn(), errors.add);
      final Stopwatch watch = Stopwatch()..start();
      for (final String value in <String>[
        'a' * 50000,
        'a-' * 25000,
        '${'a' * 50000}@',
        '${'a@' * 25000}b',
      ]) {
        expect(masker.node(text(value)).props['text'], value);
      }
      // The expression itself takes about 25 seconds for the first of these.
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('an empty list of patterns turns them off', () {
      final Masker masker = Masker(
        const RecordOptions(maskTextPatterns: <RegExp>[]),
        errors.add,
      );
      expect(
        masker.node(text('ada@example.com')).props['text'],
        'ada@example.com',
      );
    });

    test(
      'a masked text keeps its shape, its line breaks and its inline boxes',
      () {
        final Masker masker = Masker(builtIn(), errors.add);
        final Wireframe icon = Wireframe(9, WireframeType.image, 0, 0, 12, 12);
        final Wireframe wireframe =
            text('Ada ￼ Lovelace\nLondon', mask: MaskScope.always)
              ..lineBreaks = <int>[15]
              ..spans = <Map<String, Object?>>[
                <String, Object?>{
                  'start': 0,
                  'end': 3,
                  'style': <String, Object?>{'fontSize': 14.0},
                },
              ]
              ..inline = <InlineBox>[
                InlineBox(
                  offset: 4,
                  width: 12,
                  height: 12.5,
                  children: <Wireframe>[icon],
                ),
              ];
        final Node node = masker.node(wireframe);
        expect(node.props['text'], '*** ￼ ********\n******');
        expect(node.props['masked'], isTrue);
        expect(node.props['lineBreaks'], <int>[15]);
        expect(node.props['spans'], <Object?>[
          <String, Object?>{
            'start': 0,
            'end': 3,
            'style': <String, Object?>{'fontSize': 14},
          },
        ]);
        final List<Object?> inline = node.props['inline']! as List<Object?>;
        final Map<String, Object?> box = inline.single! as Map<String, Object?>;
        expect(box['offset'], 4);
        expect(box['width'], 12);
        expect(box['height'], 12.5);
        expect(
          (box['children']! as List<Object?>).single,
          isA<Map<String, Object?>>(),
        );

        final Node kept = masker.node(
          text('ada@example.com', mask: MaskScope.never),
        );
        expect(kept.props['text'], 'ada@example.com');
        expect(kept.props.containsKey('masked'), isFalse);
      },
    );

    test('a text on one line says so with an empty list of line breaks', () {
      final Masker masker = Masker(
        builtIn(
          maskTextFn: (String value, ViewInfo view) =>
              value == 'secret' ? '[6]' : '*' * value.length,
        ),
        errors.add,
      );
      expect(
        masker
            .node(
              text('One line.', mask: MaskScope.never)..lineBreaks = <int>[],
            )
            .props['lineBreaks'],
        <int>[],
      );
      expect(
        masker
            .node(
              text('One line.', mask: MaskScope.always)..lineBreaks = <int>[],
            )
            .props['lineBreaks'],
        <int>[],
      );
      expect(
        masker
            .node(text('One line.', mask: MaskScope.never))
            .props
            .containsKey('lineBreaks'),
        isFalse,
      );
      // A mask that changes the length of the text leaves the list out.
      expect(
        masker
            .node(text('secret', mask: MaskScope.always)..lineBreaks = <int>[])
            .props
            .containsKey('lineBreaks'),
        isFalse,
      );
    });

    test(
      'a mask function that changes the length drops lineBreaks, spans and inline',
      () {
        final Masker masker = Masker(
          builtIn(maskTextFn: (String value, ViewInfo view) => 'hidden'),
          errors.add,
        );
        final Node node = masker.node(
          text('a ￼ b', mask: MaskScope.always)
            ..lineBreaks = <int>[2]
            ..spans = <Map<String, Object?>>[
              <String, Object?>{'start': 0, 'end': 1},
            ]
            ..inline = <InlineBox>[InlineBox(offset: 2, width: 4, height: 4)],
        );
        expect(node.props['text'], 'hidden');
        expect(node.props['masked'], isTrue);
        expect(node.props.containsKey('lineBreaks'), isFalse);
        expect(node.props.containsKey('spans'), isFalse);
        expect(node.props.containsKey('inline'), isFalse);
      },
    );

    test(
      'a mask function of the same length that moves an inline character drops inline',
      () {
        final Masker masker = Masker(
          builtIn(
            maskTextFn: (String value, ViewInfo view) => '*' * value.length,
          ),
          errors.add,
        );
        final Node node = masker.node(
          text('a ￼ b', mask: MaskScope.always)
            ..lineBreaks = <int>[]
            ..inline = <InlineBox>[InlineBox(offset: 2, width: 4, height: 4)],
        );
        expect(node.props['text'], '*****');
        expect(node.props['lineBreaks'], <int>[]);
        expect(node.props.containsKey('inline'), isFalse);
      },
    );

    test(
      "the app's functions mask, see a ViewInfo, and a failing one still masks",
      () {
        final List<ViewInfo> seen = <ViewInfo>[];
        final Masker masker = Masker(
          builtIn(
            maskTextFn: (String value, ViewInfo view) {
              seen.add(view);
              return '[${value.length}]';
            },
            maskInputFn: (String value, ViewInfo view) =>
                throw StateError('boom'),
          ),
          errors.add,
        );
        final Node node = masker.node(
          text('secret', mask: MaskScope.always)
            ..identifier = 'note'
            ..lineBreaks = <int>[3],
        );
        expect(node.props['text'], '[6]');
        expect(node.props.containsKey('lineBreaks'), isFalse);
        expect(seen.single.kind, ViewKind.text);
        expect(seen.single.identifier, 'note');
        expect(seen.single.inputKind, isNull);

        final Wireframe input = Wireframe(3, WireframeType.input, 0, 0, 10, 10)
          ..value = 'hunter2'
          ..mask = MaskScope.always
          ..inputKind = InputKind.email;
        final Node masked = masker.node(input);
        expect(masked.props['value'], '*******');
        expect(masked.props['masked'], isTrue);
        expect(masked.props['inputType'], 'email');
        expect(errors, hasLength(1));
      },
    );

    test('a failing maskTextFn falls back to the built-in mask', () {
      final Masker masker = Masker(
        builtIn(
          maskTextFn: (String value, ViewInfo view) => throw StateError('boom'),
        ),
        errors.add,
      );
      expect(
        masker.node(text('top secret', mask: MaskScope.always)).props['text'],
        '*** ******',
      );
      expect(errors, hasLength(1));
    });

    test(
      'a password input is always masked, and tells the function it is one',
      () {
        final List<ViewInfo> seen = <ViewInfo>[];
        final RecordOptions options = builtIn(
          maskAllInputs: false,
          maskInputFn: (String value, ViewInfo view) {
            seen.add(view);
            return '#' * value.length;
          },
        );
        final PrivacyRules rules = PrivacyRules(options, errors.add);
        final Masker masker = Masker(options, errors.add);
        final Wireframe input = Wireframe(3, WireframeType.input, 0, 0, 10, 10)
          ..identifier = 'login'
          ..value = 'hunter2'
          ..password = true
          ..inputKind = InputKind.text;
        input.mask = rules.inputScope(
          kind: input.inputKind,
          password: true,
          scope: MaskScope.never,
        );
        final Node node = masker.node(input);
        expect(node.props['inputType'], 'password');
        expect(node.props['value'], '#######');
        expect(node.props['masked'], isTrue);
        expect(seen.single.isPassword, isTrue);
        expect(seen.single.inputKind, isNull);
        expect(seen.single.kind, ViewKind.input);
        expect(seen.single.identifier, 'login');
      },
    );

    test(
      'an unmasked input is written as typed, with its inputType from props first',
      () {
        final Masker masker = Masker(builtIn(), errors.add);
        final Wireframe input = Wireframe(3, WireframeType.input, 0, 0, 10, 10)
          ..value = 'Ada'
          ..mask = MaskScope.never
          ..inputKind = InputKind.search
          ..put('inputType', 'textarea');
        final Node node = masker.node(input);
        expect(node.props['value'], 'Ada');
        expect(node.props['inputType'], 'textarea');
        expect(node.props.containsKey('masked'), isFalse);
        // An input with no value has an empty one.
        final Node empty = masker.node(
          Wireframe(4, WireframeType.input, 0, 0, 10, 10)
            ..mask = MaskScope.never,
        );
        expect(empty.props['value'], '');
        expect(empty.props['inputType'], 'text');
      },
    );

    test(
      'the owner identifier is what the function sees for a part of a widget',
      () {
        final List<ViewInfo> seen = <ViewInfo>[];
        final Masker masker = Masker(
          builtIn(
            maskTextFn: (String value, ViewInfo view) {
              seen.add(view);
              return value;
            },
          ),
          errors.add,
        );
        masker.node(
          text('Pay', mask: MaskScope.always)..ownerIdentifier = 'pay_button',
        );
        expect(seen.single.identifier, 'pay_button');
      },
    );

    test(
      'image addresses go through the function, and null makes a placeholder',
      () {
        final List<ViewInfo> seen = <ViewInfo>[];
        final Masker masker = Masker(
          builtIn(
            transformImageUrlFn: (String url, ViewInfo view) {
              seen.add(view);
              if (url.contains('boom')) {
                throw StateError('boom');
              }
              return url.contains('private') ? null : url.split('?').first;
            },
          ),
          errors.add,
        );
        Node image(String url) => masker.node(
          Wireframe(4, WireframeType.image, 0, 0, 10, 10)
            ..src = url
            ..identifier = 'avatar'
            ..put('fit', 'cover'),
        );
        final Node open = image('https://example.com/a.png?token=1');
        expect(open.type, WireframeType.image);
        expect(open.props['src'], 'https://example.com/a.png');
        expect(open.props['fit'], 'cover');
        expect(seen.first.kind, ViewKind.image);
        expect(seen.first.identifier, 'avatar');
        final Node hidden = image('https://example.com/private/b.png');
        expect(hidden.type, WireframeType.placeholder);
        expect(hidden.props.containsKey('src'), isFalse);
        expect(hidden.props.containsKey('fit'), isFalse);
        expect(hidden.props['label'], 'image');
        // A function that throws keeps the address back too.
        final Node failed = image('https://example.com/boom.png');
        expect(failed.type, WireframeType.placeholder);
        expect(errors, hasLength(1));
      },
    );

    test(
      'a data URL is written as it is and the function is not called for it',
      () {
        int calls = 0;
        final Masker masker = Masker(
          builtIn(
            transformImageUrlFn: (String url, ViewInfo view) {
              calls++;
              return null;
            },
          ),
          errors.add,
        );
        final Node node = masker.node(
          Wireframe(4, WireframeType.image, 0, 0, 24, 24)
            ..src = 'data:image/png;base64,AAAA',
        );
        expect(node.type, WireframeType.image);
        expect(node.props['src'], 'data:image/png;base64,AAAA');
        expect(calls, 0);
      },
    );

    test('without a function the full address is recorded', () {
      final Node node = Masker(builtIn(), errors.add).node(
        Wireframe(4, WireframeType.image, 0, 0, 10, 10)
          ..src = 'https://example.com/a.png?x=1',
      );
      expect(node.props['src'], 'https://example.com/a.png?x=1');
    });

    test('a blocked widget comes as a placeholder and is written as one', () {
      final Node node = Masker(builtIn(), errors.add).node(
        Wireframe(5, WireframeType.placeholder, 1, 2, 30, 40)
          ..put('label', 'blocked'),
      );
      expect(node.toMap(), <String, Object?>{
        'id': 5,
        'type': 'placeholder',
        'x': 1,
        'y': 2,
        'width': 30,
        'height': 40,
        'label': 'blocked',
      });
    });

    test(
      'the root has no position, whole numbers are written as integers, and order is kept',
      () {
        final Wireframe root =
            Wireframe(1, WireframeType.root, 0, 0, 411, 891.4)..add(
              Wireframe(2, WireframeType.view, 16, 8.5, 100, 20)
                ..identifier = 'card'
                ..putStyle('borderRadius', 28.0)
                ..putStyle('opacity', 0.5)
                ..put('scrollY', 120.0),
            );
        final Map<String, Object?> map = Masker(
          builtIn(),
          errors.add,
        ).node(root).toMap();
        expect(map.keys, <String>['id', 'type', 'width', 'height', 'children']);
        expect(map['width'], isA<int>());
        expect(map['height'], 891.4);
        final Map<String, Object?> child =
            (map['children']! as List<Object?>).single! as Map<String, Object?>;
        expect(child.keys, <String>[
          'id',
          'type',
          'x',
          'y',
          'width',
          'height',
          'identifier',
          'style',
          'scrollY',
        ]);
        expect(child['x'], isA<int>());
        expect(child['y'], 8.5);
        expect(
          (child['style']! as Map<String, Object?>)['borderRadius'],
          isA<int>(),
        );
        expect(child['scrollY'], isA<int>());
      },
    );
  });

  group('wholeNumbers', () {
    test(
      'turns whole doubles into ints, keeps the rest, and copies only what changed',
      () {
        expect(wholeNumbers(12.0), isA<int>());
        expect(wholeNumbers(12.5), 12.5);
        expect(wholeNumbers(double.nan), 0);
        expect(wholeNumbers(double.infinity), 0);
        expect(wholeNumbers('12.0'), '12.0');
        final Map<String, Object?> same = <String, Object?>{'a': 1.5, 'b': 'x'};
        expect(identical(wholeNumbers(same), same), isTrue);
        final Object? changed = wholeNumbers(<String, Object?>{
          'list': <Object?>[1.0, 2.5],
        });
        expect(
          ((changed! as Map<String, Object?>)['list']! as List<Object?>).first,
          isA<int>(),
        );
      },
    );
  });
}
