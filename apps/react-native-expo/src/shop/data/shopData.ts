import { demoImage, productImage } from '../../data/demoImages';

// All shop data: fixed and fake, so every run shows the same content. Brand and product names
// are invented. Photos come from src/data/demoImages.ts. The values are those of apps/android
// and apps/ios (ShopData there), so the three apps show the same shop.

export type ShopCategory = {
  id: string;
  name: string;
  /** Image slot for the category chip, such as "category-01". */
  imageSlot: string;
};

export type ProductColor = {
  name: string;
  /** The swatch, as #RRGGBB. */
  hex: string;
};

export type Product = {
  /** 1 to 24. Also picks the product's photos: product-001-a and so on. */
  number: number;
  name: string;
  brand: string;
  categoryId: string;
  /** Price in cents, to avoid floating-point money. */
  price: number;
  /** The price before a sale, in cents, when the product is on sale. */
  oldPrice?: number;
  rating: number;
  reviewCount: number;
  isNew: boolean;
  colors: ProductColor[];
  sizes: string[];
  description: string;
};

export type Review = {
  author: string;
  avatarSlot: string;
  rating: number;
  date: string;
  title: string;
  body: string;
};

/** Formats cents as a price, such as "$129.00". */
export function formatPrice(cents: number): string {
  return `$${Math.floor(cents / 100)}.${String(cents % 100).padStart(2, '0')}`;
}

export function onSale(item: Product): boolean {
  return item.oldPrice !== undefined;
}

/** The three photo angles of a product, as URLs. */
export function productPhotos(item: Product): string[] {
  return (['a', 'b', 'c'] as const).map(
    angle => productImage(item.number, angle) ?? '',
  );
}

/** The URL of an image slot that the shop knows exists. */
export function shopImage(slot: string): string {
  return demoImage(slot) ?? '';
}

export const categories: ShopCategory[] = [
  { id: 'dresses', name: 'Dresses', imageSlot: 'category-01' },
  { id: 'shirts', name: 'Shirts', imageSlot: 'category-02' },
  { id: 'shoes', name: 'Shoes', imageSlot: 'category-03' },
  { id: 'bags', name: 'Bags', imageSlot: 'category-04' },
  { id: 'sunglasses', name: 'Sunglasses', imageSlot: 'category-05' },
  { id: 'jewellery', name: 'Jewellery', imageSlot: 'category-06' },
];

const clothingSizes = ['XS', 'S', 'M', 'L', 'XL'];
const shoeSizes = ['36', '37', '38', '39', '40', '41'];
const oneSize = ['One size'];

const ink: ProductColor = { name: 'Ink', hex: '#1B1B1B' };
const chalk: ProductColor = { name: 'Chalk', hex: '#F1EEE8' };
const sand: ProductColor = { name: 'Sand', hex: '#D9C7A7' };

