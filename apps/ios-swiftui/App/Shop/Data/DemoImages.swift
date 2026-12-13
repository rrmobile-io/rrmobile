import Foundation

/// Every network image the app shows, in one place: the shop's photos and the few the
/// catalog's Images and graphics section loads.
///
/// Screens never hold an image URL. They ask for a slot, such as "hero-01" or "product-007-b",
/// and this file turns the slot into a URL. The slots and the photos are those of the
/// Android app, so a recording of either app shows the same pictures.
///
/// Where the photos come from now: product renders from the free DummyJSON service, chosen
/// because they show no brand names or logos. DummyJSON does not state a license for its
/// images, so they are for this demo app only. Avatars are generated icons from the same service.
///
/// To switch to your own photos:
/// 1. Upload one file per slot to your host.
/// 2. Change `baseURL` to that host.
/// 3. Replace each path below with your file's name, for example "hero-01.jpg".
/// A path that starts with "https://" is used as it is and ignores `baseURL`.
nonisolated enum DemoImages {
    static let baseURL = "https://cdn.dummyjson.com/"

    private static let paths: [String: String] = [
        // Home carousel (wide). DummyJSON has no wide photos, so these reuse product renders.
        "hero-01": "product-images/womens-dresses/black-women%27s-gown/2.webp",
        "hero-02": "product-images/womens-bags/blue-women%27s-handbag/2.webp",
        "hero-03": "product-images/sunglasses/classic-sun-glasses/1.webp",
        // Home promo banners (wide).
        "banner-01": "product-images/mens-shirts/man-short-sleeve-shirt/1.webp",
        "banner-02": "product-images/womens-jewellery/tropical-earring/2.webp",
        // Category chips, in the order of ShopData.categories.
        "category-01": "product-images/womens-dresses/black-women%27s-gown/1.webp",
        "category-02": "product-images/mens-shirts/blue-%26-black-check-shirt/1.webp",
        "category-03": "product-images/womens-shoes/red-shoes/1.webp",
        "category-04": "product-images/womens-bags/blue-women%27s-handbag/1.webp",
        "category-05": "product-images/sunglasses/black-sun-glasses/1.webp",
        "category-06": "product-images/womens-jewellery/green-crystal-earring/1.webp",
        // Profile and review avatars: generated icons, not photos of people.
        "avatar-01": "https://dummyjson.com/icon/shop-guest/200",
        "review-01": "https://dummyjson.com/icon/amara-lind/120",
        "review-02": "https://dummyjson.com/icon/theo-marsh/120",
        "review-03": "https://dummyjson.com/icon/noor-haddad/120",
        "review-04": "https://dummyjson.com/icon/kit-oyelaran/120",
        // Catalog, Images and graphics section (GFX-03 and GFX-04).
        // A photo that loads, a generated image the server holds back for 3 seconds (so the
        // loading state can be seen), and a path that does not exist.
        "catalog-photo-01": "product-images/womens-bags/white-faux-leather-backpack/1.webp",
        "catalog-slow-01": "https://dummyjson.com/image/600x400/5b6b7a/ffffff?text=Slow+image&delay=3000",
        "catalog-missing-01": "product-images/catalog/missing-on-purpose.webp",
        // The server answers the missing path with status 404 and a picture of its own, which
        // AsyncImage draws. This address answers 404 with JSON, so every loader fails on it.
        "catalog-notimage-01": "https://dummyjson.com/http/404/Not%20a%20picture",
        // A URL that carries a token, as signed image URLs do. The token and the user are made
        // up; the server ignores them.
        "catalog-token-01": "product-images/womens-bags/white-faux-leather-backpack/2.webp?token=demo-not-a-real-token-4f9a2c&user=demo-user-42",
        // Products: three angles (a, b, c) for each of the 24 products in ShopData.products.
        "product-001-a": "product-images/tops/blue-frock/1.webp",
        "product-001-b": "product-images/tops/blue-frock/2.webp",
        "product-001-c": "product-images/tops/blue-frock/3.webp",
        "product-002-a": "product-images/tops/girl-summer-dress/1.webp",
        "product-002-b": "product-images/tops/girl-summer-dress/2.webp",
        "product-002-c": "product-images/tops/girl-summer-dress/3.webp",
        "product-003-a": "product-images/tops/gray-dress/1.webp",
        "product-003-b": "product-images/tops/gray-dress/2.webp",
        "product-003-c": "product-images/tops/gray-dress/3.webp",
        "product-004-a": "product-images/tops/short-frock/1.webp",
        "product-004-b": "product-images/tops/short-frock/2.webp",
        "product-004-c": "product-images/tops/short-frock/3.webp",
        "product-005-a": "product-images/tops/tartan-dress/1.webp",
        "product-005-b": "product-images/tops/tartan-dress/2.webp",
        "product-005-c": "product-images/tops/tartan-dress/3.webp",
        "product-006-a": "product-images/womens-dresses/black-women%27s-gown/1.webp",
        "product-006-b": "product-images/womens-dresses/black-women%27s-gown/2.webp",
        "product-006-c": "product-images/womens-dresses/black-women%27s-gown/3.webp",
        "product-007-a": "product-images/womens-dresses/corset-leather-with-skirt/1.webp",
        "product-007-b": "product-images/womens-dresses/corset-leather-with-skirt/2.webp",
        "product-007-c": "product-images/womens-dresses/corset-leather-with-skirt/3.webp",
        "product-008-a": "product-images/womens-dresses/corset-with-black-skirt/1.webp",
        "product-008-b": "product-images/womens-dresses/corset-with-black-skirt/2.webp",
        "product-008-c": "product-images/womens-dresses/corset-with-black-skirt/3.webp",
        "product-009-a": "product-images/womens-dresses/dress-pea/1.webp",
        "product-009-b": "product-images/womens-dresses/dress-pea/2.webp",
        "product-009-c": "product-images/womens-dresses/dress-pea/3.webp",
        "product-010-a": "product-images/mens-shirts/blue-%26-black-check-shirt/1.webp",
        "product-010-b": "product-images/mens-shirts/blue-%26-black-check-shirt/2.webp",
        "product-010-c": "product-images/mens-shirts/blue-%26-black-check-shirt/3.webp",
        "product-011-a": "product-images/mens-shirts/man-plaid-shirt/1.webp",
        "product-011-b": "product-images/mens-shirts/man-plaid-shirt/2.webp",
        "product-011-c": "product-images/mens-shirts/man-plaid-shirt/3.webp",
        "product-012-a": "product-images/mens-shirts/man-short-sleeve-shirt/1.webp",
        "product-012-b": "product-images/mens-shirts/man-short-sleeve-shirt/2.webp",
        "product-012-c": "product-images/mens-shirts/man-short-sleeve-shirt/3.webp",
        "product-013-a": "product-images/mens-shirts/men-check-shirt/1.webp",
        "product-013-b": "product-images/mens-shirts/men-check-shirt/2.webp",
        "product-013-c": "product-images/mens-shirts/men-check-shirt/3.webp",
        "product-014-a": "product-images/womens-shoes/red-shoes/1.webp",
        "product-014-b": "product-images/womens-shoes/red-shoes/2.webp",
        "product-014-c": "product-images/womens-shoes/red-shoes/3.webp",
        "product-015-a": "product-images/womens-bags/blue-women%27s-handbag/1.webp",
        "product-015-b": "product-images/womens-bags/blue-women%27s-handbag/2.webp",
        "product-015-c": "product-images/womens-bags/blue-women%27s-handbag/3.webp",
        "product-016-a": "product-images/womens-bags/white-faux-leather-backpack/1.webp",
        "product-016-b": "product-images/womens-bags/white-faux-leather-backpack/2.webp",
        "product-016-c": "product-images/womens-bags/white-faux-leather-backpack/3.webp",
        "product-017-a": "product-images/womens-bags/women-handbag-black/1.webp",
        "product-017-b": "product-images/womens-bags/women-handbag-black/2.webp",
        "product-017-c": "product-images/womens-bags/women-handbag-black/3.webp",
        "product-018-a": "product-images/sunglasses/black-sun-glasses/1.webp",
        "product-018-b": "product-images/sunglasses/black-sun-glasses/2.webp",
        "product-018-c": "product-images/sunglasses/black-sun-glasses/3.webp",
        "product-019-a": "product-images/sunglasses/classic-sun-glasses/1.webp",
        "product-019-b": "product-images/sunglasses/classic-sun-glasses/2.webp",
        "product-019-c": "product-images/sunglasses/classic-sun-glasses/3.webp",
        "product-020-a": "product-images/sunglasses/green-and-black-glasses/1.webp",
        "product-020-b": "product-images/sunglasses/green-and-black-glasses/2.webp",
        "product-020-c": "product-images/sunglasses/green-and-black-glasses/3.webp",
        "product-021-a": "product-images/sunglasses/sunglasses/1.webp",
        "product-021-b": "product-images/sunglasses/sunglasses/2.webp",
        "product-021-c": "product-images/sunglasses/sunglasses/3.webp",
        "product-022-a": "product-images/womens-jewellery/green-crystal-earring/1.webp",
        "product-022-b": "product-images/womens-jewellery/green-crystal-earring/2.webp",
        "product-022-c": "product-images/womens-jewellery/green-crystal-earring/3.webp",
        "product-023-a": "product-images/womens-jewellery/green-oval-earring/1.webp",
        "product-023-b": "product-images/womens-jewellery/green-oval-earring/2.webp",
        "product-023-c": "product-images/womens-jewellery/green-oval-earring/3.webp",
        "product-024-a": "product-images/womens-jewellery/tropical-earring/1.webp",
        "product-024-b": "product-images/womens-jewellery/tropical-earring/2.webp",
        "product-024-c": "product-images/womens-jewellery/tropical-earring/3.webp",
    ]

    /// The URL for `slot`. Stops the app if the slot does not exist, so a typo shows up at once.
    static func url(_ slot: String) -> URL {
        guard let path = paths[slot] else {
            fatalError("No image slot named \(slot)")
        }
        guard let url = URL(string: path.hasPrefix("https://") ? path : baseURL + path) else {
            fatalError("The image slot \(slot) does not hold a URL")
        }
        return url
    }

    /// The URL of one angle ("a", "b" or "c") of product `number`, counted from 1.
    static func product(_ number: Int, angle: String = "a") -> URL {
        url("product-" + String(format: "%03d", number) + "-" + angle)
    }
}
