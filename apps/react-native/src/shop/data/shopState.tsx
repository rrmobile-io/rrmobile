import React, { createContext, useContext, useSyncExternalStore } from 'react';
import { Recording } from '../../sdk/Recording';
import {
  DeliveryOption,
  deliveryOption,
  freeDeliveryFrom,
  Order,
  PromoCode,
  standardFee,
} from './shopAccount';
import { product, Product } from './shopData';

/** One row of the bag: a product in one colour and size. */
export type BagLine = {
  id: number;
  productNumber: number;
  color: string;
  size: string;
  quantity: number;
};

export const maxQuantity = 9;
const maxRecentSearches = 5;

export function lineProduct(line: BagLine): Product {
  return product(line.productNumber);
}

export function lineTotal(line: BagLine): number {
  return lineProduct(line).price * line.quantity;
}

/** What the shop remembers while the app runs. Each change makes a new snapshot. */
export type ShopSnapshot = {
  bag: BagLine[];
  favorites: number[];
  /** Orders the signed-in customer placed while the app runs, newest first. */
  orders: Order[];
  /** The order placed last, signed in or not, for the checkout's confirmation. */
  lastOrder?: Order;
  recentSearches: string[];
  promoCode?: PromoCode;
  /** What a photo search found, waiting for the search screen to show it. */
  photoSearchQuery?: string;
  /** Set by the home screen's search button: the search screen then opens its field. */
  searchExpand: boolean;
  /** The store the checkout's pick-up option uses, chosen on the store locator. */
  pickUpStoreId?: string;
  /** False for a guest. A signed-in customer is always the demo customer of shopAccount. */
  signedIn: boolean;
  bagCount: number;
  subtotal: number;
};

/** What an order costs, in cents. */
export type Totals = {
  subtotal: number;
  discount: number;
  delivery: number;
  total: number;
};

/** The totals of the bag as it is now, for one way of delivering it. */
export function totals(
  shop: ShopSnapshot,
  option: DeliveryOption = 'standard',
): Totals {
  const subtotal = shop.subtotal;
  const discount = shop.promoCode?.discount(subtotal) ?? 0;
  let delivery = 0;
  if (option === 'standard') {
    delivery = subtotal - discount >= freeDeliveryFrom ? 0 : standardFee;
  } else if (option === 'express') {
    delivery = deliveryOption('express').price;
  }
  return {
    subtotal,
    discount,
    delivery,
    total: subtotal - discount + delivery,
  };
}

