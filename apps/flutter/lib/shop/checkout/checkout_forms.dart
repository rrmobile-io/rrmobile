import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../catalog/catalog_set.dart';
import '../data/shop_account.dart';

// What the checkout's address and card steps collect, and how they are checked. Everything typed
// stays in these controllers, in memory, and nowhere else.

/// The address step's fields, in the order they show.
enum AddressField {
  name('Full name', <String>[AutofillHints.name]),
  street('Street address', <String>[AutofillHints.streetAddressLine1]),
  apartment('Apartment, suite (optional)', <String>[
    AutofillHints.streetAddressLine2,
  ]),
  city('City', <String>[AutofillHints.addressCity]),
  state('State', <String>[AutofillHints.addressState]),
  zip('ZIP code', <String>[AutofillHints.postalCode]),
  country('Country', <String>[AutofillHints.countryName]),
  phone('Phone', <String>[AutofillHints.telephoneNumber]);

  const AddressField(this.label, this.autofillHints);

  final String label;

  /// What the field holds, so the keyboard can offer the user's own address.
  final List<String> autofillHints;
}

/// The text of the address step, one controller per field.
class AddressFields {
  AddressFields() {
    controllers[AddressField.country]!.text = 'United States';
  }

  final Map<AddressField, TextEditingController> controllers =
      <AddressField, TextEditingController>{
        for (final field in AddressField.values) field: TextEditingController(),
      };

  /// Every field, for a widget that rebuilds as they are typed in.
  late final Listenable listenable = Listenable.merge(controllers.values);

  String text(AddressField field) => controllers[field]!.text;

  /// Fills every field from a saved address.
  void fill(Address saved) {
    controllers[AddressField.name]!.text = saved.fullName;
    controllers[AddressField.street]!.text = saved.street;
    controllers[AddressField.apartment]!.text = saved.apartment;
    controllers[AddressField.city]!.text = saved.city;
    controllers[AddressField.state]!.text = saved.region;
    controllers[AddressField.zip]!.text = saved.postalCode;
    controllers[AddressField.country]!.text = saved.country;
    controllers[AddressField.phone]!.text = saved.phone;
  }

  /// The address as typed, tidied: no spaces around, the state in capitals.
  Address toAddress() => Address(
    fullName: text(AddressField.name).trim(),
    street: text(AddressField.street).trim(),
    apartment: text(AddressField.apartment).trim(),
    city: text(AddressField.city).trim(),
    region: text(AddressField.state).trim().toUpperCase(),
    postalCode: text(AddressField.zip).trim(),
    country: text(AddressField.country).trim(),
    phone: text(AddressField.phone).trim(),
  );

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}

/// What is wrong with each address field that is not filled in well enough.
///
/// Under Material, as in the Android app, the fields refuse what does not fit while the user
/// types (see [addressFormatters]), so a field is only ever missing: "Required". Under
/// Cupertino, as in the iOS app, the fields take whatever is typed and are checked here, with a
/// sentence that says what is wrong.
Map<AddressField, String> addressProblems(AddressFields form, CatalogSet set) {
  final problems = <AddressField, String>{};
  String value(AddressField field) => form.text(field).trim();
  switch (set) {
    case CatalogSet.material:
      for (final field in <AddressField>[
        AddressField.name,
        AddressField.street,
        AddressField.city,
        AddressField.state,
      ]) {
        if (value(field).isEmpty) {
          problems[field] = 'Required';
        }
      }
      if (value(AddressField.zip).length < 5) {
        problems[AddressField.zip] = 'Required';
      }
      if (_digits(value(AddressField.phone)).length < 7) {
        problems[AddressField.phone] = 'Required';
      }
    case CatalogSet.cupertino:
      void check(AddressField field, String rule, bool Function(String) good) {
        final text = value(field);
        if (text.isEmpty) {
          problems[field] = 'Required';
        } else if (!good(text)) {
          problems[field] = rule;
        }
      }
      check(AddressField.name, '', (_) => true);
      check(AddressField.street, '', (_) => true);
      check(AddressField.city, '', (_) => true);
      check(
        AddressField.state,
        'Use 2 letters',
        (text) => RegExp(r'^\p{L}{2}$', unicode: true).hasMatch(text),
      );
      check(
        AddressField.zip,
        'Use 5 digits',
        (text) => RegExp(r'^\d{5}$').hasMatch(text),
      );
      check(AddressField.phone, 'Not a phone number', (text) {
        final digits = _digits(text).length;
        return digits >= 7 &&
            digits <= 15 &&
            RegExp(r'^[\d+ ()-]+$').hasMatch(text);
      });
  }
  return problems;
}