export const products: Product[] = [
  {
    number: 1,
    name: 'Polka Bloom Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 8900,
    rating: 4.6,
    reviewCount: 128,
    isNew: true,
    colors: [{ name: 'Cornflower', hex: '#8FA6E0' }, chalk],
    sizes: clothingSizes,
    description:
      'A full-skirted day dress in crisp cotton poplin, printed with oversized dots. Cap sleeves, a fitted bodice and an invisible zip at the back. Lined to the hem.',
  },
  {
    number: 2,
    name: 'Palm Shadow Maxi Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 11900,
    rating: 4.4,
    reviewCount: 76,
    isNew: false,
    colors: [{ name: 'Monochrome', hex: '#3A3A3A' }, sand],
    sizes: clothingSizes,
    description:
      'An off-shoulder maxi in a fluid viscose crepe with a tonal palm print. Elasticated neckline, tie waist and a split at the side for an easy stride.',
  },
  {
    number: 3,
    name: 'Linen Button Midi',
    brand: 'Oakmere',
    categoryId: 'dresses',
    price: 9900,
    oldPrice: 13900,
    rating: 4.7,
    reviewCount: 212,
    isNew: false,
    colors: [{ name: 'Oat', hex: '#CFC8B4' }, ink],
    sizes: clothingSizes,
    description:
      'A sleeveless midi in washed linen, buttoned from neck to hem. Patch pockets, a self-tie belt and a relaxed shape that softens with every wash.',
  },
  {
    number: 4,
    name: 'Sage Tiered Mini',
    brand: 'Larkline',
    categoryId: 'dresses',
    price: 7900,
    rating: 4.3,
    reviewCount: 54,
    isNew: true,
    colors: [
      { name: 'Sage', hex: '#8DB3A6' },
      { name: 'Blush', hex: '#E8C4C0' },
    ],
    sizes: clothingSizes,
    description:
      'A strapless mini with two soft tiers and a wrap tie at the waist. Boned bodice, silicone grip at the neckline and a full cotton lining.',
  },
  {
    number: 5,
    name: 'Check Bow Dress',
    brand: 'Larkline',
    categoryId: 'dresses',
    price: 8400,
    rating: 4.5,
    reviewCount: 63,
    isNew: false,
    colors: [{ name: 'Grey check', hex: '#9A9A9A' }, ink],
    sizes: clothingSizes,
    description:
      'A sleeveless fit-and-flare dress in brushed check with a black satin bow. Pleated skirt, round neck and a concealed side zip.',
  },
  {
    number: 6,
    name: 'Night Garden Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 24900,
    rating: 4.9,
    reviewCount: 41,
    isNew: true,
    colors: [{ name: 'Midnight floral', hex: '#1E2333' }],
    sizes: clothingSizes,
    description:
      'A floor-length off-shoulder gown in printed duchess satin. Structured bodice, deep hem and a hidden pocket in each side seam.',
  },
  {
    number: 7,
    name: 'Scarlet Corset Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 21900,
    oldPrice: 27900,
    rating: 4.6,
    reviewCount: 37,
    isNew: false,
    colors: [{ name: 'Scarlet', hex: '#C4161C' }],
    sizes: clothingSizes,
    description:
      'A corset bodice in glazed faux leather over a full skirt of soft jersey. Lace-up back for an adjustable fit.',
  },
  {
    number: 8,
    name: 'Noir Corset Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 21900,
    rating: 4.8,
    reviewCount: 52,
    isNew: false,
    colors: [ink],
    sizes: clothingSizes,
    description:
      'The corset gown in black: glazed bodice, fluid skirt and a lace-up back.',
  },
  {
    number: 9,
    name: 'Pin Dot Prom Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 10900,
    rating: 4.2,
    reviewCount: 29,
    isNew: false,
    colors: [chalk, { name: 'Rose', hex: '#E5B7BE' }],
    sizes: clothingSizes,
    description:
      'A strapless prom dress in dotted organza over a tulle underskirt, with a bow at the hip.',
  },
  {
    number: 10,
    name: 'Gingham Oxford Shirt',
    brand: 'Tesselmark',
    categoryId: 'shirts',
    price: 6900,
    rating: 4.5,
    reviewCount: 301,
    isNew: false,
    colors: [{ name: 'Sky check', hex: '#7E9CCB' }, chalk],
    sizes: clothingSizes,
    description:
      'A button-down shirt in soft oxford cotton with a small blue check. Chest pocket, curved hem and mother-of-pearl buttons.',
  },
  {
    number: 11,
    name: 'Buffalo Check Overshirt',
    brand: 'Brunnow',
    categoryId: 'shirts',
    price: 7900,
    oldPrice: 9900,
    rating: 4.6,
    reviewCount: 188,
    isNew: false,
    colors: [{ name: 'Red check', hex: '#B3202A' }, ink],
    sizes: clothingSizes,
    description:
      'A heavyweight brushed flannel overshirt in a bold buffalo check. Wear it buttoned or open over a tee.',
  },
  {
    number: 12,
    name: 'Hibiscus Camp Shirt',
    brand: 'Tesselmark',
    categoryId: 'shirts',
    price: 5900,
    rating: 4.4,
    reviewCount: 97,
    isNew: true,
    colors: [{ name: 'Lagoon', hex: '#2F5FA6' }, sand],
    sizes: clothingSizes,
    description:
      'A short-sleeved camp-collar shirt in airy viscose with a hibiscus print. Straight hem, made to be worn untucked.',
  },
  {
    number: 13,
    name: 'Moss Plaid Shirt',
    brand: 'Brunnow',
    categoryId: 'shirts',
    price: 6900,
    rating: 4.3,
    reviewCount: 84,
    isNew: false,
    colors: [{ name: 'Moss', hex: '#5E7A6A' }],
    sizes: clothingSizes,
    description:
      'A long-sleeved shirt in a muted green plaid, cut from midweight cotton twill.',
  },
  {
    number: 14,
    name: 'Cherry Patent Pumps',
    brand: 'Oakmere',
    categoryId: 'shoes',
    price: 12900,
    rating: 4.5,
    reviewCount: 143,
    isNew: true,
    colors: [{ name: 'Cherry', hex: '#E0383E' }, ink],
    sizes: shoeSizes,
    description:
      'Pointed pumps in high-shine patent leather on a 9 cm stiletto heel. Cushioned insole and a leather lining.',
  },
  {
    number: 15,
    name: 'Cobalt Tote',
    brand: 'Larkline',
    categoryId: 'bags',
    price: 15900,
    rating: 4.7,
    reviewCount: 66,
    isNew: false,
    colors: [{ name: 'Cobalt', hex: '#233A8B' }, ink],
    sizes: oneSize,
    description:
      'A structured tote in smooth leather with twin handles and a magnetic closure. Fits a 13-inch laptop.',
  },
  {
    number: 16,
    name: 'Cloud Drawstring Backpack',
    brand: 'Brunnow',
    categoryId: 'bags',
    price: 8900,
    oldPrice: 11900,
    rating: 4.4,
    reviewCount: 109,
    isNew: false,
    colors: [chalk, sand],
    sizes: oneSize,
    description:
      'A soft faux-leather backpack with a drawstring top, a flap closure and adjustable straps.',
  },
  {
    number: 17,
    name: 'City Satchel',
    brand: 'Quillon',
    categoryId: 'bags',
    price: 18900,
    rating: 4.8,
    reviewCount: 58,
    isNew: false,
    colors: [ink],
    sizes: oneSize,
    description:
      'A compact satchel with a belted front, gold-tone hardware and a detachable strap.',
  },
  {
    number: 18,
    name: 'Browline Sunglasses',
    brand: 'Tesselmark',
    categoryId: 'sunglasses',
    price: 4900,
    rating: 4.3,
    reviewCount: 211,
    isNew: false,
    colors: [{ name: 'Tortoise', hex: '#6B3E26' }],
    sizes: oneSize,
    description:
      'Half-rim sunglasses with a tortoiseshell brow and green lenses. UV400 protection.',
  },
  {
    number: 19,
    name: 'Gradient Aviators',
    brand: 'Tesselmark',
    categoryId: 'sunglasses',
    price: 5900,
    rating: 4.6,
    reviewCount: 174,
    isNew: true,
    colors: [{ name: 'Gold and blue', hex: '#6C8FB8' }],
    sizes: oneSize,
    description:
      'Classic aviators with a thin gold frame and blue gradient lenses.',
  },
  {
    number: 20,
    name: 'Mint Pilot Sunglasses',
    brand: 'Larkline',
    categoryId: 'sunglasses',
    price: 4400,
    oldPrice: 5900,
    rating: 4.1,
    reviewCount: 48,
    isNew: false,
    colors: [{ name: 'Mint', hex: '#7CC9A8' }],
    sizes: oneSize,
    description:
      'Light pilot frames with mint-tinted lenses and a double bridge.',
  },
  {
    number: 21,
    name: 'Ice Shield Sunglasses',
    brand: 'Velloro',
    categoryId: 'sunglasses',
    price: 6400,
    rating: 4.0,
    reviewCount: 22,
    isNew: false,
    colors: [{ name: 'Clear', hex: '#E6EBEE' }],
    sizes: oneSize,
    description:
      'Oversized square shields in a clear frame with silver studs at the temples.',
  },
  {
    number: 22,
    name: 'Emerald Drop Earrings',
    brand: 'Quillon',
    categoryId: 'jewellery',
    price: 7400,
    rating: 4.7,
    reviewCount: 35,
    isNew: false,
    colors: [{ name: 'Emerald', hex: '#1F6B4A' }],
    sizes: oneSize,
    description:
      'Faceted glass drops on gold-plated hoops. Hypoallergenic posts.',
  },
  {
    number: 23,
    name: 'Checkerboard Hoop Earrings',
    brand: 'Velloro',
    categoryId: 'jewellery',
    price: 3400,
    rating: 4.5,
    reviewCount: 61,
    isNew: true,
    colors: [{ name: 'Mint and cream', hex: '#7DBE9B' }],
    sizes: oneSize,
    description:
      'Statement hoops in lightweight resin with a hand-painted checkerboard.',
  },
  {
    number: 24,
    name: 'Monstera Leaf Earrings',
    brand: 'Larkline',
    categoryId: 'jewellery',
    price: 3900,
    oldPrice: 4900,
    rating: 4.4,
    reviewCount: 44,
    isNew: false,
    colors: [{ name: 'Ochre', hex: '#D9A441' }],
    sizes: oneSize,
    description:
      'Leaf-shaped drops in brushed ochre acrylic on gold-tone studs.',
  },
];

