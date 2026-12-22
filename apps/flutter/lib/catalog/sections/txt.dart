import '../sections.dart';
import 'txt/flutter_rows.dart';
import 'txt/font_rows.dart';
import 'txt/live_rows.dart';
import 'txt/select_rows.dart';
import 'txt/span_rows.dart';
import 'txt/type_rows.dart';

/// The TXT section: text, in the order of the catalog list.
final SectionContent txtSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'TXT-01',
      title: 'Text: type scale, color, alignment',
      builder: (context, set) => Txt01(set: set),
    ),
    CatalogRow(
      id: 'TXT-02',
      title: 'Text: overflow and wrapping',
      builder: (context, set) => const Txt02(),
    ),
    CatalogRow(
      id: 'TXT-03',
      title: 'Text: auto size',
      note:
          'Flutter has no auto size of its own: the paragraph keeps its font size and a '
          'transform above it scales it down.',
      builder: (context, set) => const Txt03(),
    ),
    CatalogRow(
      id: 'TXT-04',
      title: 'Text: several styles in one string',
      builder: (context, set) => const Txt04(),
    ),
    CatalogRow(
      id: 'TXT-05',
      title: 'Text: links',
      note: 'The cursor and the hover need a mouse.',
      builder: (context, set) => const Txt05(),
    ),
    CatalogRow(
      id: 'TXT-06',
      title: 'Text: inline content',
      builder: (context, set) => const Txt06(),
    ),
    CatalogRow(
      id: 'TXT-07',
      title: 'BasicText',
      builder: (context, set) => const Txt07(),
    ),
    CatalogRow(
      id: 'TXT-08',
      title: 'textSelection',
      note:
          'Handles show on touch; a drag and a context menu work with a mouse.',
      builder: (context, set) => Txt08(set: set),
    ),
    CatalogRow(
      id: 'TXT-09',
      title: 'Modifier.basicMarquee',
      note: 'Flutter has no marquee: the app moves a scroll view itself.',
      builder: (context, set) => const Txt09(),
    ),
    CatalogRow(
      id: 'TXT-10',
      title: 'Fonts and scripts',
      note: 'The fallback fonts are each platform\'s own.',
      builder: (context, set) => const Txt10(),
    ),
    CatalogRow(
      id: 'TXT-11',
      title: 'Inherited style',
      builder: (context, set) => const Txt11(),
    ),
    CatalogRow(
      id: 'TXT-12',
      title: 'Text decoration',
      builder: (context, set) => const Txt12(),
    ),
    CatalogRow(
      id: 'TXT-51',
      title: 'Text that updates by itself',
      builder: (context, set) => const Txt51(),
    ),
    CatalogRow(
      id: 'TXT-53',
      title: 'redacted and privacySensitive',
      builder: (context, set) => const Txt53(),
    ),
    CatalogRow(
      id: 'TXT-55',
      title: 'Sizes that follow the text size',
      note: 'Change the text size in the settings and watch these lines.',
      builder: (context, set) => const Txt55(),
    ),
    CatalogRow(
      id: 'TXT-56',
      title: 'Localized text',
      builder: (context, set) => const Txt56(),
    ),
    CatalogRow(
      id: 'TXT-F01',
      title: 'Many nested spans',
      builder: (context, set) => const TxtF01(),
    ),
    CatalogRow(
      id: 'TXT-F02',
      title: 'Empty and odd text',
      builder: (context, set) => const TxtF02(),
    ),
    CatalogRow(
      id: 'TXT-F03',
      title: 'Text drawn in code',
      builder: (context, set) => const TxtF03(),
    ),
    CatalogRow(
      id: 'TXT-F04',
      title: 'Icons inside text',
      builder: (context, set) => TxtF04(set: set),
    ),
  ],
);
