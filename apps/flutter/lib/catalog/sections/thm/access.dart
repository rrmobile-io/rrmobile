import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'parts.dart';

/// THM-07: what a screen reader sees: whether one runs, an announcement, custom actions,
/// widgets merged into one, and widgets hidden from it.
class Thm07 extends StatefulWidget {
  const Thm07({super.key});

  @override
  State<Thm07> createState() => _Thm07State();
}

class _Thm07State extends State<Thm07> {
  SemanticsHandle? _handle;
  int _announcements = 0;
  int _archived = 0;
  int _rating = 3;
  bool _saved = false;

  @override
  void dispose() {
    _handle?.dispose();
    super.dispose();
  }

  void _toggleSemantics() {
    setState(() {
      if (_handle == null) {
        _handle = SemanticsBinding.instance.ensureSemantics();
      } else {
        _handle!.dispose();
        _handle = null;
      }
    });
  }

  void _announce() {
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Saved for later',
      Directionality.of(context),
    );
    setState(() => _announcements += 1);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final enabled = SemanticsBinding.instance.semanticsEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'Semantics tree: ${onOff(enabled)}; accessible navigation: '
          '${onOff(MediaQuery.accessibleNavigationOf(context))}',
          key: const Key('THM-07-services'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('THM-07-ensure'),
              label: _handle == null ? 'Turn semantics on' : 'Let semantics go',
              onPressed: _toggleSemantics,
            ),
            SetButton(
              key: const Key('THM-07-announce'),
              label: 'Announce',
              onPressed: _announce,
            ),
          ],
        ),
        Readout('Announcements: $_announcements'),
        if (kIsWeb)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: PlatformNote(
              'On the web, turning semantics on adds a tree of DOM elements '
              'over the canvas, one per node.',
            ),
          ),
        const Caption('Semantics(header: true): read as a heading'),
        Semantics(
          header: true,
          child: BodyText('Order summary', style: AppType.titleMedium),
        ),
        const Caption('A button with a symbol and no text: a label names it'),
        Semantics(
          button: true,
          label: _saved ? 'Remove from saved items' : 'Save for later',
          child: GestureDetector(
            key: const Key('THM-07-save'),
            onTap: () => setState(() => _saved = !_saved),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: ExcludeSemantics(
                child: BodyText(_saved ? '★' : '☆', style: AppType.titleLarge),
              ),
            ),
          ),
        ),
        const Caption(
          'MergeSemantics: three widgets read as one; the dot is excluded',
        ),
        MergeSemantics(
          key: const Key('THM-07-merged'),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const BodyText('Delivery'),
              const BodyText('Tomorrow'),
            ],
          ),
        ),
        const Caption('Custom actions and an adjustable value'),
        Semantics(
          key: const Key('THM-07-rating'),
          label: 'Rating',
          value: '$_rating of 5',
          increasedValue: '${(_rating + 1).clamp(1, 5)} of 5',
          decreasedValue: '${(_rating - 1).clamp(1, 5)} of 5',
          onIncrease: () => setState(() => _rating = (_rating + 1).clamp(1, 5)),
          onDecrease: () => setState(() => _rating = (_rating - 1).clamp(1, 5)),
          customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
            const CustomSemanticsAction(label: 'Archive'): () =>
                setState(() => _archived += 1),
          },
          child: ExcludeSemantics(
            child: BodyText(
              '★' * _rating + '☆' * (5 - _rating),
              style: AppType.titleLarge,
            ),
          ),
        ),
        Readout('Rating: $_rating of 5; archived: $_archived'),
        const Caption('IndexedSemantics: the place of each item in a list'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final (i, item) in <String>['Bag', 'Scarf', 'Hat'].indexed)
              IndexedSemantics(index: i, child: BodyText('${i + 1}. $item')),
          ],
        ),
        const Caption(
          'BlockSemantics: the card hides what was drawn before it',
        ),
        SizedBox(
          height: 64,
          child: Stack(
            children: <Widget>[
              const Positioned.fill(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: BodyText('Hidden behind the card'),
                ),
              ),
              PositionedDirectional(
                start: 40,
                top: 16,
                end: 0,
                child: BlockSemantics(
                  child: Container(
                    key: const Key('THM-07-block'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: const BodyText('Only this card is read'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// THM-51: the display settings for accessibility, as the system reports them.
class Thm51 extends StatefulWidget {
  const Thm51({super.key});

  @override
  State<Thm51> createState() => _Thm51State();
}

class _Thm51State extends State<Thm51> {
  bool _moved = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final bold = MediaQuery.boldTextOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final settings = <String, String>{
      'Bold text': onOff(bold),
      'High contrast': onOff(MediaQuery.highContrastOf(context)),
      'Inverted colors': onOff(MediaQuery.invertColorsOf(context)),
      'Disable animations': onOff(reduceMotion),
      'Reduce motion': onOff(MediaQuery.reduceMotionOf(context)),
      'On and off labels': onOff(MediaQuery.onOffSwitchLabelsOf(context)),
      'Accessible navigation': onOff(
        MediaQuery.accessibleNavigationOf(context),
      ),
      'Navigation mode': MediaQuery.navigationModeOf(context).name,
      '24-hour time': onOff(MediaQuery.alwaysUse24HourFormatOf(context)),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final setting in settings.entries)
          Readout(
            '${setting.key}: ${setting.value}',
            key: Key(
              'THM-51-${setting.key.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}',
            ),
          ),
        const Caption('A label that turns bold with the system'),
        BodyText(
          'Bold text follows the setting',
          style: AppType.bodyLarge.copyWith(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        const Caption(
          'A move that skips its animation when animations are off',
        ),
        SizedBox(
          height: 32,
          child: AnimatedAlign(
            key: const Key('THM-51-move'),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            alignment: _moved
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('THM-51-go'),
            label: 'Move the dot',
            onPressed: () => setState(() => _moved = !_moved),
          ),
        ),
        const SizedBox(height: 8),
        PlatformNote(
          'Most of these settings exist on some platforms only. On '
          '$platformLabel the ones it lacks read off.',
        ),
      ],
    );
  }
}

/// THM-52: dates, numbers and prices in the device's locale, and in a locale the row sets.
class Thm52 extends StatefulWidget {
  const Thm52({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Thm52> createState() => _Thm52State();
}

class _Thm52State extends State<Thm52> {
  /// A fixed moment, so the samples read the same every time.
  static final DateTime _moment = DateTime(2026, 3, 14, 15, 30);
  Locale _locale = const Locale('de');

  String _intl(String locale) {
    try {
      final date = intl.DateFormat.yMMMMEEEEd(locale).format(_moment);
      final time = intl.DateFormat.jm(locale).format(_moment);
      final number = intl.NumberFormat.decimalPattern(locale)
          .format(1234567.89);
      final price = intl.NumberFormat.simpleCurrency(
        locale: locale,
        name: 'EUR',
      ).format(1299.5);
      return '$date, $time\n$number\n$price';
    } on Object {
      return 'intl has no data for $locale';
    }
  }

  /// The date as the set's own localizations write it.
  String _setDate(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => m.MaterialLocalizations.of(
        context,
      ).formatFullDate(_moment),
      CatalogSet.cupertino => () {
        final words = c.CupertinoLocalizations.of(context);
        return '${words.datePickerMonth(_moment.month)} '
            '${words.datePickerDayOfMonth(_moment.day)}, '
            '${words.datePickerYear(_moment.year)}';
      }(),
    };
  }

  Widget _block(BuildContext context, String key, String title) {
    final locale = Localizations.localeOf(context);
    final palette = Palette.of(context);
    return Container(
      key: Key(key),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$title: $locale',
            style: AppType.labelMedium.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          BodyText(_intl(locale.toLanguageTag())),
          BodyText('${widget.set.label} words: ${_setDate(context)}'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final device = View.of(context).platformDispatcher.locale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'The device\'s locale: ${device.toLanguageTag()}; the app shows '
          '${Localizations.localeOf(context).toLanguageTag()}',
          key: const Key('THM-52-device'),
        ),
        const Caption('In the app\'s locale'),
        _block(context, 'THM-52-app', 'Localizations'),
        const Caption('Localizations.override with a locale the row sets'),
        ChoiceButtons<Locale>(
          prefix: 'THM-52-locale',
          value: _locale,
          options: <Locale, String>{
            const Locale('en'): 'en',
            const Locale('de'): 'de',
            const Locale('ja'): 'ja',
            const Locale('ar'): 'ar',
          },
          onChanged: (locale) => setState(() => _locale = locale),
        ),
        const SizedBox(height: 8),
        Localizations.override(
          context: context,
          locale: _locale,
          child: Builder(
            builder: (context) =>
                _block(context, 'THM-52-sample', 'Localizations.override'),
          ),
        ),
      ],
    );
  }
}
