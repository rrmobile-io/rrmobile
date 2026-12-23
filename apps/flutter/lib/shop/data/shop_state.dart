import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../sdk/recording.dart';
import 'shop_account.dart';
import 'shop_data.dart';

/// One row of the bag: a product in one colour and size.
@immutable
class BagLine {
  const BagLine({
    required this.id,
    required this.productNumber,
    required this.color,
    required this.size,
    required this.quantity,
  });

  final int id;
  final int productNumber;
  final String color;
  final String size;
  final int quantity;

  Product get product => _productNumbered(productNumber);

  /// The row's price, in cents.
  int get total => product.price * quantity;

  BagLine copyWith({int? id, int? quantity}) => BagLine(
    id: id ?? this.id,
    productNumber: productNumber,
    color: color,
    size: size,
    quantity: quantity ?? this.quantity,
  );
}

// `product` of shop_data, under a name that BagLine's own `product` does not hide.
Product _productNumbered(int number) => product(number);

/// What an order costs, in cents.
@immutable
class Totals {
  const Totals({
    required this.subtotal,
    required this.discount,
    required this.delivery,
  });

  final int subtotal;
  final int discount;
  final int delivery;

  int get total => subtotal - discount + delivery;

  @override
  bool operator ==(Object other) =>
      other is Totals &&
      other.subtotal == subtotal &&
      other.discount == discount &&
      other.delivery == delivery;

  @override
  int get hashCode => Object.hash(subtotal, discount, delivery);

  @override
  String toString() =>
      'Totals(subtotal: $subtotal, discount: $discount, delivery: $delivery, total: $total)';
}

/// Who is in the shop: no one yet (the login screens show), a guest, or the signed-in
/// customer of shop_account.dart.
enum ShopSession { none, guest, signedIn }

const List<String> _shortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A date as the shop writes it, such as "2 Nov 2026".
String shortDate(DateTime date) =>
    '${date.day} ${_shortMonths[date.month - 1]} ${date.year}';

/// What the shop remembers while the app runs: who is in, the bag, the wishlist, the promo
/// code, the orders placed in this run, recent searches and a few hand-overs between screens.
/// It lives in memory only, so every launch starts the same. The methods change it at once,
/// tell the listeners, and return what the caller needs, such as the id of a new bag row for
/// Undo. The rules and the arithmetic are those of the other example apps.
class ShopState extends ChangeNotifier {
  ShopState() {
    // The bag is not empty on the first visit: a signed-in customer left two things in it.
    _addLine(3, product(3).colors.first.name, 'M', 1);
    _addLine(19, product(19).colors.first.name, 'One size', 1);
  }

  static const int maxQuantity = 9;
  static const int maxRecentSearches = 5;

  ShopSession _session = ShopSession.none;
  List<BagLine> _bag = const <BagLine>[];
  List<int> _favorites = const <int>[];
  List<Order> _orders = const <Order>[];
  Order? _lastOrder;
  List<String> _recentSearches = const <String>['linen dress', 'tote'];
  PromoCode? _promoCode;
  String? _photoSearchQuery;
  bool _searchExpand = false;
  String? _pickUpStoreId;
  int _nextLineId = 1;
  int _ordersPlaced = 0;

  /// Who is in the shop.
  ShopSession get session => _session;

  /// True once the login screens are left, signed in or as a guest.
  bool get entered => _session != ShopSession.none;

  /// False for a guest. A signed-in customer is always [customer].
  bool get signedIn => _session == ShopSession.signedIn;

  /// The bag's rows, in the order they were added.
  List<BagLine> get bag => _bag;

  /// The products on the wishlist, by number, in the order they were added.
  List<int> get favorites => _favorites;

  /// Orders the signed-in customer placed while the app runs, newest first. The orders from
  /// before are [pastOrders].
  List<Order> get orders => _orders;

  /// The order placed last, signed in or not, for the checkout's confirmation.
  Order? get lastOrder => _lastOrder;

  /// What was searched, newest first, at most [maxRecentSearches].
  List<String> get recentSearches => _recentSearches;

