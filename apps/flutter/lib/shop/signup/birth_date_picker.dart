import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../data/birth_date.dart';

/// Opens the calendar for the date of birth over the sign-up screen and gives back the date
/// chosen as a key such as "2000-01-31", or null when it was cancelled. It opens on [current],
/// or on 1 January 2000, and takes dates from 1926 to 2012.
///
/// Under Material it is [m.showDatePicker], a dialog with a calendar and a switch to typing,
/// as the Android app's date picker dialog. Under Cupertino it is a [c.CupertinoDatePicker]
/// in a sheet that rises from the bottom, with Cancel and OK, as the iOS app's sheet. The
/// dialog or sheet has the key `SHP-02-date-picker`, and the sheet's OK `SHP-02-date-picker-ok`.
Future<String?> pickBirthDate(BuildContext context, String? current) async {
  final initial = current == null ? BirthDateRange.start : dateFromKey(current);
  final set = SettingsScope.setOf(context);
  switch (set) {
    case CatalogSet.material:
      final date = await m.showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: BirthDateRange.min,
        lastDate: BirthDateRange.max,
        helpText: 'Date of birth',
        builder: (context, child) =>
            KeyedSubtree(key: const Key('SHP-02-date-picker'), child: child!),
      );
      return date == null ? null : dateKey(date);
    case CatalogSet.cupertino:
      return c.showCupertinoModalPopup<String>(
        context: context,
        builder: (context) => _BirthDateSheet(initial: initial),
      );
  }
}

/// The Cupertino sheet: a bar with Cancel, the title and OK, over a date wheel.
class _BirthDateSheet extends StatefulWidget {
  const _BirthDateSheet({required this.initial});

  final DateTime initial;

  @override
  State<_BirthDateSheet> createState() => _BirthDateSheetState();
}

class _BirthDateSheetState extends State<_BirthDateSheet> {
  late DateTime _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final navigator = Navigator.of(context);
    return Container(
      key: const Key('SHP-02-date-sheet'),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.medium),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: <Widget>[
                  c.CupertinoButton(
                    key: const Key('SHP-02-date-picker-cancel'),
                    onPressed: navigator.pop,
                    child: Text(
                      'Cancel',
                      style: AppType.bodyLarge.copyWith(color: palette.primary),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Date of birth',
                        textAlign: TextAlign.center,
                        style: AppType.titleMedium.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ),
                  c.CupertinoButton(
                    key: const Key('SHP-02-date-picker-ok'),
                    onPressed: () => navigator.pop(dateKey(_draft)),
                    child: Text(
                      'OK',
                      style: AppType.labelLarge.copyWith(
                        fontSize: 16,
                        color: palette.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: c.CupertinoDatePicker(
                key: const Key('SHP-02-date-picker'),
                mode: c.CupertinoDatePickerMode.date,
                initialDateTime: widget.initial,
                minimumDate: BirthDateRange.min,
                maximumDate: BirthDateRange.max,
                onDateTimeChanged: (date) => _draft = date,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
