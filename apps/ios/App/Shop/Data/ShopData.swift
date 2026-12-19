import SwiftUI

// All shop data: fixed and fake, so every run shows the same content. Brand and product
// names are invented. Photos come from `DemoImages`. The values are those of the Android app.

nonisolated struct ShopCategory: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    /// Image slot for the category chip, such as "category-01".
    let imageSlot: String
}

nonisolated struct ProductColor: Hashable, Sendable {
    let name: String
    /// The swatch, as 0xRRGGBB.
    let hex: UInt32

    var swatch: Color { Color(hex: hex) }
}

nonisolated struct Product: Identifiable, Hashable, Sendable {
    /// 1 to 24. Also picks the product's photos: product-001-a and so on.
    let number: Int
    let name: String
    let brand: String
    let categoryId: String
    /// Price in cents, to avoid floating-point money.
    let price: Int
    /// The price before a sale, in cents, or nil when the product is not on sale.
    var oldPrice: Int?
    let rating: Double
    let reviewCount: Int
    var isNew = false
    let colors: [ProductColor]
    let sizes: [String]
    let description: String

    var id: Int { number }
    var onSale: Bool { oldPrice != nil }

    /// The three photo angles, as URLs.
    var photos: [URL] { ["a", "b", "c"].map { DemoImages.product(number, angle: $0) } }
}

nonisolated struct Review: Identifiable, Hashable, Sendable {
    let author: String
    let avatarSlot: String
    let rating: Int
    let date: String
    let title: String
    let body: String

    var id: String { author }
}

/// Formats cents as a price, such as "$129.00".
nonisolated func formatPrice(_ cents: Int) -> String {
    "$" + String(cents / 100) + "." + String(format: "%02d", cents % 100)
}

