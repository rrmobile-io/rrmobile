import {
  categories,
  category,
  onSale,
  Product,
  ProductColor,
  products,
} from './shopData';

/** A family of colours a search can be narrowed to. Each product colour falls in one of them. */
export type ColorGroup =
  | 'black'
  | 'white'
  | 'neutral'
  | 'red'
  | 'pink'
  | 'yellow'
  | 'green'
  | 'blue';

export const colorGroups: {
  id: ColorGroup;
  label: string;
  hex: string;
  /** True when a tick on the swatch must be dark to be seen. */
  needsDarkCheck: boolean;
}[] = [
  { id: 'black', label: 'Black', hex: '#1B1B1B', needsDarkCheck: false },
  { id: 'white', label: 'White', hex: '#F4F1EA', needsDarkCheck: true },
  { id: 'neutral', label: 'Neutral', hex: '#C9B79C', needsDarkCheck: true },
  { id: 'red', label: 'Red', hex: '#C0392B', needsDarkCheck: false },
  { id: 'pink', label: 'Pink', hex: '#E8A0B4', needsDarkCheck: true },
  { id: 'yellow', label: 'Yellow', hex: '#E2B33C', needsDarkCheck: true },
  { id: 'green', label: 'Green', hex: '#4F8A5B', needsDarkCheck: false },
  { id: 'blue', label: 'Blue', hex: '#3D6FB6', needsDarkCheck: false },
];

/** Hue in degrees, saturation and brightness from 0 to 1, as UIColor gives them. */
function hsb(hex: string): [number, number, number] {
  const channel = (at: number) => parseInt(hex.slice(at, at + 2), 16) / 255;
  const r = channel(1);
  const g = channel(3);
  const b = channel(5);
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const delta = max - min;
  let hue = 0;
  if (delta > 0) {
    if (max === r) {
      hue = ((g - b) / delta) % 6;
    } else if (max === g) {
      hue = (b - r) / delta + 2;
    } else {
      hue = (r - g) / delta + 4;
    }
    hue *= 60;
    if (hue < 0) {
      hue += 360;
    }
  }
  return [hue, max === 0 ? 0 : delta / max, max];
}

/** The group of a colour, from its hue, saturation and brightness. */
export function colorGroupOf(color: ProductColor): ColorGroup {
  const [degrees, saturation, brightness] = hsb(color.hex);
  if (brightness < 0.25) {
    return 'black';
  }
  if (saturation < 0.12 && brightness > 0.85) {
    return 'white';
  }
  if (saturation < 0.3) {
    return 'neutral';
  }
  if (degrees < 15 || degrees >= 345) {
    return 'red';
  }
  if (degrees >= 290) {
    return 'pink';
  }
  if (degrees < 70) {
    return 'yellow';
  }
  if (degrees < 170) {
    return 'green';
  }
  return 'blue';
}

export const priceFloor = 0;
export const priceCeiling = 300;

/** What the filter sheet sets. Prices are in whole dollars. */
export type SearchFilters = {
  minPrice: number;
  maxPrice: number;
  sizes: string[];
  colors: ColorGroup[];
  onSaleOnly: boolean;
  newOnly: boolean;
};

export const noFilters: SearchFilters = {
  minPrice: priceFloor,
  maxPrice: priceCeiling,
  sizes: [],
  colors: [],
  onSaleOnly: false,
  newOnly: false,
};

export function priceIsSet(filters: SearchFilters): boolean {
  return filters.minPrice !== priceFloor || filters.maxPrice !== priceCeiling;
}

/** How many kinds of filter are on. The sizes count as one, however many are picked. */
export function activeCount(filters: SearchFilters): number {
  return [
    priceIsSet(filters),
    filters.sizes.length > 0,
    filters.colors.length > 0,
    filters.onSaleOnly,
    filters.newOnly,
  ].filter(Boolean).length;
}

export function priceLabel(filters: SearchFilters): string {
  return `$${filters.minPrice} to $${filters.maxPrice}`;
}

export function matchesFilters(filters: SearchFilters, item: Product): boolean {
  const dollars = Math.floor(item.price / 100);
  return (
    dollars >= filters.minPrice &&
    dollars <= filters.maxPrice &&
    (filters.sizes.length === 0 ||
      item.sizes.some(size => filters.sizes.includes(size))) &&
    (filters.colors.length === 0 ||
      item.colors.some(color =>
        filters.colors.includes(colorGroupOf(color)),
      )) &&
    (!filters.onSaleOnly || onSale(item)) &&
    (!filters.newOnly || item.isNew)
  );
}

/**
 * True when every word of the query is somewhere in the product's texts.
 * A plural finds its singular: "dresses" finds "dress".
 */
export function matchesQuery(item: Product, query: string): boolean {
  const words = query.toLowerCase().split(' ').filter(Boolean);
  if (words.length === 0) {
    return true;
  }
  const text = [
    item.name,
    item.brand,
    category(item.categoryId)?.name ?? '',
    item.description,
    item.colors.map(color => color.name).join(', '),
  ]
    .join(' ')
    .toLowerCase();
  return words.every(word => text.includes(word.replace(/s+$/, '')));
}

/** Up to eight categories, brands and product names that contain what was typed. */
export function suggestionsFor(typed: string): string[] {
  const needle = typed.trim().toLowerCase();
  if (!needle) {
    return [];
  }
  const brands = [...new Set(products.map(item => item.brand))];
  const candidates = [
    ...categories.map(item => item.name),
    ...brands,
    ...products.map(item => item.name),
  ];
  const found: string[] = [];
  for (const candidate of candidates) {
    if (
      candidate.toLowerCase().includes(needle) &&
      !found.includes(candidate)
    ) {
      found.push(candidate);
    }
  }
  return found.slice(0, 8);
}

/** Every size in the shop, in the order the products first use them. */
export const allSizes: string[] = [
  ...new Set(products.flatMap(item => item.sizes)),
];