/// What the Material fields let through as they are typed, as the Android app does: the state
/// in two capitals, the ZIP code in five digits, the phone in digits and + ( ) -.
List<TextInputFormatter>? addressFormatters(AddressField field) =>
    switch (field) {
      AddressField.state => <TextInputFormatter>[
        LengthLimitingTextInputFormatter(2),
        const _UpperCase(),
      ],
      AddressField.zip => <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
      AddressField.phone => <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'[\d+ ()-]')),
        LengthLimitingTextInputFormatter(20),
      ],
      _ => null,
    };

String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

/// The card step's fields.
class CardFields {
  final TextEditingController number = TextEditingController();
  final TextEditingController expiry = TextEditingController();
  final TextEditingController cvv = TextEditingController();
  final TextEditingController name = TextEditingController();

  late final Listenable listenable = Listenable.merge(<Listenable>[
    number,
    expiry,
    cvv,
    name,
  ]);

  /// Fills in the test card that payment providers publish for testing, with the customer's
  /// name. Under Material the number shows in groups of four and the expiry with its slash, as
  /// the fields' formatters would write them.
  void fillTestCard(CatalogSet set) {
    final grouped = set == CatalogSet.material;
    number.text = grouped ? groupInFours(testCardNumber) : testCardNumber;
    expiry.text = grouped ? _withSlash(testCardExpiry) : testCardExpiry;
    cvv.text = testCardCVV;
    name.text = fullName(customer);
  }

  String get digits => _digits(number.text);
  String get expiryDigits => _digits(expiry.text);

  String? get numberProblem {
    if (number.text.trim().isEmpty) {
      return 'Required';
    }
    final good =
        digits.length == 16 && RegExp(r'^[\d ]+$').hasMatch(number.text);
    return good ? null : 'Enter all 16 digits.';
  }

  String? get expiryProblem {
    if (expiry.text.trim().isEmpty) {
      return 'Required';
    }
    final month =
        int.tryParse(
          expiryDigits.substring(0, expiryDigits.length.clamp(0, 2)),
        ) ??
        0;
    final good =
        expiryDigits.length == 4 &&
        month >= 1 &&
        month <= 12 &&
        RegExp(r'^[\d/]+$').hasMatch(expiry.text);
    return good ? null : 'Use MM/YY';
  }

  String? get cvvProblem {
    if (cvv.text.isEmpty) {
      return 'Required';
    }
    return RegExp(r'^\d{3,4}$').hasMatch(cvv.text) ? null : '3 or 4 digits';
  }

  String? get nameProblem => name.text.trim().isEmpty ? 'Required' : null;

  bool get isComplete =>
      numberProblem == null &&
      expiryProblem == null &&
      cvvProblem == null &&
      nameProblem == null;

  String get last4 =>
      digits.length <= 4 ? digits : digits.substring(digits.length - 4);

  /// The expiry as "MM/YY", however it was typed.
  String get expiryText {
    final shown = expiryDigits.length > 4
        ? expiryDigits.substring(0, 4)
        : expiryDigits;
    return _withSlash(shown);
  }

  /// The digits in groups of four, with dots for those not typed yet: "4242 42•• •••• ••••".
  String get previewNumber {
    final shown = digits.length > 16 ? digits.substring(0, 16) : digits;
    return groupInFours(shown.padRight(16, '•'));
  }

  void dispose() {
    number.dispose();
    expiry.dispose();
    cvv.dispose();
    name.dispose();
  }
}

String groupInFours(String text) {
  final groups = <String>[];
  for (var start = 0; start < text.length; start += 4) {
    groups.add(text.substring(start, (start + 4).clamp(0, text.length)));
  }
  return groups.join(' ');
}

String _withSlash(String digits) => digits.length > 2
    ? '${digits.substring(0, 2)}/${digits.substring(2)}'
    : digits;

/// The Material card number field: digits only, at most 16, shown in groups of four, as the
/// Android app shows it.
class CardNumberFormatter extends TextInputFormatter {
  const CardNumberFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = _digits(newValue.text);
    if (digits.length > 16) {
      digits = digits.substring(0, 16);
    }
    final text = groupInFours(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The Material expiry field: four digits at most, with a slash after the month.
class ExpiryFormatter extends TextInputFormatter {
  const ExpiryFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = _digits(newValue.text);
    if (digits.length > 4) {
      digits = digits.substring(0, 4);
    }
    final text = _withSlash(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _UpperCase extends TextInputFormatter {
  const _UpperCase();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