nonisolated enum ShopData {
    static let categories: [ShopCategory] = [
        ShopCategory(id: "dresses", name: "Dresses", imageSlot: "category-01"),
        ShopCategory(id: "shirts", name: "Shirts", imageSlot: "category-02"),
        ShopCategory(id: "shoes", name: "Shoes", imageSlot: "category-03"),
        ShopCategory(id: "bags", name: "Bags", imageSlot: "category-04"),
        ShopCategory(id: "sunglasses", name: "Sunglasses", imageSlot: "category-05"),
        ShopCategory(id: "jewellery", name: "Jewellery", imageSlot: "category-06"),
    ]

    private static let clothingSizes = ["XS", "S", "M", "L", "XL"]
    private static let shoeSizes = ["36", "37", "38", "39", "40", "41"]
    private static let oneSize = ["One size"]

    private static let ink = ProductColor(name: "Ink", hex: 0x1B1B1B)
    private static let chalk = ProductColor(name: "Chalk", hex: 0xF1EEE8)
    private static let sand = ProductColor(name: "Sand", hex: 0xD9C7A7)

    static let products: [Product] = [
        Product(
            number: 1, name: "Polka Bloom Dress", brand: "Velloro", categoryId: "dresses",
            price: 8900, rating: 4.6, reviewCount: 128, isNew: true,
            colors: [ProductColor(name: "Cornflower", hex: 0x8FA6E0), chalk],
            sizes: clothingSizes,
            description: "A full-skirted day dress in crisp cotton poplin, printed with oversized dots. Cap sleeves, a fitted bodice and an invisible zip at the back. Lined to the hem."
        ),
        Product(
            number: 2, name: "Palm Shadow Maxi Dress", brand: "Velloro", categoryId: "dresses",
            price: 11900, rating: 4.4, reviewCount: 76,
            colors: [ProductColor(name: "Monochrome", hex: 0x3A3A3A), sand],
            sizes: clothingSizes,
            description: "An off-shoulder maxi in a fluid viscose crepe with a tonal palm print. Elasticated neckline, tie waist and a split at the side for an easy stride."
        ),
        Product(
            number: 3, name: "Linen Button Midi", brand: "Oakmere", categoryId: "dresses",
            price: 9900, oldPrice: 13900, rating: 4.7, reviewCount: 212,
            colors: [ProductColor(name: "Oat", hex: 0xCFC8B4), ink],
            sizes: clothingSizes,
            description: "A sleeveless midi in washed linen, buttoned from neck to hem. Patch pockets, a self-tie belt and a relaxed shape that softens with every wash."
        ),
        Product(
            number: 4, name: "Sage Tiered Mini", brand: "Larkline", categoryId: "dresses",
            price: 7900, rating: 4.3, reviewCount: 54, isNew: true,
            colors: [ProductColor(name: "Sage", hex: 0x8DB3A6), ProductColor(name: "Blush", hex: 0xE8C4C0)],
            sizes: clothingSizes,
            description: "A strapless mini with two soft tiers and a wrap tie at the waist. Boned bodice, silicone grip at the neckline and a full cotton lining."
        ),
        Product(
            number: 5, name: "Check Bow Dress", brand: "Larkline", categoryId: "dresses",
            price: 8400, rating: 4.5, reviewCount: 63,
            colors: [ProductColor(name: "Grey check", hex: 0x9A9A9A), ink],
            sizes: clothingSizes,
            description: "A sleeveless fit-and-flare dress in brushed check with a black satin bow. Pleated skirt, round neck and a concealed side zip."
        ),
        Product(
            number: 6, name: "Night Garden Gown", brand: "Quillon", categoryId: "dresses",
            price: 24900, rating: 4.9, reviewCount: 41, isNew: true,
            colors: [ProductColor(name: "Midnight floral", hex: 0x1E2333)],
            sizes: clothingSizes,
            description: "A floor-length off-shoulder gown in printed duchess satin. Structured bodice, deep hem and a hidden pocket in each side seam."
        ),
        Product(
            number: 7, name: "Scarlet Corset Gown", brand: "Quillon", categoryId: "dresses",
            price: 21900, oldPrice: 27900, rating: 4.6, reviewCount: 37,
            colors: [ProductColor(name: "Scarlet", hex: 0xC4161C)],
            sizes: clothingSizes,
            description: "A corset bodice in glazed faux leather over a full skirt of soft jersey. Lace-up back for an adjustable fit."
        ),
        Product(
            number: 8, name: "Noir Corset Gown", brand: "Quillon", categoryId: "dresses",
            price: 21900, rating: 4.8, reviewCount: 52,
            colors: [ink],
            sizes: clothingSizes,
            description: "The corset gown in black: glazed bodice, fluid skirt and a lace-up back."
        ),
        Product(
            number: 9, name: "Pin Dot Prom Dress", brand: "Velloro", categoryId: "dresses",
            price: 10900, rating: 4.2, reviewCount: 29,
            colors: [chalk, ProductColor(name: "Rose", hex: 0xE5B7BE)],
            sizes: clothingSizes,
            description: "A strapless prom dress in dotted organza over a tulle underskirt, with a bow at the hip."
        ),
        Product(
            number: 10, name: "Gingham Oxford Shirt", brand: "Tesselmark", categoryId: "shirts",
            price: 6900, rating: 4.5, reviewCount: 301,
            colors: [ProductColor(name: "Sky check", hex: 0x7E9CCB), chalk],
            sizes: clothingSizes,
            description: "A button-down shirt in soft oxford cotton with a small blue check. Chest pocket, curved hem and mother-of-pearl buttons."
        ),
        Product(
            number: 11, name: "Buffalo Check Overshirt", brand: "Brunnow", categoryId: "shirts",
            price: 7900, oldPrice: 9900, rating: 4.6, reviewCount: 188,
            colors: [ProductColor(name: "Red check", hex: 0xB3202A), ink],
            sizes: clothingSizes,
            description: "A heavyweight brushed flannel overshirt in a bold buffalo check. Wear it buttoned or open over a tee."
        ),
        Product(
            number: 12, name: "Hibiscus Camp Shirt", brand: "Tesselmark", categoryId: "shirts",
            price: 5900, rating: 4.4, reviewCount: 97, isNew: true,
            colors: [ProductColor(name: "Lagoon", hex: 0x2F5FA6), sand],
            sizes: clothingSizes,
            description: "A short-sleeved camp-collar shirt in airy viscose with a hibiscus print. Straight hem, made to be worn untucked."
        ),
        Product(
            number: 13, name: "Moss Plaid Shirt", brand: "Brunnow", categoryId: "shirts",
            price: 6900, rating: 4.3, reviewCount: 84,
            colors: [ProductColor(name: "Moss", hex: 0x5E7A6A)],
            sizes: clothingSizes,
            description: "A long-sleeved shirt in a muted green plaid, cut from midweight cotton twill."
        ),
        Product(
            number: 14, name: "Cherry Patent Pumps", brand: "Oakmere", categoryId: "shoes",
            price: 12900, rating: 4.5, reviewCount: 143, isNew: true,
            colors: [ProductColor(name: "Cherry", hex: 0xE0383E), ink],
            sizes: shoeSizes,
            description: "Pointed pumps in high-shine patent leather on a 9 cm stiletto heel. Cushioned insole and a leather lining."
        ),
        Product(
            number: 15, name: "Cobalt Tote", brand: "Larkline", categoryId: "bags",
            price: 15900, rating: 4.7, reviewCount: 66,
            colors: [ProductColor(name: "Cobalt", hex: 0x233A8B), ink],
            sizes: oneSize,
            description: "A structured tote in smooth leather with twin handles and a magnetic closure. Fits a 13-inch laptop."
        ),
        Product(
            number: 16, name: "Cloud Drawstring Backpack", brand: "Brunnow", categoryId: "bags",
            price: 8900, oldPrice: 11900, rating: 4.4, reviewCount: 109,
            colors: [chalk, sand],
            sizes: oneSize,
            description: "A soft faux-leather backpack with a drawstring top, a flap closure and adjustable straps."
        ),
        Product(
            number: 17, name: "City Satchel", brand: "Quillon", categoryId: "bags",
            price: 18900, rating: 4.8, reviewCount: 58,
            colors: [ink],
            sizes: oneSize,
            description: "A compact satchel with a belted front, gold-tone hardware and a detachable strap."
        ),
        Product(
            number: 18, name: "Browline Sunglasses", brand: "Tesselmark", categoryId: "sunglasses",
            price: 4900, rating: 4.3, reviewCount: 211,
            colors: [ProductColor(name: "Tortoise", hex: 0x6B3E26)],
            sizes: oneSize,
            description: "Half-rim sunglasses with a tortoiseshell brow and green lenses. UV400 protection."
        ),
        Product(
            number: 19, name: "Gradient Aviators", brand: "Tesselmark", categoryId: "sunglasses",
            price: 5900, rating: 4.6, reviewCount: 174, isNew: true,
            colors: [ProductColor(name: "Gold and blue", hex: 0x6C8FB8)],
            sizes: oneSize,
            description: "Classic aviators with a thin gold frame and blue gradient lenses."
        ),
        Product(
            number: 20, name: "Mint Pilot Sunglasses", brand: "Larkline", categoryId: "sunglasses",
            price: 4400, oldPrice: 5900, rating: 4.1, reviewCount: 48,
            colors: [ProductColor(name: "Mint", hex: 0x7CC9A8)],
            sizes: oneSize,
            description: "Light pilot frames with mint-tinted lenses and a double bridge."
        ),
        Product(
            number: 21, name: "Ice Shield Sunglasses", brand: "Velloro", categoryId: "sunglasses",
            price: 6400, rating: 4.0, reviewCount: 22,
            colors: [ProductColor(name: "Clear", hex: 0xE6EBEE)],
            sizes: oneSize,
            description: "Oversized square shields in a clear frame with silver studs at the temples."
        ),
        Product(
            number: 22, name: "Emerald Drop Earrings", brand: "Quillon", categoryId: "jewellery",
            price: 7400, rating: 4.7, reviewCount: 35,
            colors: [ProductColor(name: "Emerald", hex: 0x1F6B4A)],
            sizes: oneSize,
            description: "Faceted glass drops on gold-plated hoops. Hypoallergenic posts."
        ),
        Product(
            number: 23, name: "Checkerboard Hoop Earrings", brand: "Velloro", categoryId: "jewellery",
            price: 3400, rating: 4.5, reviewCount: 61, isNew: true,
            colors: [ProductColor(name: "Mint and cream", hex: 0x7DBE9B)],
            sizes: oneSize,
            description: "Statement hoops in lightweight resin with a hand-painted checkerboard."
        ),
        Product(
            number: 24, name: "Monstera Leaf Earrings", brand: "Larkline", categoryId: "jewellery",
            price: 3900, oldPrice: 4900, rating: 4.4, reviewCount: 44,
            colors: [ProductColor(name: "Ochre", hex: 0xD9A441)],
            sizes: oneSize,
            description: "Leaf-shaped drops in brushed ochre acrylic on gold-tone studs."
        ),
    ]

    /// The same four reviews appear on every product. The reviewers are invented.
    static let reviews: [Review] = [
        Review(
            author: "Amara L.", avatarSlot: "review-01", rating: 5, date: "2 Nov 2026",
            title: "Better than the photos",
            body: "The fabric feels expensive and the fit is spot on. I took my usual size."
        ),
        Review(
            author: "Theo M.", avatarSlot: "review-02", rating: 4, date: "18 Oct 2026",
            title: "Great, runs a little long",
            body: "Love the colour. I am on the short side, so I had it taken up a couple of centimetres."
        ),
        Review(
            author: "Noor H.", avatarSlot: "review-03", rating: 5, date: "3 Oct 2026",
            title: "Bought a second one",
            body: "Wore it to a wedding and got asked where it was from all evening."
        ),
        Review(
            author: "Kit O.", avatarSlot: "review-04", rating: 4, date: "21 Sep 2026",
            title: "Lovely, delivery was slow",
            body: "Took nine days to arrive, but it was worth the wait. Packaging was plastic-free."
        ),
    ]

    static func product(_ number: Int) -> Product {
        guard let product = products.first(where: { $0.number == number }) else {
            fatalError("No product number \(number)")
        }
        return product
    }

    static func category(_ id: String) -> ShopCategory {
        guard let category = categories.first(where: { $0.id == id }) else {
            fatalError("No category named \(id)")
        }
        return category
    }

    /// The order the home grid uses: new products first, then the rest, each in list order.
    static let featured: [Product] = products.filter(\.isNew) + products.filter { !$0.isNew }
}
