import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';

// Rows TXT-51 to TXT-56 of the Text section: text the app updates by itself, content marked
// as sensitive, sizes that follow the text size, and text in several languages.

/// A fixed moment for the formatted dates, so the row shows the same values every day.
final DateTime _sampleDate = DateTime(2026, 3, 14, 9, 30);

/// TXT-51: a clock and a countdown that change each second, behind the row's switch, and
/// values formatted with intl.
class Txt51 extends StatefulWidget {
  const Txt51({super.key});

  @override
  State<Txt51> createState() => _Txt51State();
}

class _Txt51State extends State<Txt51> {
  Timer? _clock;
  DateTime? _now;

  /// The countdown is a stream; it starts from 60 each time the switch is turned on.
  Stream<int>? _countdown;

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _toggle(bool on) {
    _clock?.cancel();
    _clock = null;
    setState(() {
      if (on) {
        _now = DateTime.now();
        _clock = Timer.periodic(
          const Duration(seconds: 1),
          (_) => setState(() => _now = DateTime.now()),
        );
        _countdown = Stream<int>.periodic(
          const Duration(seconds: 1),
          (tick) => 59 - tick,
        ).take(60);
      } else {
        _now = null;
        _countdown = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final running = _clock != null;
    final now = _now;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('TXT-51-switch'),
          label: 'Run the clock and the countdown',
          value: running,
          onChanged: _toggle,
        ),
        const Caption('A clock, from Timer.periodic'),
        Text(
          now == null ? 'Clock: off' : DateFormat.Hms(locale).format(now),
          key: const Key('TXT-51-clock'),
          style: AppType.titleMedium,
        ),
        const Caption('A countdown, from a StreamBuilder'),
        StreamBuilder<int>(
          stream: _countdown,
          initialData: 60,
          builder: (context, snapshot) => Text(
            _countdown == null
                ? 'Countdown: off'
                : 'Sale ends in ${snapshot.data ?? 0} seconds',
            key: const Key('TXT-51-countdown'),
            style: AppType.titleMedium,
          ),
        ),
        Caption('Values formatted with intl, in $locale and in de'),
        for (final tag in <String>{locale, 'de'})
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              <String>[
                NumberFormat.decimalPattern(tag).format(1234567.891),
                NumberFormat.simpleCurrency(
                  locale: tag,
                  name: 'EUR',
                ).format(129),
                NumberFormat.percentPattern(tag).format(0.42),
                NumberFormat.compact(locale: tag).format(12500),
                DateFormat.yMMMMd(tag).format(_sampleDate),
                DateFormat.jm(tag).format(_sampleDate),
              ].join('  ·  '),
              key: Key('TXT-51-formatted-$tag'),
            ),
          ),
        const Caption(
          'A list: intl has no list format, so the app joins it with a word of its own',
        ),
        const Text('Wool, linen and cotton', key: Key('TXT-51-list')),
      ],
    );
  }
}