/** The same four reviews appear on every product. The reviewers are invented. */
export const reviews: Review[] = [
  {
    author: 'Amara L.',
    avatarSlot: 'review-01',
    rating: 5,
    date: '2 Nov 2026',
    title: 'Better than the photos',
    body: 'The fabric feels expensive and the fit is spot on. I took my usual size.',
  },
  {
    author: 'Theo M.',
    avatarSlot: 'review-02',
    rating: 4,
    date: '18 Oct 2026',
    title: 'Great, runs a little long',
    body: 'Love the colour. I am on the short side, so I had it taken up a couple of centimetres.',
  },
  {
    author: 'Noor H.',
    avatarSlot: 'review-03',
    rating: 5,
    date: '3 Oct 2026',
    title: 'Bought a second one',
    body: 'Wore it to a wedding and got asked where it was from all evening.',
  },
  {
    author: 'Kit O.',
    avatarSlot: 'review-04',
    rating: 4,
    date: '21 Sep 2026',
    title: 'Lovely, delivery was slow',
    body: 'Took nine days to arrive, but it was worth the wait. Packaging was plastic-free.',
  },
];

/** The product with this number; product 1 for a number that does not exist. */
export function product(number: number): Product {
  return products.find(item => item.number === number) ?? products[0];
}

/** The category with this id, if there is one. */
export function category(id: string | undefined): ShopCategory | undefined {
  return categories.find(item => item.id === id);
}

/** The order the home grid uses: new products first, then the rest, each in list order. */
export const featured: Product[] = [
  ...products.filter(item => item.isNew),
  ...products.filter(item => !item.isNew),
];