  PromoCode? get promoCode => _promoCode;

  /// What a photo search found, waiting for the search screen to show it.
  String? get photoSearchQuery => _photoSearchQuery;

  /// Set by the home screen's search button: the search screen then opens its field.
  bool get searchExpand => _searchExpand;

  /// The store the checkout's pick-up option uses, chosen on the store locator.
  String? get pickUpStoreId => _pickUpStoreId;

  /// How many things are in the bag: the sum of the quantities.
  int get bagCount => _bag.fold(0, (sum, line) => sum + line.quantity);

  /// The bag's price before discount and delivery, in cents.
  int get subtotal => _bag.fold(0, (sum, line) => sum + line.total);

  /// Leaves the login screens, as the customer or as a guest.
  void enter({required bool signedIn}) {
    _session = signedIn ? ShopSession.signedIn : ShopSession.guest;
    notifyListeners();
  }

  /// A link opened a screen past the login with no one in: the shop is then open to a guest.
  /// It is called while a route is chosen, so the listeners hear of it right after.
  void enterFromLink() {
    if (entered) {
      return;
    }
    _session = ShopSession.guest;
    scheduleMicrotask(notifyListeners);
  }

  /// Back to the login screens. The bag and the wishlist stay, as in the other apps.
  void leave() {
    _session = ShopSession.none;
    notifyListeners();
  }

  bool isFavorite(int productNumber) => _favorites.contains(productNumber);

  void toggleFavorite(int productNumber) {
    _favorites = isFavorite(productNumber)
        ? List<int>.unmodifiable(_favorites.where((n) => n != productNumber))
        : List<int>.unmodifiable(<int>[..._favorites, productNumber]);
    notifyListeners();
  }

  /// Adds to the bag, joining a row with the same product, colour and size, up to
  /// [maxQuantity]. Returns the row's id.
  int addToBag(int productNumber, String color, String size, int quantity) {
    final id = _addLine(productNumber, color, size, quantity);
    notifyListeners();
    return id;
  }

  int _addLine(int productNumber, String color, String size, int quantity) {
    for (final line in _bag) {
      if (line.productNumber == productNumber &&
          line.color == color &&
          line.size == size) {
        _replaceLine(
          line.copyWith(
            quantity: math.min(line.quantity + quantity, maxQuantity),
          ),
        );
        return line.id;
      }
    }
    final line = BagLine(
      id: _nextLineId,
      productNumber: productNumber,
      color: color,
      size: size,
      quantity: quantity,
    );
    _nextLineId += 1;
    _bag = List<BagLine>.unmodifiable(<BagLine>[..._bag, line]);
    return line.id;
  }

  void _replaceLine(BagLine changed) {
    _bag = List<BagLine>.unmodifiable(<BagLine>[
      for (final line in _bag) line.id == changed.id ? changed : line,
    ]);
  }

  /// Undoes [addToBag]: takes [quantity] off the row, and removes the row when nothing is
  /// left.
  void takeFromBag(int lineId, int quantity) {
    final line = _lineWithId(lineId);
    if (line == null) {
      return;
    }
    final left = line.quantity - quantity;
    if (left > 0) {
      _replaceLine(line.copyWith(quantity: left));
    } else {
      _bag = List<BagLine>.unmodifiable(
        _bag.where((item) => item.id != lineId),
      );
    }
    notifyListeners();
  }

  /// Sets a row's quantity, kept between 1 and [maxQuantity].
  void setQuantity(int lineId, int quantity) {
    final line = _lineWithId(lineId);
    if (line == null) {
      return;
    }
    _replaceLine(line.copyWith(quantity: quantity.clamp(1, maxQuantity)));
    notifyListeners();
  }

  /// Removes a row and returns where it was, so the caller can offer Undo.
  ({int index, BagLine line})? removeFromBag(int lineId) {
    final index = _bag.indexWhere((line) => line.id == lineId);
    if (index < 0) {
      return null;
    }
    final line = _bag[index];
    _bag = List<BagLine>.unmodifiable(_bag.where((item) => item.id != lineId));
    notifyListeners();
    return (index: index, line: line);
  }

