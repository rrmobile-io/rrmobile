import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../sdk/markers.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import 'checkout_forms.dart';

// The four steps of the checkout: address, delivery, payment and review. Each is a column that
// the screen puts in something that scrolls: the Material stepper's list, or a Cupertino page.

/// The checkout's steps, in order, with what the button at the bottom says on each.
enum CheckoutStep {
  address('Address', 'Continue to delivery'),
  delivery('Delivery', 'Continue to payment'),
  payment('Payment', 'Review order'),
  review('Review', 'Place order');

  const CheckoutStep(this.title, this.next);

  final String title;
  final String next;
}

/// The glyph of the set, for the few icons the shop's [ShopIcons] does not have.
IconData checkoutIcon(
  BuildContext context,
  IconData material,
  IconData cupertino,
) => switch (SettingsScope.setOf(context)) {
  CatalogSet.material => material,
  CatalogSet.cupertino => cupertino,
};

/// A step's title, such as "Where should it go?".
class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppType.titleLarge.copyWith(color: Palette.of(context).onSurface),
    );
  }
}

/// A box with a thin outline and the medium corner, around a part of a step.
class _Outlined extends StatelessWidget {
  const _Outlined({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.selected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: selected ? palette.primary : palette.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Address

/// Step 1: where the order goes. Every field has the autofill hint of what it holds, so the
/// keyboard can offer the user's own address. A signed-in customer can fill it from the saved
/// address in one tap.
class AddressStep extends StatelessWidget {
  const AddressStep({
    super.key,
    required this.fields,
    required this.problems,
    required this.signedIn,
  });

  final AddressFields fields;

  /// What is wrong with each field; empty until the user tries to go on.
  final Map<AddressField, String> problems;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    Widget field(AddressField field, {bool last = false}) => ShopTextField(
      keyPrefix: 'SHP-09-address-${field.name}',
      label: field.label,
      controller: fields.controllers[field],
      error: problems[field],
      autofillHints: field.autofillHints,
      autocorrect: false,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      keyboardType: switch (field) {
        AddressField.zip => TextInputType.number,
        AddressField.phone => TextInputType.phone,
        _ => TextInputType.text,
      },
      textCapitalization: switch (field) {
        AddressField.state => TextCapitalization.characters,
        AddressField.zip || AddressField.phone => TextCapitalization.none,
        _ => TextCapitalization.words,
      },
      inputFormatters: set == CatalogSet.material
          ? addressFormatters(field)
          : null,
    );
    return AutofillGroup(
      child: Column(
        key: const Key('SHP-09-address'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _StepTitle('Where should it go?'),
          const SizedBox(height: 8),
          // Only a signed-in customer has a saved address; a guest types it.
          if (signedIn) ...<Widget>[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ShopTonalButton(
                key: const Key('SHP-09-saved-address'),
                label: 'Use my saved address',
                onPressed: () => fields.fill(customer.address),
              ),
            ),
            const SizedBox(height: 8),
          ],
          for (final item in <AddressField>[
            AddressField.name,
            AddressField.street,
            AddressField.apartment,
            AddressField.city,
          ]) ...<Widget>[field(item), const SizedBox(height: 12)],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: field(AddressField.state)),
              const SizedBox(width: 12),
              Expanded(child: field(AddressField.zip)),
            ],
          ),
          const SizedBox(height: 12),
          field(AddressField.country),
          const SizedBox(height: 12),
          field(AddressField.phone, last: true),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Delivery

/// Step 2: three radio rows, and the store when the order is picked up. Under Material each
/// row is a [m.RadioListTile]; under Cupertino a row with a [c.CupertinoRadio]. Both sit in one
/// [RadioGroup].
class DeliveryStep extends StatelessWidget {
  const DeliveryStep({
    super.key,
    required this.option,
    required this.onChanged,
    required this.store,
    required this.showErrors,
    required this.standardPrice,
    required this.onChooseStore,
  });

  final DeliveryOption option;
  final ValueChanged<DeliveryOption> onChanged;

  /// The pick-up store chosen on the store locator, if any.
  final Store? store;
  final bool showErrors;

  /// What standard delivery costs for this bag: free over the threshold.
  final int standardPrice;
  final VoidCallback onChooseStore;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _StepTitle('How should it arrive?'),
        const SizedBox(height: 12),
        RadioGroup<DeliveryOption>(
          groupValue: option,
          onChanged: (value) {
            if (value != null) {
              onChanged(value);
            }
          },
          child: Column(
            key: const Key('SHP-09-delivery'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final choice in deliveryOptions) ...<Widget>[
                switch (set) {
                  CatalogSet.material => _MaterialChoice(
                    choice: choice,
                    selected: choice == option,
                    price: _price(choice),
                  ),
                  CatalogSet.cupertino => _CupertinoChoice(
                    choice: choice,
                    selected: choice == option,
                    price: _price(choice),
                    onTap: () => onChanged(choice),
                  ),
                },
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        if (option == DeliveryOption.pickUp)
          _Outlined(
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 8,
              top: 4,
              bottom: 4,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  checkoutIcon(
                    context,
                    m.Icons.storefront_outlined,
                    c.CupertinoIcons.building_2_fill,
                  ),
                  size: 20,
                  color: palette.onSurface,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    store?.name ?? 'No store chosen yet',
                    key: const Key('SHP-09-store'),
                    style: AppType.bodyLarge.copyWith(
                      color: store == null && showErrors
                          ? palette.error
                          : palette.onSurface,
                    ),
                  ),
                ),
                ShopTextButton(
                  key: const Key('SHP-09-choose-store'),
                  label: store == null ? 'Choose' : 'Change',
                  onPressed: onChooseStore,
                ),
              ],
            ),
          ),
      ],
    );
  }

  int _price(DeliveryOption choice) =>
      choice == DeliveryOption.standard ? standardPrice : choice.price;
}

