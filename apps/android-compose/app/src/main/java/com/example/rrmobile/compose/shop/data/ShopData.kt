package com.example.rrmobile.compose.shop.data

import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color

/**
 * All shop data: fixed and fake, so every run shows the same content (app plan, "Fake data rules").
 * Brand and product names are invented. Photos come from [DemoImages].
 */

@Immutable
data class Category(
    val id: String,
    val name: String,
    /** Image slot for the category chip, such as "category-01". */
    val imageSlot: String,
)

@Immutable
data class ProductColor(val name: String, val swatch: Color)

@Immutable
data class Product(
    /** 1 to 24. Also picks the product's photos: product-001-a and so on. */
    val number: Int,
    val name: String,
    val brand: String,
    val categoryId: String,
    /** Price in cents, to avoid floating-point money. */
    val price: Int,
    /** The price before a sale, in cents, or null when the product is not on sale. */
    val oldPrice: Int? = null,
    val rating: Float,
    val reviewCount: Int,
    val isNew: Boolean = false,
    val colors: List<ProductColor>,
    val sizes: List<String>,
    val description: String,
) {
    val onSale: Boolean get() = oldPrice != null

    /** The three photo angles, as URLs. */
    val photos: List<String> get() = listOf('a', 'b', 'c').map { DemoImages.product(number, it) }
}

@Immutable
data class Review(
    val author: String,
    val avatarSlot: String,
    val rating: Int,
    val date: String,
    val title: String,
    val body: String,
)

/** Formats cents as a price, such as "$129.00". */
fun formatPrice(cents: Int): String = "$" + (cents / 100) + "." + (cents % 100).toString().padStart(2, '0')

object ShopData {

    val categories: List<Category> = listOf(
        Category(id = "dresses", name = "Dresses", imageSlot = "category-01"),
        Category(id = "shirts", name = "Shirts", imageSlot = "category-02"),
        Category(id = "shoes", name = "Shoes", imageSlot = "category-03"),
        Category(id = "bags", name = "Bags", imageSlot = "category-04"),
        Category(id = "sunglasses", name = "Sunglasses", imageSlot = "category-05"),
        Category(id = "jewellery", name = "Jewellery", imageSlot = "category-06"),
    )

    private val clothingSizes = listOf("XS", "S", "M", "L", "XL")
    private val shoeSizes = listOf("36", "37", "38", "39", "40", "41")
    private val oneSize = listOf("One size")

    private val ink = ProductColor("Ink", Color(0xFF1B1B1B))
    private val chalk = ProductColor("Chalk", Color(0xFFF1EEE8))
    private val sand = ProductColor("Sand", Color(0xFFD9C7A7))