/// TXT-53: cards inside SensitiveContent, one for each ContentSensitivity.
class Txt53 extends StatelessWidget {
  const Txt53({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final acts = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PlatformNote(
          acts
              ? 'SensitiveContent guards the screen while it is shared or recorded, on '
                    'Android 15 and newer. A card marked sensitive hides the whole screen then.'
              : 'SensitiveContent acts on Android 15 and newer only. On $platformLabel it '
                    'does nothing, and the cards show as they are.',
        ),
        for (final sensitivity in ContentSensitivity.values) ...<Widget>[
          Caption('ContentSensitivity.${sensitivity.name}'),
          SensitiveContent(
            key: Key('TXT-53-${sensitivity.name}'),
            sensitivity: sensitivity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Card ending in 4242',
                        style: AppType.bodyMedium.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      '12/29',
                      style: AppType.monospace.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// TXT-55: text that follows the text size, text that does not, text capped at 1.5, and a box
/// sized with the text scaler.
class Txt55 extends StatelessWidget {
  const Txt55({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final side = scaler.scale(24);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Text that scales with the text size'),
        const Text('This text follows the setting.', key: Key('TXT-55-scales')),
        const Caption('TextScaler.noScaling'),
        const Text(
          'This text stays at its size.',
          key: Key('TXT-55-fixed'),
          textScaler: TextScaler.noScaling,
        ),
        const Caption('MediaQuery.withClampedTextScaling, capped at 1.5'),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.5,
          child: const Text(
            'This text grows to one and a half times, no more.',
            key: Key('TXT-55-capped'),
          ),
        ),
        const Caption('A square sized by the text scaler, beside body text'),
        Row(
          children: <Widget>[
            Container(
              key: const Key('TXT-55-square'),
              width: side,
              height: side,
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Body text beside a scaled square')),
          ],
        ),
        Readout(
          'Text scale: ${scaler.scale(1).toStringAsFixed(2)}',
          key: const Key('TXT-55-font-scale'),
        ),
      ],
    );
  }
}

/// The messages of TXT-56, one table per language the app supports. They are written as
/// Intl.plural and Intl.gender calls, the form Flutter's generated localizations take.
abstract final class _Txt56Messages {
  static const Map<String, String> welcome = <String, String>{
    'en': 'Welcome to the shop',
    'de': 'Willkommen im Shop',
    'ar': 'مرحبا بك في المتجر',
    'ja': 'ショップへようこそ',
  };

  static String items(String language, int count) {
    return switch (language) {
      'de' => Intl.plural(
        count,
        locale: 'de',
        zero: 'Keine Artikel in deiner Tasche',
        one: '1 Artikel in deiner Tasche',
        other: '$count Artikel in deiner Tasche',
      ),
      'ar' => Intl.plural(
        count,
        locale: 'ar',
        zero: 'لا توجد سلع في حقيبتك',
        one: 'سلعة واحدة في حقيبتك',
        two: 'سلعتان في حقيبتك',
        few: '$count سلع في حقيبتك',
        many: '$count سلعة في حقيبتك',
        other: '$count سلعة في حقيبتك',
      ),
      'ja' => Intl.plural(count, locale: 'ja', other: 'バッグに$count点の商品'),
      _ => Intl.plural(
        count,
        locale: 'en',
        zero: 'No items in your bag',
        one: '1 item in your bag',
        other: '$count items in your bag',
      ),
    };
  }

  static String saved(String language, String gender) {
    return switch (language) {
      'de' => Intl.gender(
        gender,
        locale: 'de',
        female: 'Sie hat den Artikel gemerkt',
        male: 'Er hat den Artikel gemerkt',
        other: 'Die Person hat den Artikel gemerkt',
      ),
      'ar' => Intl.gender(
        gender,
        locale: 'ar',
        female: 'حفظت السلعة',
        male: 'حفظ السلعة',
        other: 'تم حفظ السلعة',
      ),
      'ja' => Intl.gender(gender, locale: 'ja', other: '商品を保存しました'),
      _ => Intl.gender(
        gender,
        locale: 'en',
        female: 'She saved the item',
        male: 'He saved the item',
        other: 'They saved the item',
      ),
    };
  }
}

/// TXT-56: one string in each of the app's languages, a plural message that follows a
/// count, and a message that follows a gender. Each language is set for its own sample with
/// Localizations.override.
class Txt56 extends StatefulWidget {
  const Txt56({super.key});

  @override
  State<Txt56> createState() => _Txt56State();
}

class _Txt56State extends State<Txt56> {
  int _count = 1;
  String _gender = 'female';

  static const List<String> _languages = <String>['en', 'de', 'ar', 'ja'];

  /// Builds a sample under one language: its locale and, for Arabic, its direction.
  Widget _inLanguage(String language, WidgetBuilder builder) {
    return Localizations.override(
      context: context,
      locale: Locale(language),
      child: Builder(
        builder: (context) {
          final code = Localizations.localeOf(context).languageCode;
          return Directionality(
            textDirection: code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: SizedBox(width: double.infinity, child: builder(context)),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('One message in four languages'),
        for (final language in _languages)
          _inLanguage(
            language,
            (context) => Text(
              _Txt56Messages.welcome[language]!,
              key: Key('TXT-56-welcome-$language'),
            ),
          ),
        const Caption('A plural: the noun follows the number'),
        Row(
          children: <Widget>[
            SetButton(
              key: const Key('TXT-56-less'),
              label: '−',
              onPressed: _count > 0 ? () => setState(() => _count--) : null,
            ),
            const SizedBox(width: 8),
            SetButton(
              key: const Key('TXT-56-more'),
              label: '+',
              onPressed: _count < 12 ? () => setState(() => _count++) : null,
            ),
          ],
        ),
        for (final language in _languages)
          _inLanguage(
            language,
            (context) => Text(
              _Txt56Messages.items(language, _count),
              key: Key('TXT-56-items-$language'),
            ),
          ),
        Readout('Count: $_count', key: const Key('TXT-56-count')),
        const Caption('A gendered message'),
        SetChoice<String>(
          key: const Key('TXT-56-gender'),
          value: _gender,
          options: const <String, String>{
            'female': 'Female',
            'male': 'Male',
            'other': 'Other',
          },
          onChanged: (value) => setState(() => _gender = value),
        ),
        const SizedBox(height: 6),
        for (final language in _languages)
          _inLanguage(
            language,
            (context) => Text(
              _Txt56Messages.saved(language, _gender),
              key: Key('TXT-56-saved-$language'),
            ),
          ),
        const Caption('Thai, with its locale set on the text'),
        const Text(
          'ยินดีต้อนรับสู่ร้านค้า',
          key: Key('TXT-56-thai'),
          locale: Locale('th'),
        ),
      ],
    );
  }
}
