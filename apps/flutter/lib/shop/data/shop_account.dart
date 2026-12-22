import 'package:flutter/foundation.dart';

// The signed-in customer, their past orders, the stores and the checkout options. All of it is
// invented: the person, the streets, the towns and the phone number do not exist. Phone numbers
// use the 555-01xx range, which is set aside for fiction. The values are those of the other
// example apps, so every app shows the same account.

/// A postal address.
@immutable
class Address {
  const Address({
    required this.fullName,
    required this.street,
    required this.apartment,
    required this.city,
    required this.region,
    required this.postalCode,
    required this.country,
    required this.phone,
  });

  final String fullName;
  final String street;
  final String apartment;
  final String city;
  final String region;
  final String postalCode;
  final String country;
  final String phone;
}

/// The address on three lines, as a label shows it.
List<String> addressLines(Address address) {
  final apartment = address.apartment.trim();
  return <String>[
    address.street + (apartment.isEmpty ? '' : ', $apartment'),
    '${address.city}, ${address.region} ${address.postalCode}',
    address.country,
  ];
}

/// The shop's one customer: whoever signs in is this person.
@immutable
class Customer {
  const Customer({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.birthDate,
    required this.memberSince,
    required this.avatarSlot,
    required this.address,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String birthDate;
  final String memberSince;
  final String avatarSlot;
  final Address address;
}

String fullName(Customer person) => '${person.firstName} ${person.lastName}';

/// Where an order is.
enum OrderStatus {
  processing('Processing'),
  shipped('Shipped'),
  delivered('Delivered'),
  returned('Returned');

  const OrderStatus(this.label);

  final String label;
}

/// An order the customer placed.
@immutable
class Order {
  const Order({
    required this.number,
    required this.date,
    required this.status,
    required this.itemCount,
    required this.total,
  });

  final String number;
  final String date;
  final OrderStatus status;
  final int itemCount;

  /// In cents.
  final int total;
}

/// A store of the shop, on the store locator's map.
@immutable
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.street,
    required this.hours,
    required this.openNow,
    required this.distance,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final String street;
  final String hours;
  final bool openNow;
  final String distance;
  final double latitude;
  final double longitude;
}

/// The ways an order can be delivered, in the order the checkout lists them.
enum DeliveryOption {
  standard('Standard', '3 to 5 working days', 0),
  express('Express', 'Next working day, ordered before 8 pm', 1200),
  pickUp('Pick up in store', 'Ready in 2 hours at a store you choose', 0);

  const DeliveryOption(this.title, this.detail, this.price);

  final String title;
  final String detail;

  /// In cents. Standard delivery costs [standardFee] below [freeDeliveryFrom]; the totals
  /// work that out.
  final int price;
}

/// The delivery options, in order.
const List<DeliveryOption> deliveryOptions = DeliveryOption.values;

/// A promo code and what it takes off the subtotal, in cents.
@immutable
class PromoCode {
  const PromoCode({
    required this.code,
    required this.label,
    required this.discount,
  });

  final String code;
  final String label;
  final int Function(int subtotal) discount;
}

const Customer customer = Customer(
  firstName: 'Robin',
  lastName: 'Ashby',
  email: 'robin.ashby@example.com',
  birthDate: '14 March 1991',
  memberSince: '2023',
  avatarSlot: 'avatar-01',
  address: Address(
    fullName: 'Robin Ashby',
    street: '27 Larkfield Row',
    apartment: 'Apt 4B',
    city: 'Brightwater',
    region: 'CA',
    postalCode: '94000',
    country: 'United States',
    phone: '+1 555 0142',
  ),
);

/// Orders placed before this session. New ones go on top while the app runs.
const List<Order> pastOrders = <Order>[
  Order(
    number: 'RR-10482',
    date: '2 Nov 2026',
    status: OrderStatus.delivered,
    itemCount: 2,
    total: 21400,
  ),
  Order(
    number: 'RR-10377',
    date: '18 Sep 2026',
    status: OrderStatus.delivered,
    itemCount: 1,
    total: 8900,
  ),
  Order(
    number: 'RR-10251',
    date: '3 Jul 2026',
    status: OrderStatus.returned,
    itemCount: 1,
    total: 12900,
  ),
];

/// Invented stores, placed around one point so they fit on one map.
const List<Store> stores = <Store>[
  Store(
    id: 'harbour',
    name: 'Shop Harbour Street',
    street: '14 Harbour Street',
    hours: '10:00 to 20:00',
    openNow: true,
    distance: '0.4 mi',
    latitude: 37.7955,
    longitude: -122.3937,
  ),
  Store(
    id: 'mill',
    name: 'Shop Mill Lane',
    street: '3 Mill Lane',
    hours: '10:00 to 19:00',
    openNow: true,
    distance: '0.9 mi',
    latitude: 37.788,
    longitude: -122.4075,
  ),
  Store(
    id: 'station',
    name: 'Shop Station Square',
    street: '1 Station Square',
    hours: '09:00 to 21:00',
    openNow: true,
    distance: '1.3 mi',
    latitude: 37.7765,
    longitude: -122.3942,
  ),
  Store(
    id: 'riverside',
    name: 'Shop Riverside',
    street: '88 Riverside Walk',
    hours: '11:00 to 18:00',
    openNow: false,
    distance: '2.1 mi',
    latitude: 37.7694,
    longitude: -122.4862,
  ),
  Store(
    id: 'oldtown',
    name: 'Shop Old Town',
    street: '6 Chapel Yard',
    hours: '10:00 to 18:00',
    openNow: false,
    distance: '2.6 mi',
    latitude: 37.8002,
    longitude: -122.4378,
  ),
  Store(
    id: 'northpark',
    name: 'Shop North Park',
    street: '210 Park Avenue North',
    hours: '10:00 to 20:00',
    openNow: true,
    distance: '3.4 mi',
    latitude: 37.8044,
    longitude: -122.466,
  ),
];

/// The store with this id, if there is one.
Store? storeById(String? id) {
  for (final store in stores) {
    if (store.id == id) {
      return store;
    }
  }
  return null;
}

int _tenPercentOff(int subtotal) => subtotal ~/ 10;

int _twentyOffOver150(int subtotal) => subtotal >= 15000 ? 2000 : 0;

/// Promo codes the bag accepts. The bag screen tells the user to try the first one.
const List<PromoCode> promoCodes = <PromoCode>[
  PromoCode(code: 'WELCOME10', label: '10% off', discount: _tenPercentOff),
  PromoCode(
    code: 'SAVE20',
    label: '\$20 off orders over \$150',
    discount: _twentyOffOver150,
  ),
];

/// The promo code typed, in any case and with spaces around it, or null.
PromoCode? findPromoCode(String code) {
  final clean = code.trim().toUpperCase();
  for (final promo in promoCodes) {
    if (promo.code == clean) {
      return promo;
    }
  }
  return null;
}

/// Standard delivery is free over this subtotal, in cents; below it, it costs [standardFee].
const int freeDeliveryFrom = 10000;
const int standardFee = 495;

/// What the search shows before anything is typed.
const List<String> popularSearches = <String>[
  'Corset gown',
  'Check shirt',
  'Sunglasses',
  'Gold earrings',
];

/// A test card that payment providers publish for testing. Never a real card.
const String testCardNumber = '4242424242424242';
const String testCardExpiry = '1234';
const String testCardCVV = '123';
