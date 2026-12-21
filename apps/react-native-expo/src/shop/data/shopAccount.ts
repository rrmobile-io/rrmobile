// The signed-in customer, their past orders, the stores and the checkout options. All of it is
// invented: the person, the streets, the towns and the phone number do not exist. Phone numbers
// use the 555-01xx range, which is set aside for fiction. The values are those of apps/android
// and apps/ios (ShopAccount there).

export type Address = {
  fullName: string;
  street: string;
  apartment: string;
  city: string;
  region: string;
  postalCode: string;
  country: string;
  phone: string;
};

/** The address on three lines, as a label shows it. */
export function addressLines(address: Address): string[] {
  const apartment = address.apartment.trim();
  return [
    address.street + (apartment ? `, ${apartment}` : ''),
    `${address.city}, ${address.region} ${address.postalCode}`,
    address.country,
  ];
}

export type Customer = {
  firstName: string;
  lastName: string;
  email: string;
  birthDate: string;
  memberSince: string;
  avatarSlot: string;
  address: Address;
};

export type OrderStatus = 'Processing' | 'Shipped' | 'Delivered' | 'Returned';

export type Order = {
  number: string;
  date: string;
  status: OrderStatus;
  itemCount: number;
  /** In cents. */
  total: number;
};

export type Store = {
  id: string;
  name: string;
  street: string;
  hours: string;
  openNow: boolean;
  distance: string;
  latitude: number;
  longitude: number;
};

export type DeliveryOption = 'standard' | 'express' | 'pickUp';

export const deliveryOptions: {
  id: DeliveryOption;
  title: string;
  detail: string;
  /** In cents. */
  price: number;
}[] = [
  {
    id: 'standard',
    title: 'Standard',
    detail: '3 to 5 working days',
    price: 0,
  },
  {
    id: 'express',
    title: 'Express',
    detail: 'Next working day, ordered before 8 pm',
    price: 1200,
  },
  {
    id: 'pickUp',
    title: 'Pick up in store',
    detail: 'Ready in 2 hours at a store you choose',
    price: 0,
  },
];

export function deliveryOption(id: DeliveryOption) {
  return deliveryOptions.find(option => option.id === id) ?? deliveryOptions[0];
}

/** A promo code and what it takes off the subtotal, in cents. */
export type PromoCode = {
  code: string;
  label: string;
  discount: (subtotal: number) => number;
};

export const customer: Customer = {
  firstName: 'Robin',
  lastName: 'Ashby',
  email: 'robin.ashby@example.com',
  birthDate: '14 March 1991',
  memberSince: '2023',
  avatarSlot: 'avatar-01',
  address: {
    fullName: 'Robin Ashby',
    street: '27 Larkfield Row',
    apartment: 'Apt 4B',
    city: 'Brightwater',
    region: 'CA',
    postalCode: '94000',
    country: 'United States',
    phone: '+1 555 0142',
  },
};

export function fullName(person: Customer): string {
  return `${person.firstName} ${person.lastName}`;
}

/** Orders placed before this session. New ones go on top while the app runs. */
export const pastOrders: Order[] = [
  {
    number: 'RR-10482',
    date: '2 Nov 2026',
    status: 'Delivered',
    itemCount: 2,
    total: 21400,
  },
  {
    number: 'RR-10377',
    date: '18 Sep 2026',
    status: 'Delivered',
    itemCount: 1,
    total: 8900,
  },
  {
    number: 'RR-10251',
    date: '3 Jul 2026',
    status: 'Returned',
    itemCount: 1,
    total: 12900,
  },
];

/** Invented stores, placed around one point so they fit on one map. */
export const stores: Store[] = [
  {
    id: 'harbour',
    name: 'Shop Harbour Street',
    street: '14 Harbour Street',
    hours: '10:00 to 20:00',
    openNow: true,
    distance: '0.4 mi',
    latitude: 37.7955,
    longitude: -122.3937,
  },
  {
    id: 'mill',
    name: 'Shop Mill Lane',
    street: '3 Mill Lane',
    hours: '10:00 to 19:00',
    openNow: true,
    distance: '0.9 mi',
    latitude: 37.788,
    longitude: -122.4075,
  },
  {
    id: 'station',
    name: 'Shop Station Square',
    street: '1 Station Square',
    hours: '09:00 to 21:00',
    openNow: true,
    distance: '1.3 mi',
    latitude: 37.7765,
    longitude: -122.3942,
  },
  {
    id: 'riverside',
    name: 'Shop Riverside',
    street: '88 Riverside Walk',
    hours: '11:00 to 18:00',
    openNow: false,
    distance: '2.1 mi',
    latitude: 37.7694,
    longitude: -122.4862,
  },
  {
    id: 'oldtown',
    name: 'Shop Old Town',
    street: '6 Chapel Yard',
    hours: '10:00 to 18:00',
    openNow: false,
    distance: '2.6 mi',
    latitude: 37.8002,
    longitude: -122.4378,
  },
  {
    id: 'northpark',
    name: 'Shop North Park',
    street: '210 Park Avenue North',
    hours: '10:00 to 20:00',
    openNow: true,
    distance: '3.4 mi',
    latitude: 37.8044,
    longitude: -122.466,
  },
];

/** Promo codes the bag accepts. The bag screen tells the user to try the first one. */
export const promoCodes: PromoCode[] = [
  {
    code: 'WELCOME10',
    label: '10% off',
    discount: subtotal => Math.floor(subtotal / 10),
  },
  {
    code: 'SAVE20',
    label: '$20 off orders over $150',
    discount: subtotal => (subtotal >= 15000 ? 2000 : 0),
  },
];

export function findPromoCode(code: string): PromoCode | undefined {
  const clean = code.trim().toUpperCase();
  return promoCodes.find(promo => promo.code === clean);
}

/** Standard delivery is free over this subtotal, in cents; below it, it costs standardFee. */
export const freeDeliveryFrom = 10000;
export const standardFee = 495;

/** What the search shows before anything is typed. */
export const popularSearches = [
  'Corset gown',
  'Check shirt',
  'Sunglasses',
  'Gold earrings',
];

/** A test card that payment providers publish for testing. Never a real card. */
export const testCardNumber = '4242424242424242';
export const testCardExpiry = '1234';
export const testCardCVV = '123';