String _priceLabel(int price) => price == 0 ? 'Free' : formatPrice(price);

String _choiceKey(DeliveryOption choice) =>
    'SHP-09-delivery-${choice.name.toLowerCase()}';

class _MaterialChoice extends StatelessWidget {
  const _MaterialChoice({
    required this.choice,
    required this.selected,
    required this.price,
  });

  final DeliveryOption choice;
  final bool selected;
  final int price;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return m.RadioListTile<DeliveryOption>(
      key: Key(_choiceKey(choice)),
      value: choice,
      activeColor: palette.primary,
      contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        side: BorderSide(
          color: selected ? palette.primary : palette.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      title: Text(
        choice.title,
        style: AppType.titleMedium.copyWith(color: palette.onSurface),
      ),
      subtitle: Text(
        choice.detail,
        style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
      ),
      secondary: Text(
        _priceLabel(price),
        style: AppType.labelLarge.copyWith(color: palette.onSurface),
      ),
    );
  }
}

class _CupertinoChoice extends StatelessWidget {
  const _CupertinoChoice({
    required this.choice,
    required this.selected,
    required this.price,
    required this.onTap,
  });

  final DeliveryOption choice;
  final bool selected;
  final int price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ShopTappable(
        key: Key(_choiceKey(choice)),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: _Outlined(
          selected: selected,
          child: Row(
            children: <Widget>[
              c.CupertinoRadio<DeliveryOption>(
                value: choice,
                activeColor: palette.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      choice.title,
                      style: AppType.titleMedium.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      choice.detail,
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _priceLabel(price),
                style: AppType.labelLarge.copyWith(color: palette.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Payment

/// Step 3: the card. A demo: no card is charged and nothing is sent. The fields have the card
/// autofill hints, and the button fills in a test card that payment providers publish. Under
/// Material the number is grouped in fours and the expiry gets its slash as they are typed, as
/// in the Android app; under Cupertino the fields keep what is typed, as in the iOS app, and
/// the picture of the card shows the number in groups.
class PaymentStep extends StatelessWidget {
  const PaymentStep({
    super.key,
    required this.card,
    required this.showErrors,
    required this.save,
    required this.onSaveChanged,
  });

  final CardFields card;
  final bool showErrors;
  final bool save;
  final ValueChanged<bool> onSaveChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final material = set == CatalogSet.material;
    return AutofillGroup(
      child: Column(
        key: const Key('SHP-09-payment'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ListenableBuilder(
            listenable: card.listenable,
            builder: (context, _) => _CardPreview(card: card),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ShopTonalButton(
              key: const Key('SHP-09-test-card'),
              label: 'Use the test card',
              onPressed: () {
                card.fillTestCard(set);
                FocusManager.instance.primaryFocus?.unfocus();
              },
            ),
          ),
          const SizedBox(height: 12),
          ShopTextField(
            keyPrefix: 'SHP-09-card-number',
            label: 'Card number',
            controller: card.number,
            error: showErrors ? card.numberProblem : null,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.creditCardNumber],
            autocorrect: false,
            inputFormatters: material
                ? const <TextInputFormatter>[CardNumberFormatter()]
                : null,
            trailing: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Icon(
                checkoutIcon(
                  context,
                  m.Icons.credit_card,
                  c.CupertinoIcons.creditcard,
                ),
                size: 20,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: ShopTextField(
                  keyPrefix: 'SHP-09-card-expiry',
                  label: 'Expiry (MM/YY)',
                  controller: card.expiry,
                  error: showErrors ? card.expiryProblem : null,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[
                    AutofillHints.creditCardExpirationDate,
                  ],
                  autocorrect: false,
                  inputFormatters: material
                      ? const <TextInputFormatter>[ExpiryFormatter()]
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ShopTextField(
                  keyPrefix: 'SHP-09-card-cvv',
                  label: 'CVV',
                  controller: card.cvv,
                  error: showErrors ? card.cvvProblem : null,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[
                    AutofillHints.creditCardSecurityCode,
                  ],
                  autocorrect: false,
                  inputFormatters: material
                      ? <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ]
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ShopTextField(
            keyPrefix: 'SHP-09-card-name',
            label: 'Name on card',
            controller: card.name,
            error: showErrors ? card.nameProblem : null,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            autofillHints: const <String>[AutofillHints.creditCardName],
            autocorrect: false,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Save this card for next time',
                  style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                ),
              ),
              Semantics(
                label: 'Save this card for next time',
                child: switch (set) {
                  CatalogSet.material => m.Switch(
                    key: const Key('SHP-09-card-save'),
                    value: save,
                    onChanged: onSaveChanged,
                  ),
                  CatalogSet.cupertino => c.CupertinoSwitch(
                    key: const Key('SHP-09-card-save'),
                    value: save,
                    activeTrackColor: palette.accent,
                    onChanged: onSaveChanged,
                  ),
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(
                checkoutIcon(
                  context,
                  m.Icons.lock_outline,
                  c.CupertinoIcons.lock,
                ),
                size: 14,
                color: palette.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Demo only: no card is charged and nothing is sent.',
                  style: AppType.bodySmall.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A picture of the card that fills in as the fields are typed. Text, not an input. It keeps
/// its own colours in both themes, as a real card does, and reads left to right in every
/// language.
class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.card});

  final CardFields card;

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _dim = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    final name = card.name.text.trim();
    final small = AppType.labelSmall.copyWith(color: _dim);
    final body = AppType.bodyMedium.copyWith(color: _white);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AspectRatio(
        key: const Key('SHP-09-card-preview'),
        aspectRatio: 1.586,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.large),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xFF26323F),
                Color(0xFF4A5F73),
                Color(0xFF7D6A55),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Shop card',
                        style: AppType.titleMedium.copyWith(color: _white),
                      ),
                    ),
                    Icon(
                      checkoutIcon(
                        context,
                        m.Icons.credit_card,
                        c.CupertinoIcons.creditcard,
                      ),
                      color: _white,
                      size: 22,
                    ),
                  ],
                ),
                const Spacer(),
                Text('Card number', style: small),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    card.previewNumber,
                    key: const Key('SHP-09-card-preview-number'),
                    maxLines: 1,
                    style: AppType.monospace.copyWith(
                      color: _white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Cardholder', style: small),
                          Text(
                            name.isEmpty ? 'YOUR NAME' : name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: body,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Expires', style: small),
                        Text(
                          card.expiry.text.isEmpty ? 'MM/YY' : card.expiryText,
                          style: body.copyWith(
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Review

/// Step 4: everything once more, each part with a way back to its step. The address and the
/// card are private, so their two blocks are inside [RRMask].
class ReviewStep extends StatelessWidget {
  const ReviewStep({
    super.key,
    required this.address,
    required this.delivery,
    required this.store,
    required this.card,
    required this.totals,
    required this.onEdit,
  });

  final Address address;
  final DeliveryOption delivery;
  final Store? store;
  final CardFields card;
  final Totals totals;
  final ValueChanged<CheckoutStep> onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final shop = ShopScope.of(context);
    final big = AppType.bodyLarge.copyWith(color: palette.onSurface);
    final small = AppType.bodyMedium.copyWith(color: palette.onSurface);
    return Column(
      key: const Key('SHP-09-review'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _StepTitle('Check your order'),
        const SizedBox(height: 12),
        _ReviewSection(
          title: delivery == DeliveryOption.pickUp
              ? 'Billing address'
              : 'Ship to',
          onEdit: () => onEdit(CheckoutStep.address),
          child: RRMask(
            key: const Key('SHP-09-review-address'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(address.fullName, style: big),
                for (final line in addressLines(address))
                  Text(line, style: small),
                Text(address.phone, style: small),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Delivery',
          onEdit: () => onEdit(CheckoutStep.delivery),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(delivery.title, style: big),
              Text(
                delivery == DeliveryOption.pickUp
                    ? store?.name ?? ''
                    : delivery.detail,
                style: small,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Payment',
          onEdit: () => onEdit(CheckoutStep.payment),
          child: RRMask(
            key: const Key('SHP-09-review-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Card ending in ${card.last4}', style: big),
                Text(
                  'Expires ${card.expiryText} · ${card.name.text.trim()}',
                  style: small,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Items (${shop.bagCount})',
          child: Column(
            children: <Widget>[
              for (final line in shop.bag)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${line.quantity} × ${line.product.name}, ${line.color}, ${line.size}',
                          style: small,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatPrice(line.total),
                        style: small.copyWith(
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TotalsTable(
          totals: totals,
          keyPrefix: 'SHP-09-totals',
          discountLabel: shop.promoCode?.code,
        ),
      ],
    );
  }
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({required this.title, required this.child, this.onEdit});

  final String title;
  final Widget child;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return _Outlined(
      padding: const EdgeInsetsDirectional.only(
        start: 16,
        end: 8,
        top: 4,
        bottom: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: AppType.labelLarge.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
                if (onEdit != null)
                  Semantics(
                    label: 'Edit ${title.toLowerCase()}',
                    excludeSemantics: true,
                    button: true,
                    child: ShopTextButton(label: 'Edit', onPressed: onEdit),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}
