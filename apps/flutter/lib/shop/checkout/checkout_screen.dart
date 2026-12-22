import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'checkout_forms.dart';
import 'checkout_steps.dart';
import 'order_confirmation.dart';

/// SHP-09: the checkout, in four steps (address, delivery, payment and review), a question
/// before the order is placed, and the confirmation after it. It covers the tab bar.
///
/// For a recorder this is the screen where masking matters most: an address, a phone number
/// and a card. It also has a group of radio rows, a dialog, a wait behind a scrim and a Lottie
/// animation.
///
/// Under Material the steps are a horizontal [m.Stepper], as the catalog's stepper row shows
/// it; under Cupertino they are pages under a [c.CupertinoSlidingSegmentedControl]. In both, a
/// finished step can be tapped to go back to it, and the button at the bottom goes on. The
/// pick-up store is chosen on the store locator, which puts it in the shop's state; this
/// screen stays under it and keeps what was typed.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final AddressFields _address = AddressFields();
  final CardFields _card = CardFields();
  late final PageController _pages = PageController(initialPage: _step.index);

  CheckoutStep _step = CheckoutStep.address;
  bool _showErrors = false;
  DeliveryOption _delivery = DeliveryOption.standard;
  bool _saveCard = false;
  bool _placing = false;
  Order? _placed;
  Timer? _placingTimer;

  @override
  void dispose() {
    _placingTimer?.cancel();
    _pages.dispose();
    _address.dispose();
    _card.dispose();
    super.dispose();
  }

  bool _stepIsValid(ShopState shop) => switch (_step) {
    CheckoutStep.address => addressProblems(
      _address,
      SettingsScope.setOf(context),
    ).isEmpty,
    CheckoutStep.delivery =>
      _delivery != DeliveryOption.pickUp ||
          storeById(shop.pickUpStoreId) != null,
    CheckoutStep.payment => _card.isComplete,
    CheckoutStep.review => true,
  };

  void _go(CheckoutStep next) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = next;
      _showErrors = false;
    });
    if (SettingsScope.setOf(context) == CatalogSet.cupertino &&
        _pages.hasClients) {
      _pages.animateToPage(
        next.index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goForward() {
    final shop = ShopScope.read(context);
    if (!_stepIsValid(shop)) {
      setState(() => _showErrors = true);
      return;
    }
    if (_step == CheckoutStep.review) {
      _confirm(shop);
    } else {
      _go(CheckoutStep.values[_step.index + 1]);
    }
  }

  /// The back button: a step back, out of the checkout, or, once placed, home.
  void _goBack() {
    if (_placed != null) {
      _leaveFor(ShopTab.home);
    } else if (_step != CheckoutStep.address) {
      _go(CheckoutStep.values[_step.index - 1]);
    } else {
      closeShopScreen(context);
    }
  }

  /// The question before the order is placed. Only the card's last four digits are in it.
  Future<void> _confirm(ShopState shop) async {
    final total = formatPrice(shop.totals(_delivery).total);
    final message =
        'You will pay $total with the card ending in ${_card.last4}. '
        'This is a demo: nothing is charged.';
    final Future<bool?> answer = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.showDialog<bool>(
        context: context,
        builder: (context) => m.AlertDialog(
          key: const Key('SHP-09-dialog'),
          icon: const Icon(m.Icons.lock_outline),
          title: const Text('Place your order?'),
          content: Text(message),
          actions: <Widget>[
            m.TextButton(
              key: const Key('SHP-09-not-yet'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not yet'),
            ),
            m.TextButton(
              key: const Key('SHP-09-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Place order'),
            ),
          ],
        ),
      ),
      CatalogSet.cupertino => c.showCupertinoDialog<bool>(
        context: context,
        builder: (context) => c.CupertinoAlertDialog(
          key: const Key('SHP-09-dialog'),
          title: const Text('Place your order?'),
          content: Text(message),
          actions: <Widget>[
            c.CupertinoDialogAction(
              key: const Key('SHP-09-not-yet'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not yet'),
            ),
            c.CupertinoDialogAction(
              key: const Key('SHP-09-confirm'),
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Place order'),
            ),
          ],
        ),
      ),
    };
    final place = await answer;
    if (mounted && (place ?? false)) {
      _placeOrder();
    }
  }

  /// The fake payment: a short wait behind a scrim, as long as the other apps' wait, then the
  /// order exists.
  void _placeOrder() {
    setState(() => _placing = true);
    _placingTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) {
        return;
      }
      final shop = ShopScope.read(context);
      final order = shop.placeOrder(shop.totals(_delivery).total);
      setState(() {
        _placing = false;
        _placed = order;
      });
    });
  }

  /// Back to the bag tab's first screen, then to another tab, as the other apps do once the
  /// order is placed.
  void _leaveFor(ShopTab tab) {
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell == null) {
      showShopTab(context, tab);
      return;
    }
    shell.goBranch(ShopTab.bag.index, initialLocation: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (shell.mounted) {
        shell.goBranch(tab.index);
      }
    });
  }

  void _chooseStore() => openStores(context, choosing: true);

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final placed = _placed;
    final totals = shop.totals(_delivery);

    final Widget body;
    Widget? bottomBar;
    if (placed != null) {
      body = OrderConfirmation(
        order: placed,
        onContinueShopping: () => _leaveFor(ShopTab.home),
        onViewOrders: () => _leaveFor(ShopTab.profile),
      );
    } else if (shop.bag.isEmpty) {
      body = Center(
        child: SingleChildScrollView(
          child: ShopEmptyState(
            title: 'Nothing to check out',
            text: 'Your bag is empty.',
            action: ShopOutlinedButton(
              key: const Key('SHP-09-empty-back'),
              label: 'Back',
              expand: false,
              onPressed: () => closeShopScreen(context),
            ),
          ),
        ),
      );
    } else {
      body = Stack(
        children: <Widget>[
          Positioned.fill(
            child: switch (set) {
              CatalogSet.material => _materialSteps(palette, shop, totals),
              CatalogSet.cupertino => _cupertinoSteps(shop, totals),
            },
          ),
          if (_placing) Positioned.fill(child: _PlacingScrim()),
        ],
      );
      bottomBar = ShopBottomBar(
        child: ShopPrimaryButton(
          key: const Key('SHP-09-continue'),
          label: _step == CheckoutStep.review
              ? '${_step.next} · ${formatPrice(totals.total)}'
              : _step.next,
          onPressed: _placing ? null : _goForward,
        ),
      );
    }

    return ShopPage(
      key: const Key('SHP-09'),
      keyPrefix: 'SHP-09',
      title: placed != null ? 'Order placed' : 'Checkout',
      leading: ShopBarButton(
        key: const Key('SHP-09-back'),
        icon: (placed != null ? ShopIcons.close : ShopIcons.back).of(set),
        label: placed != null ? 'Close' : 'Back',
        onPressed: _goBack,
      ),
      actions: const <Widget>[ShopSettingsButton()],
      bottomBar: bottomBar,
      // The system's back goes a step back, not out of the checkout.
      body: PopScope<Object?>(
        canPop:
            placed == null &&
            (_step == CheckoutStep.address || shop.bag.isEmpty),
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _goBack();
          }
        },
        child: body,
      ),
    );
  }

  /// What a step shows, the same in both sets.
  Widget _stepContent(CheckoutStep step, ShopState shop, Totals totals) {
    final set = SettingsScope.setOf(context);
    final store = storeById(shop.pickUpStoreId);
    final showErrors = _showErrors && step == _step;
    return switch (step) {
      CheckoutStep.address => ListenableBuilder(
        listenable: _address.listenable,
        builder: (context, _) => AddressStep(
          fields: _address,
          problems: showErrors
              ? addressProblems(_address, set)
              : const <AddressField, String>{},
          signedIn: shop.signedIn,
        ),
      ),
      CheckoutStep.delivery => DeliveryStep(
        option: _delivery,
        onChanged: (option) => setState(() => _delivery = option),
        store: store,
        showErrors: showErrors,
        standardPrice: shop.totals().delivery,
        onChooseStore: _chooseStore,
      ),
      CheckoutStep.payment => ListenableBuilder(
        listenable: _card.listenable,
        builder: (context, _) => PaymentStep(
          card: _card,
          showErrors: showErrors,
          save: _saveCard,
          onSaveChanged: (save) => setState(() => _saveCard = save),
        ),
      ),
      CheckoutStep.review => ReviewStep(
        address: _address.toAddress(),
        delivery: _delivery,
        store: store,
        card: _card,
        totals: totals,
        onEdit: _go,
      ),
    };
  }

  /// Material: a horizontal stepper with the step's title under each circle. Its own buttons
  /// are left out: the bar at the bottom goes on, as in the Android app.
  ///
  /// The stepper sizes each title to its text, so on a narrow phone or with large text four
  /// titles would not fit: each gets a quarter of the width, less the lines between, and
  /// shrinks to fit it.
  Widget _materialSteps(Palette palette, ShopState shop, Totals totals) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _stepper(palette, shop, totals, constraints.maxWidth),
    );
  }

  static const double _headerPadding = 8;
  static const double _iconMargin = 2;

  /// The width each step's title gets: the row, less its padding, the margins and a short
  /// line between each two steps, shared by four.
  static double _labelWidth(double width) {
    const fixed =
        2 * _headerPadding + 4 * 2 * _iconMargin + 3 * (2 * _iconMargin + 8);
    final share = (width - fixed) / CheckoutStep.values.length;
    return share < 24 ? 24 : share;
  }

  Widget _stepper(
    Palette palette,
    ShopState shop,
    Totals totals,
    double width,
  ) {
    final labelWidth = _labelWidth(width);
    return m.Stepper(
      key: const Key('SHP-09-steps'),
      type: m.StepperType.horizontal,
      currentStep: _step.index,
      elevation: 0,
      headerPadding: const EdgeInsets.symmetric(horizontal: _headerPadding),
      stepIconMargin: const EdgeInsets.symmetric(horizontal: _iconMargin),
      contentPadding: const EdgeInsets.all(16),
      connectorColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.primary
            : palette.surfaceVariant,
      ),
      stepIconBuilder: (index, state) => switch (state) {
        m.StepState.complete => Icon(
          ShopIcons.check.material,
          size: 16,
          color: palette.onPrimary,
        ),
        _ => Text(
          '${index + 1}',
          style: AppType.labelMedium.copyWith(
            color: index == _step.index
                ? palette.onPrimary
                : palette.onSurfaceVariant,
          ),
        ),
      },
      onStepTapped: (index) {
        if (index < _step.index) {
          _go(CheckoutStep.values[index]);
        }
      },
      controlsBuilder: (context, details) => const SizedBox.shrink(),
      steps: <m.Step>[
        for (final step in CheckoutStep.values)
          m.Step(
            title: const SizedBox.shrink(),
            label: SizedBox(
              width: labelWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  step.title,
                  key: Key('SHP-09-step-${step.index}'),
                  maxLines: 1,
                  style: AppType.labelMedium.copyWith(
                    color: step == _step
                        ? palette.onSurface
                        : palette.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            isActive: step.index <= _step.index,
            state: step.index < _step.index
                ? m.StepState.complete
                : m.StepState.indexed,
            content: _stepContent(step, shop, totals),
          ),
      ],
    );
  }

  /// Cupertino: the steps as pages, with a sliding segmented control over them. A finished
  /// step's segment goes back to it; the ones still to come cannot be picked.
  Widget _cupertinoSteps(ShopState shop, Totals totals) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: c.CupertinoSlidingSegmentedControl<int>(
              key: const Key('SHP-09-steps'),
              groupValue: _step.index,
              disabledChildren: <int>{
                for (final step in CheckoutStep.values)
                  if (step.index > _step.index) step.index,
              },
              onValueChanged: (index) {
                if (index != null && index < _step.index) {
                  _go(CheckoutStep.values[index]);
                }
              },
              children: <int, Widget>{
                for (final step in CheckoutStep.values)
                  step.index: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      step.title,
                      key: Key('SHP-09-step-${step.index}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              },
            ),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pages,
            // The steps move with the control and the button, not with a swipe.
            physics: const NeverScrollableScrollPhysics(),
            children: <Widget>[
              for (final step in CheckoutStep.values)
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: _stepContent(step, shop, totals),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The wait while the order is placed: a scrim over the steps, and a card with the set's
/// spinner. It takes every tap.
class _PlacingScrim extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return AbsorbPointer(
      key: const Key('SHP-09-placing'),
      child: ColoredBox(
        color: palette.scrim.withValues(alpha: 0.4),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: palette.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.large),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ShopLoadingIndicator(color: palette.onSurface),
                const SizedBox(width: 16),
                Flexible(
                  child: Text(
                    'Placing your order…',
                    style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