    val products: List<Product> = listOf(
        Product(
            number = 1, name = "Polka Bloom Dress", brand = "Velloro", categoryId = "dresses",
            price = 8900, rating = 4.6f, reviewCount = 128, isNew = true,
            colors = listOf(ProductColor("Cornflower", Color(0xFF8FA6E0)), chalk),
            sizes = clothingSizes,
            description = "A full-skirted day dress in crisp cotton poplin, printed with oversized dots. " +
                "Cap sleeves, a fitted bodice and an invisible zip at the back. Lined to the hem.",
        ),
        Product(
            number = 2, name = "Palm Shadow Maxi Dress", brand = "Velloro", categoryId = "dresses",
            price = 11900, rating = 4.4f, reviewCount = 76,
            colors = listOf(ProductColor("Monochrome", Color(0xFF3A3A3A)), sand),
            sizes = clothingSizes,
            description = "An off-shoulder maxi in a fluid viscose crepe with a tonal palm print. " +
                "Elasticated neckline, tie waist and a split at the side for an easy stride.",
        ),
        Product(
            number = 3, name = "Linen Button Midi", brand = "Oakmere", categoryId = "dresses",
            price = 9900, oldPrice = 13900, rating = 4.7f, reviewCount = 212,
            colors = listOf(ProductColor("Oat", Color(0xFFCFC8B4)), ink),
            sizes = clothingSizes,
            description = "A sleeveless midi in washed linen, buttoned from neck to hem. " +
                "Patch pockets, a self-tie belt and a relaxed shape that softens with every wash.",
        ),
        Product(
            number = 4, name = "Sage Tiered Mini", brand = "Larkline", categoryId = "dresses",
            price = 7900, rating = 4.3f, reviewCount = 54, isNew = true,
            colors = listOf(ProductColor("Sage", Color(0xFF8DB3A6)), ProductColor("Blush", Color(0xFFE8C4C0))),
            sizes = clothingSizes,
            description = "A strapless mini with two soft tiers and a wrap tie at the waist. " +
                "Boned bodice, silicone grip at the neckline and a full cotton lining.",
        ),
        Product(
            number = 5, name = "Check Bow Dress", brand = "Larkline", categoryId = "dresses",
            price = 8400, rating = 4.5f, reviewCount = 63,
            colors = listOf(ProductColor("Grey check", Color(0xFF9A9A9A)), ink),
            sizes = clothingSizes,
            description = "A sleeveless fit-and-flare dress in brushed check with a black satin bow. " +
                "Pleated skirt, round neck and a concealed side zip.",
        ),
        Product(
            number = 6, name = "Night Garden Gown", brand = "Quillon", categoryId = "dresses",
            price = 24900, rating = 4.9f, reviewCount = 41, isNew = true,
            colors = listOf(ProductColor("Midnight floral", Color(0xFF1E2333))),
            sizes = clothingSizes,
            description = "A floor-length off-shoulder gown in printed duchess satin. " +
                "Structured bodice, deep hem and a hidden pocket in each side seam.",
        ),
        Product(
            number = 7, name = "Scarlet Corset Gown", brand = "Quillon", categoryId = "dresses",
            price = 21900, oldPrice = 27900, rating = 4.6f, reviewCount = 37,
            colors = listOf(ProductColor("Scarlet", Color(0xFFC4161C))),
            sizes = clothingSizes,
            description = "A corset bodice in glazed faux leather over a full skirt of soft jersey. " +
                "Lace-up back for an adjustable fit.",
        ),
        Product(
            number = 8, name = "Noir Corset Gown", brand = "Quillon", categoryId = "dresses",
            price = 21900, rating = 4.8f, reviewCount = 52,
            colors = listOf(ink),
            sizes = clothingSizes,
            description = "The corset gown in black: glazed bodice, fluid skirt and a lace-up back.",
        ),
        Product(
            number = 9, name = "Pin Dot Prom Dress", brand = "Velloro", categoryId = "dresses",
            price = 10900, rating = 4.2f, reviewCount = 29,
            colors = listOf(chalk, ProductColor("Rose", Color(0xFFE5B7BE))),
            sizes = clothingSizes,
            description = "A strapless prom dress in dotted organza over a tulle underskirt, " +
                "with a bow at the hip.",
        ),
        Product(
            number = 10, name = "Gingham Oxford Shirt", brand = "Tesselmark", categoryId = "shirts",
            price = 6900, rating = 4.5f, reviewCount = 301,
            colors = listOf(ProductColor("Sky check", Color(0xFF7E9CCB)), chalk),
            sizes = clothingSizes,
            description = "A button-down shirt in soft oxford cotton with a small blue check. " +
                "Chest pocket, curved hem and mother-of-pearl buttons.",
        ),
        Product(
            number = 11, name = "Buffalo Check Overshirt", brand = "Brunnow", categoryId = "shirts",
            price = 7900, oldPrice = 9900, rating = 4.6f, reviewCount = 188,
            colors = listOf(ProductColor("Red check", Color(0xFFB3202A)), ink),
            sizes = clothingSizes,
            description = "A heavyweight brushed flannel overshirt in a bold buffalo check. " +
                "Wear it buttoned or open over a tee.",
        ),
        Product(
            number = 12, name = "Hibiscus Camp Shirt", brand = "Tesselmark", categoryId = "shirts",
            price = 5900, rating = 4.4f, reviewCount = 97, isNew = true,
            colors = listOf(ProductColor("Lagoon", Color(0xFF2F5FA6)), sand),
            sizes = clothingSizes,
            description = "A short-sleeved camp-collar shirt in airy viscose with a hibiscus print. " +
                "Straight hem, made to be worn untucked.",
        ),
        Product(
            number = 13, name = "Moss Plaid Shirt", brand = "Brunnow", categoryId = "shirts",
            price = 6900, rating = 4.3f, reviewCount = 84,
            colors = listOf(ProductColor("Moss", Color(0xFF5E7A6A))),
            sizes = clothingSizes,
            description = "A long-sleeved shirt in a muted green plaid, cut from midweight cotton twill.",
        ),
        Product(
            number = 14, name = "Cherry Patent Pumps", brand = "Oakmere", categoryId = "shoes",
            price = 12900, rating = 4.5f, reviewCount = 143, isNew = true,
            colors = listOf(ProductColor("Cherry", Color(0xFFE0383E)), ink),
            sizes = shoeSizes,
            description = "Pointed pumps in high-shine patent leather on a 9 cm stiletto heel. " +
                "Cushioned insole and a leather lining.",
        ),
        Product(
            number = 15, name = "Cobalt Tote", brand = "Larkline", categoryId = "bags",
            price = 15900, rating = 4.7f, reviewCount = 66,
            colors = listOf(ProductColor("Cobalt", Color(0xFF233A8B)), ink),
            sizes = oneSize,
            description = "A structured tote in smooth leather with twin handles and a magnetic closure. " +
                "Fits a 13-inch laptop.",
        ),
        Product(
            number = 16, name = "Cloud Drawstring Backpack", brand = "Brunnow", categoryId = "bags",
            price = 8900, oldPrice = 11900, rating = 4.4f, reviewCount = 109,
            colors = listOf(chalk, sand),
            sizes = oneSize,
            description = "A soft faux-leather backpack with a drawstring top, a flap closure " +
                "and adjustable straps.",
        ),
        Product(
            number = 17, name = "City Satchel", brand = "Quillon", categoryId = "bags",
            price = 18900, rating = 4.8f, reviewCount = 58,
            colors = listOf(ink),
            sizes = oneSize,
            description = "A compact satchel with a belted front, gold-tone hardware and a detachable strap.",
        ),
        Product(
            number = 18, name = "Browline Sunglasses", brand = "Tesselmark", categoryId = "sunglasses",
            price = 4900, rating = 4.3f, reviewCount = 211,
            colors = listOf(ProductColor("Tortoise", Color(0xFF6B3E26))),
            sizes = oneSize,
            description = "Half-rim sunglasses with a tortoiseshell brow and green lenses. UV400 protection.",
        ),
        Product(
            number = 19, name = "Gradient Aviators", brand = "Tesselmark", categoryId = "sunglasses",
            price = 5900, rating = 4.6f, reviewCount = 174, isNew = true,
            colors = listOf(ProductColor("Gold and blue", Color(0xFF6C8FB8))),
            sizes = oneSize,
            description = "Classic aviators with a thin gold frame and blue gradient lenses.",
        ),
        Product(
            number = 20, name = "Mint Pilot Sunglasses", brand = "Larkline", categoryId = "sunglasses",
            price = 4400, oldPrice = 5900, rating = 4.1f, reviewCount = 48,
            colors = listOf(ProductColor("Mint", Color(0xFF7CC9A8))),
            sizes = oneSize,
            description = "Light pilot frames with mint-tinted lenses and a double bridge.",
        ),
        Product(
            number = 21, name = "Ice Shield Sunglasses", brand = "Velloro", categoryId = "sunglasses",
            price = 6400, rating = 4.0f, reviewCount = 22,
            colors = listOf(ProductColor("Clear", Color(0xFFE6EBEE))),
            sizes = oneSize,
            description = "Oversized square shields in a clear frame with silver studs at the temples.",
        ),
        Product(
            number = 22, name = "Emerald Drop Earrings", brand = "Quillon", categoryId = "jewellery",
            price = 7400, rating = 4.7f, reviewCount = 35,
            colors = listOf(ProductColor("Emerald", Color(0xFF1F6B4A))),
            sizes = oneSize,
            description = "Faceted glass drops on gold-plated hoops. Hypoallergenic posts.",
        ),
        Product(
            number = 23, name = "Checkerboard Hoop Earrings", brand = "Velloro", categoryId = "jewellery",
            price = 3400, rating = 4.5f, reviewCount = 61, isNew = true,
            colors = listOf(ProductColor("Mint and cream", Color(0xFF7DBE9B))),
            sizes = oneSize,
            description = "Statement hoops in lightweight resin with a hand-painted checkerboard.",
        ),
        Product(
            number = 24, name = "Monstera Leaf Earrings", brand = "Larkline", categoryId = "jewellery",
            price = 3900, oldPrice = 4900, rating = 4.4f, reviewCount = 44,
            colors = listOf(ProductColor("Ochre", Color(0xFFD9A441))),
            sizes = oneSize,
            description = "Leaf-shaped drops in brushed ochre acrylic on gold-tone studs.",
        ),
    )