  /// Puts a removed row back where it was, with a new id.
  void restoreToBag(int index, BagLine line) {
    final bag = <BagLine>[..._bag];
    bag.insert(index.clamp(0, bag.length), line.copyWith(id: _nextLineId));
    _nextLineId += 1;
    _bag = List<BagLine>.unmodifiable(bag);
    notifyListeners();
  }

  void setPromoCode(PromoCode? promoCode) {
    _promoCode = promoCode;
    notifyListeners();
  }

  /// Puts a search on top of the recent ones, trimmed and in lower case. An empty one is
  /// not kept.
  void recordSearch(String query) {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) {
      return;
    }
    _recentSearches = List<String>.unmodifiable(
      <String>[
        clean,
        ..._recentSearches.where((recent) => recent != clean),
      ].take(maxRecentSearches),
    );
    notifyListeners();
  }

  void forgetSearch(String query) {
    _recentSearches = List<String>.unmodifiable(
      _recentSearches.where((recent) => recent != query),
    );
    notifyListeners();
  }

  void setPhotoSearchQuery(String? query) {
    _photoSearchQuery = query;
    notifyListeners();
  }

  void setSearchExpand(bool expand) {
    _searchExpand = expand;
    notifyListeners();
  }

  void setPickUpStore(String? storeId) {
    _pickUpStoreId = storeId;
    notifyListeners();
  }

  /// The totals of the bag as it is now, for one way of delivering it. Standard delivery is
  /// free from [freeDeliveryFrom] after the discount, and costs [standardFee] below it.
  Totals totals([DeliveryOption option = DeliveryOption.standard]) {
    final subtotal = this.subtotal;
    final discount = _promoCode?.discount(subtotal) ?? 0;
    final delivery = switch (option) {
      DeliveryOption.standard =>
        subtotal - discount >= freeDeliveryFrom ? 0 : standardFee,
      DeliveryOption.express => DeliveryOption.express.price,
      DeliveryOption.pickUp => 0,
    };
    return Totals(subtotal: subtotal, discount: discount, delivery: delivery);
  }

  /// Turns the bag into an order dated [now] (today when not given), then empties the bag and
  /// drops the promo code. A guest's order is not kept in [orders].
  Order placeOrder(int total, {DateTime? now}) {
    _ordersPlaced += 1;
    final order = Order(
      number: 'RR-${10500 + _ordersPlaced}',
      date: shortDate(now ?? DateTime.now()),
      status: OrderStatus.processing,
      itemCount: bagCount,
      total: total,
    );
    Recording.instance.addCustomEvent('order-placed', <String, Object?>{
      'order': order.number,
      'items': order.itemCount,
      'total': total,
    });
    if (signedIn) {
      _orders = List<Order>.unmodifiable(<Order>[order, ..._orders]);
    }
    _lastOrder = order;
    _bag = const <BagLine>[];
    _promoCode = null;
    notifyListeners();
    return order;
  }

  BagLine? _lineWithId(int lineId) {
    for (final line in _bag) {
      if (line.id == lineId) {
        return line;
      }
    }
    return null;
  }
}

/// Hands the shop's state down the tree. The app puts it above both roots, so every shop
/// screen, sheet and dialog can reach it. A widget that calls [of] is rebuilt when the state
/// changes; [read] gives it without that, for a button's handler.
class ShopScope extends InheritedNotifier<ShopState> {
  const ShopScope({super.key, required ShopState state, required super.child})
    : super(notifier: state);

  /// The shop's state, and a rebuild of the caller when it changes.
  static ShopState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ShopScope>();
    assert(scope != null, 'No ShopScope above this widget');
    return scope!.notifier!;
  }

  /// The shop's state, with no rebuild when it changes.
  static ShopState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ShopScope>();
    assert(scope != null, 'No ShopScope above this widget');
    return scope!.notifier!;
  }

  /// The shop's state, or null where there is none.
  static ShopState? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShopScope>()?.notifier;
}