const months = [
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

/** A date as the shop writes it, such as "2 Nov 2026". */
export function shortDate(date: Date): string {
  return `${date.getDate()} ${months[date.getMonth()]} ${date.getFullYear()}`;
}

type Listener = () => void;

/**
 * The shop's state, in memory only, so every launch starts the same. The methods change it
 * at once and return what the caller needs, such as the id of a new bag row for Undo.
 */
export class ShopStore {
  private snapshot: ShopSnapshot;
  private listeners = new Set<Listener>();
  private nextLineId = 1;
  private ordersPlaced = 0;

  constructor() {
    this.snapshot = {
      bag: [],
      favorites: [],
      orders: [],
      recentSearches: ['linen dress', 'tote'],
      searchExpand: false,
      signedIn: false,
      bagCount: 0,
      subtotal: 0,
    };
    // The bag is not empty on the first visit: a signed-in customer left two things in it.
    this.addToBag(3, product(3).colors[0].name, 'M', 1);
    this.addToBag(19, product(19).colors[0].name, 'One size', 1);
  }

  subscribe = (listener: Listener) => {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
    };
  };

  getSnapshot = () => this.snapshot;

  private update(change: Partial<ShopSnapshot>) {
    const next = { ...this.snapshot, ...change };
    next.bagCount = next.bag.reduce((sum, line) => sum + line.quantity, 0);
    next.subtotal = next.bag.reduce((sum, line) => sum + lineTotal(line), 0);
    this.snapshot = next;
    this.listeners.forEach(listener => listener());
  }

  setSignedIn(signedIn: boolean) {
    this.update({ signedIn });
  }

  isFavorite(productNumber: number): boolean {
    return this.snapshot.favorites.includes(productNumber);
  }

  toggleFavorite(productNumber: number) {
    const favorites = this.snapshot.favorites;
    this.update({
      favorites: favorites.includes(productNumber)
        ? favorites.filter(number => number !== productNumber)
        : [...favorites, productNumber],
    });
  }

  /** Adds to the bag, joining a row with the same product, colour and size. Returns the row's id. */
  addToBag(
    productNumber: number,
    color: string,
    size: string,
    quantity: number,
  ): number {
    const bag = this.snapshot.bag;
    const same = bag.find(
      line =>
        line.productNumber === productNumber &&
        line.color === color &&
        line.size === size,
    );
    if (same) {
      this.update({
        bag: bag.map(line =>
          line.id === same.id
            ? {
                ...line,
                quantity: Math.min(line.quantity + quantity, maxQuantity),
              }
            : line,
        ),
      });
      return same.id;
    }
    const line: BagLine = {
      id: this.nextLineId,
      productNumber,
      color,
      size,
      quantity,
    };
    this.nextLineId += 1;
    this.update({ bag: [...bag, line] });
    return line.id;
  }

  /** Undoes addToBag: takes quantity off the row, and removes the row when nothing is left. */
  takeFromBag(lineId: number, quantity: number) {
    const bag = this.snapshot.bag;
    const line = bag.find(item => item.id === lineId);
    if (!line) {
      return;
    }
    const left = line.quantity - quantity;
    this.update({
      bag:
        left > 0
          ? bag.map(item =>
              item.id === lineId ? { ...item, quantity: left } : item,
            )
          : bag.filter(item => item.id !== lineId),
    });
  }

  setQuantity(lineId: number, quantity: number) {
    const clamped = Math.min(Math.max(quantity, 1), maxQuantity);
    this.update({
      bag: this.snapshot.bag.map(line =>
        line.id === lineId ? { ...line, quantity: clamped } : line,
      ),
    });
  }

  /** Removes a row and returns where it was, so the caller can offer Undo. */
  removeFromBag(lineId: number): { index: number; line: BagLine } | undefined {
    const bag = this.snapshot.bag;
    const index = bag.findIndex(line => line.id === lineId);
    if (index < 0) {
      return undefined;
    }
    const line = bag[index];
    this.update({ bag: bag.filter(item => item.id !== lineId) });
    return { index, line };
  }

  /** Puts a removed row back where it was. */
  restoreToBag(index: number, line: BagLine) {
    const bag = [...this.snapshot.bag];
    const restored = { ...line, id: this.nextLineId };
    this.nextLineId += 1;
    bag.splice(Math.min(Math.max(index, 0), bag.length), 0, restored);
    this.update({ bag });
  }

  setPromoCode(promoCode: PromoCode | undefined) {
    this.update({ promoCode });
  }

  recordSearch(query: string) {
    const clean = query.trim().toLowerCase();
    if (!clean) {
      return;
    }
    this.update({
      recentSearches: [
        clean,
        ...this.snapshot.recentSearches.filter(recent => recent !== clean),
      ].slice(0, maxRecentSearches),
    });
  }

  forgetSearch(query: string) {
    this.update({
      recentSearches: this.snapshot.recentSearches.filter(
        recent => recent !== query,
      ),
    });
  }

  setPhotoSearchQuery(photoSearchQuery: string | undefined) {
    this.update({ photoSearchQuery });
  }

  setSearchExpand(searchExpand: boolean) {
    this.update({ searchExpand });
  }

  setPickUpStore(pickUpStoreId: string | undefined) {
    this.update({ pickUpStoreId });
  }

  /** Turns the bag into an order with today's date, then empties the bag. */
  placeOrder(total: number): Order {
    this.ordersPlaced += 1;
    const order: Order = {
      number: `RR-${10500 + this.ordersPlaced}`,
      date: shortDate(new Date()),
      status: 'Processing',
      itemCount: this.snapshot.bagCount,
      total,
    };
    Recording.addCustomEvent('order-placed', {
      order: order.number,
      items: order.itemCount,
      total,
    });
    this.update({
      // A guest's order is not kept in the account's order list.
      orders: this.snapshot.signedIn
        ? [order, ...this.snapshot.orders]
        : this.snapshot.orders,
      lastOrder: order,
      bag: [],
      promoCode: undefined,
    });
    return order;
  }
}

const ShopContext = createContext<ShopStore | null>(null);

export function ShopProvider({
  store,
  children,
}: {
  store: ShopStore;
  children: React.ReactNode;
}) {
  return <ShopContext.Provider value={store}>{children}</ShopContext.Provider>;
}

/** The shop's store, for its methods. */
export function useShopStore(): ShopStore {
  const store = useContext(ShopContext);
  if (!store) {
    throw new Error('useShopStore is used outside ShopProvider');
  }
  return store;
}

/** The shop's state, kept up to date in a component. */
export function useShop(): ShopSnapshot {
  const store = useShopStore();
  return useSyncExternalStore(store.subscribe, store.getSnapshot);
}