    /** The same four reviews appear on every product. The reviewers are invented. */
    val reviews: List<Review> = listOf(
        Review(
            author = "Amara L.", avatarSlot = "review-01", rating = 5, date = "2 Nov 2026",
            title = "Better than the photos",
            body = "The fabric feels expensive and the fit is spot on. I took my usual size.",
        ),
        Review(
            author = "Theo M.", avatarSlot = "review-02", rating = 4, date = "18 Oct 2026",
            title = "Great, runs a little long",
            body = "Love the colour. I am on the short side, so I had it taken up a couple of centimetres.",
        ),
        Review(
            author = "Noor H.", avatarSlot = "review-03", rating = 5, date = "3 Oct 2026",
            title = "Bought a second one",
            body = "Wore it to a wedding and got asked where it was from all evening.",
        ),
        Review(
            author = "Kit O.", avatarSlot = "review-04", rating = 4, date = "21 Sep 2026",
            title = "Lovely, delivery was slow",
            body = "Took nine days to arrive, but it was worth the wait. Packaging was plastic-free.",
        ),
    )

    fun product(number: Int): Product = products.first { it.number == number }

    fun category(id: String): Category = categories.first { it.id == id }

    /** The order the home grid uses: newest first, then the rest. */
    val featured: List<Product> = products.sortedByDescending { it.isNew }
}
