import '../sections.dart';
import 'sdk/controls.dart';
import 'sdk/markers.dart';
import 'sdk/stress.dart';

/// The SDK section: the controls of the SDK under test, and the markers it adds.
final SectionContent sdkSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'SDK-01',
      title: 'Start, pause, resume, stop',
      note:
          'Pause closes the recording for now, and Resume carries on under the same '
          'recording. After Stop, the next Start begins a new recording. The settings '
          'screen shows the same state.',
      builder: (context, set) => const Sdk01(),
    ),
    CatalogRow(
      id: 'SDK-02',
      title: 'Mask this view, unmask this view',
      note:
          'A marker tells the recorder what to do with one widget and everything in it: '
          'RRMask hides its text and what is typed, RRUnmask records both as they are.',
      builder: (context, set) => Sdk02(set: set),
    ),
    CatalogRow(
      id: 'SDK-03',
      title: 'Nested overrides',
      note:
          'A marker holds for everything inside it, until a widget inside carries the '
          'other marker.',
      builder: (context, set) => Sdk03(set: set),
    ),
    CatalogRow(
      id: 'SDK-04',
      title: 'Send custom event',
      note:
          "A custom event carries a tag and a payload of the app's own. A timeline marker "
          'is an annotation, which a player shows on its timeline. A full snapshot can be '
          'asked for at any time.',
      builder: (context, set) => const Sdk04(),
    ),
    CatalogRow(
      id: 'SDK-05',
      title: 'Live event log',
      note:
          'The newest calls to the recorder, newest first. The log is inside RRBlock, so '
          'it is recorded as a placeholder: without that, every new line would be a '
          'change to record, and the log would record itself without end.',
      builder: (context, set) => const Sdk05(),
    ),
    CatalogRow(
      id: 'SDK-06',
      title: 'Export session',
      note:
          'Writes the events of the current recording to a file, one wireframe-format '
          'event per line. That is what the converter reads.',
      builder: (context, set) => const Sdk06(),
    ),
    CatalogRow(
      id: 'SDK-07',
      title: 'Stress test',
      note:
          'A screen where everything moves at once: loops, a spinner, an endless bar and '
          'a list that scrolls by itself. With the SDK, it shows how many events the '
          'recorder emits.',
      builder: (context, set) => const Sdk07(),
    ),
    CatalogRow(
      id: 'SDK-F01',
      title: 'Block and ignore',
      note:
          'RRBlock records a placeholder in place of everything inside it. RRIgnore '
          'records the field inside, but not what is typed into it.',
      builder: (context, set) => SdkF01(set: set),
    ),
    CatalogRow(
      id: 'SDK-F02',
      title: 'Identifiers',
      note:
          'A widget is named by a string Key, a Semantics identifier or RRIdentifier, '
          'which wins. A key of another kind is not a name.',
      builder: (context, set) => const SdkF02(),
    ),
    CatalogRow(
      id: 'SDK-F03',
      title: 'Markers where the tree changes',
      note:
          'RRMask in the places where what Flutter paints is not where the widget is in '
          'the tree.',
      builder: (context, set) => SdkF03(set: set),
    ),
    CatalogRow(
      id: 'SDK-F04',
      title: 'An image URL set by hand',
      note:
          "A picture from a provider of the app's own gives the recorder no URL to read, "
          'so RRImageUrl gives it one.',
      builder: (context, set) => const SdkF04(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'SDK-07-stress': CatalogDemo(
      title: 'Stress test',
      builder: (context, set) => StressTestScreen(set: set),
    ),
    'SDK-F03-hero': CatalogDemo(
      title: 'The Hero',
      builder: (context, set) => const HeroScreen(),
    ),
  },
);
