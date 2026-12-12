package com.example.rrmobile.compose.shop.data

/**
 * Every network image the app shows, in one place (app plan, "Photos: one place for every
 * image"): the shop's photos and the few the catalog's Images and graphics section loads.
 *
 * Screens never hold an image URL. They ask for a slot, such as "hero-01" or "product-007-b",
 * and this file turns the slot into a URL.
 *
 * Where the photos come from now (decision 14): product renders from the free DummyJSON
 * service, chosen because they show no brand names or logos. DummyJSON does not state a
 * license for its images, so they are for this demo app only. Avatars are generated icons
 * from the same service.
 *
 * To switch to your own photos:
 * 1. Upload one file per slot to your host.
 * 2. Change [BASE_URL] to that host.
 * 3. Replace each path below with your file's name, for example "hero-01.jpg".
 * A path that starts with "https://" is used as it is and ignores [BASE_URL].
 */
object DemoImages {

    const val BASE_URL = "https://cdn.dummyjson.com/"

    private val paths: Map<String, String> = mapOf(
        // Home carousel (wide). DummyJSON has no wide photos, so these reuse product renders.
        "hero-01" to "product-images/womens-dresses/black-women%27s-gown/2.webp",
        "hero-02" to "product-images/womens-bags/blue-women%27s-handbag/2.webp",
        "hero-03" to "product-images/sunglasses/classic-sun-glasses/1.webp",
        // Home promo banners (wide).
        "banner-01" to "product-images/mens-shirts/man-short-sleeve-shirt/1.webp",
        "banner-02" to "product-images/womens-jewellery/tropical-earring/2.webp",
        // Category chips, in the order of ShopData.categories.
        "category-01" to "product-images/womens-dresses/black-women%27s-gown/1.webp",
        "category-02" to "product-images/mens-shirts/blue-%26-black-check-shirt/1.webp",
        "category-03" to "product-images/womens-shoes/red-shoes/1.webp",
        "category-04" to "product-images/womens-bags/blue-women%27s-handbag/1.webp",
        "category-05" to "product-images/sunglasses/black-sun-glasses/1.webp",
        "category-06" to "product-images/womens-jewellery/green-crystal-earring/1.webp",
        // Profile and review avatars: generated icons, not photos of people.
        "avatar-01" to "https://dummyjson.com/icon/shop-guest/200",
        "review-01" to "https://dummyjson.com/icon/amara-lind/120",
        "review-02" to "https://dummyjson.com/icon/theo-marsh/120",
        "review-03" to "https://dummyjson.com/icon/noor-haddad/120",
        "review-04" to "https://dummyjson.com/icon/kit-oyelaran/120",
        // Catalog, Images and graphics section (GFX-03 and GFX-04).
        // A photo that loads, a generated image the server holds back for 3 seconds (so the
        // loading state can be seen), and a path that does not exist (so the load fails).
        "catalog-photo-01" to "product-images/womens-bags/white-faux-leather-backpack/1.webp",
        "catalog-slow-01" to "https://dummyjson.com/image/600x400/5b6b7a/ffffff?text=Slow+image&delay=3000",
        "catalog-missing-01" to "product-images/catalog/missing-on-purpose.webp",
        // A URL that carries a token, as signed image URLs do. The token and the user are made
        // up; the server ignores them.
        "catalog-token-01" to
            "product-images/womens-bags/white-faux-leather-backpack/2.webp" +
            "?token=demo-not-a-real-token-4f9a2c&user=demo-user-42",
        // Products: three angles (a, b, c) for each of the 24 products in ShopData.products.
        "product-001-a" to "product-images/tops/blue-frock/1.webp",
        "product-001-b" to "product-images/tops/blue-frock/2.webp",
        "product-001-c" to "product-images/tops/blue-frock/3.webp",
        "product-002-a" to "product-images/tops/girl-summer-dress/1.webp",
        "product-002-b" to "product-images/tops/girl-summer-dress/2.webp",
        "product-002-c" to "product-images/tops/girl-summer-dress/3.webp",
        "product-003-a" to "product-images/tops/gray-dress/1.webp",
        "product-003-b" to "product-images/tops/gray-dress/2.webp",
        "product-003-c" to "product-images/tops/gray-dress/3.webp",
        "product-004-a" to "product-images/tops/short-frock/1.webp",
        "product-004-b" to "product-images/tops/short-frock/2.webp",
        "product-004-c" to "product-images/tops/short-frock/3.webp",
        "product-005-a" to "product-images/tops/tartan-dress/1.webp",
        "product-005-b" to "product-images/tops/tartan-dress/2.webp",
        "product-005-c" to "product-images/tops/tartan-dress/3.webp",
        "product-006-a" to "product-images/womens-dresses/black-women%27s-gown/1.webp",
        "product-006-b" to "product-images/womens-dresses/black-women%27s-gown/2.webp",
        "product-006-c" to "product-images/womens-dresses/black-women%27s-gown/3.webp",
        "product-007-a" to "product-images/womens-dresses/corset-leather-with-skirt/1.webp",
        "product-007-b" to "product-images/womens-dresses/corset-leather-with-skirt/2.webp",
        "product-007-c" to "product-images/womens-dresses/corset-leather-with-skirt/3.webp",
        "product-008-a" to "product-images/womens-dresses/corset-with-black-skirt/1.webp",
        "product-008-b" to "product-images/womens-dresses/corset-with-black-skirt/2.webp",
        "product-008-c" to "product-images/womens-dresses/corset-with-black-skirt/3.webp",
        "product-009-a" to "product-images/womens-dresses/dress-pea/1.webp",
        "product-009-b" to "product-images/womens-dresses/dress-pea/2.webp",
        "product-009-c" to "product-images/womens-dresses/dress-pea/3.webp",
        "product-010-a" to "product-images/mens-shirts/blue-%26-black-check-shirt/1.webp",
        "product-010-b" to "product-images/mens-shirts/blue-%26-black-check-shirt/2.webp",
        "product-010-c" to "product-images/mens-shirts/blue-%26-black-check-shirt/3.webp",
        "product-011-a" to "product-images/mens-shirts/man-plaid-shirt/1.webp",
        "product-011-b" to "product-images/mens-shirts/man-plaid-shirt/2.webp",
        "product-011-c" to "product-images/mens-shirts/man-plaid-shirt/3.webp",
        "product-012-a" to "product-images/mens-shirts/man-short-sleeve-shirt/1.webp",
        "product-012-b" to "product-images/mens-shirts/man-short-sleeve-shirt/2.webp",
        "product-012-c" to "product-images/mens-shirts/man-short-sleeve-shirt/3.webp",
        "product-013-a" to "product-images/mens-shirts/men-check-shirt/1.webp",
        "product-013-b" to "product-images/mens-shirts/men-check-shirt/2.webp",
        "product-013-c" to "product-images/mens-shirts/men-check-shirt/3.webp",
        "product-014-a" to "product-images/womens-shoes/red-shoes/1.webp",
        "product-014-b" to "product-images/womens-shoes/red-shoes/2.webp",
        "product-014-c" to "product-images/womens-shoes/red-shoes/3.webp",
        "product-015-a" to "product-images/womens-bags/blue-women%27s-handbag/1.webp",
        "product-015-b" to "product-images/womens-bags/blue-women%27s-handbag/2.webp",
        "product-015-c" to "product-images/womens-bags/blue-women%27s-handbag/3.webp",
        "product-016-a" to "product-images/womens-bags/white-faux-leather-backpack/1.webp",
        "product-016-b" to "product-images/womens-bags/white-faux-leather-backpack/2.webp",
        "product-016-c" to "product-images/womens-bags/white-faux-leather-backpack/3.webp",
        "product-017-a" to "product-images/womens-bags/women-handbag-black/1.webp",
        "product-017-b" to "product-images/womens-bags/women-handbag-black/2.webp",
        "product-017-c" to "product-images/womens-bags/women-handbag-black/3.webp",
        "product-018-a" to "product-images/sunglasses/black-sun-glasses/1.webp",
        "product-018-b" to "product-images/sunglasses/black-sun-glasses/2.webp",
        "product-018-c" to "product-images/sunglasses/black-sun-glasses/3.webp",
        "product-019-a" to "product-images/sunglasses/classic-sun-glasses/1.webp",
        "product-019-b" to "product-images/sunglasses/classic-sun-glasses/2.webp",
        "product-019-c" to "product-images/sunglasses/classic-sun-glasses/3.webp",
        "product-020-a" to "product-images/sunglasses/green-and-black-glasses/1.webp",
        "product-020-b" to "product-images/sunglasses/green-and-black-glasses/2.webp",
        "product-020-c" to "product-images/sunglasses/green-and-black-glasses/3.webp",
        "product-021-a" to "product-images/sunglasses/sunglasses/1.webp",
        "product-021-b" to "product-images/sunglasses/sunglasses/2.webp",
        "product-021-c" to "product-images/sunglasses/sunglasses/3.webp",
        "product-022-a" to "product-images/womens-jewellery/green-crystal-earring/1.webp",
        "product-022-b" to "product-images/womens-jewellery/green-crystal-earring/2.webp",
        "product-022-c" to "product-images/womens-jewellery/green-crystal-earring/3.webp",
        "product-023-a" to "product-images/womens-jewellery/green-oval-earring/1.webp",
        "product-023-b" to "product-images/womens-jewellery/green-oval-earring/2.webp",
        "product-023-c" to "product-images/womens-jewellery/green-oval-earring/3.webp",
        "product-024-a" to "product-images/womens-jewellery/tropical-earring/1.webp",
        "product-024-b" to "product-images/womens-jewellery/tropical-earring/2.webp",
        "product-024-c" to "product-images/womens-jewellery/tropical-earring/3.webp",
    )

    /** The URL for [slot]. Throws if the slot does not exist, so a typo shows up at once. */
    fun url(slot: String): String {
        val path = paths[slot] ?: error("No image slot named $slot")
        return if (path.startsWith("https://")) path else BASE_URL + path
    }

    /** The URL of one angle ('a', 'b' or 'c') of product [number], counted from 1. */
    fun product(number: Int, angle: Char = 'a'): String =
        url("product-" + number.toString().padStart(3, '0') + "-" + angle)
}
