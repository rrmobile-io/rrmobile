import '../sections.dart';
import 'inp/app_values.dart';
import 'inp/editor.dart';
import 'inp/fields.dart';
import 'inp/keyboard.dart';
import 'inp/search.dart';

/// The INP section: text input, in the order of the catalog list. No field takes the focus by
/// itself, so the keyboard does not open when the section does.
final SectionContent inpSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'INP-01',
      title: 'TextField',
      note: 'On the web a hidden DOM input takes the typing.',
      builder: (context, set) => Inp01(set: set),
    ),
    CatalogRow(
      id: 'INP-02',
      title: 'OutlinedTextField',
      builder: (context, set) => Inp02(set: set),
    ),
    CatalogRow(
      id: 'INP-03',
      title: 'TextField with a format',
      builder: (context, set) => Inp03(set: set),
    ),
    CatalogRow(
      id: 'INP-04',
      title: 'SecureField',
      note: 'The readouts show the length only, never the text.',
      builder: (context, set) => Inp04(set: set),
    ),
    CatalogRow(
      id: 'INP-05',
      title: 'A field with its own decoration',
      builder: (context, set) => Inp05(set: set),
    ),
    CatalogRow(
      id: 'INP-06',
      title: 'Keyboard types and submit keys',
      note: 'Only phones and tablets show a keyboard. Each platform accepts its own submit keys.',
      builder: (context, set) => Inp06(set: set),
    ),
    CatalogRow(
      id: 'INP-07',
      title: 'Multi-line input',
      builder: (context, set) => Inp07(set: set),
    ),
    CatalogRow(
      id: 'INP-08',
      title: 'Shown and hidden password',
      builder: (context, set) => Inp08(set: set),
    ),
    CatalogRow(
      id: 'INP-09',
      title: 'textContentType',
      note: 'Autofill is offered on Android, iOS and the web.',
      builder: (context, set) => Inp09(set: set),
    ),
    CatalogRow(
      id: 'INP-10',
      title: 'Keyword masking cases',
      note:
          'Nothing here is a secure field. Only the words "password", "card number", '
          '"CVV" and "SSN" say the values are sensitive. All values are fake.',
      builder: (context, set) => Inp10(set: set),
    ),
    CatalogRow(
      id: 'INP-11',
      title: 'Focus, cursor and selection',
      builder: (context, set) => Inp11(set: set),
    ),
    CatalogRow(
      id: 'INP-12',
      title: 'searchable',
      builder: (context, set) => Inp12(set: set),
    ),
    CatalogRow(
      id: 'INP-13',
      title: 'Search with suggestions',
      builder: (context, set) => Inp13(set: set),
    ),
    CatalogRow(
      id: 'INP-14',
      title: 'ExposedDropdownMenuBox',
      note: 'The options open in the overlay.',
      builder: (context, set) => Inp14(set: set),
    ),
    CatalogRow(
      id: 'INP-51',
      title: 'TextEditor',
      builder: (context, set) => const Inp51(),
    ),
    CatalogRow(
      id: 'INP-52',
      title: 'The keyboard\'s toolbar',
      note: 'Flutter has no input accessory view: the bar is the app\'s own, in the overlay.',
      builder: (context, set) => Inp52(set: set),
    ),
    CatalogRow(
      id: 'INP-53',
      title: 'System text services',
      note: 'Each service exists on some platforms only.',
      builder: (context, set) => Inp53(set: set),
    ),
    CatalogRow(
      id: 'INP-F01',
      title: 'Values set by the app',
      builder: (context, set) => InpF01(set: set),
    ),
    CatalogRow(
      id: 'INP-F02',
      title: 'Inputs in rows that are disposed',
      builder: (context, set) => InpF02(set: set),
    ),
    CatalogRow(
      id: 'INP-F03',
      title: 'Form validation',
      builder: (context, set) => InpF03(set: set),
    ),
    CatalogRow(
      id: 'INP-F04',
      title: 'A widget that takes typing',
      builder: (context, set) => const InpF04(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'INP-12-bar': CatalogDemo(
      title: 'A search field in a bar',
      framed: false,
      builder: (context, set) => Inp12Screen(set: set),
    ),
    'INP-51-editor': CatalogDemo(
      title: 'Text editor',
      builder: (context, set) => Inp51Screen(set: set),
    ),
  },
);
