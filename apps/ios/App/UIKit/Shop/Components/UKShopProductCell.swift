import UIKit

/// A product in a grid or a row: photo, wishlist heart, brand, name, price and rating. It comes
/// from a XIB, `UKShopProductCell.xib`, as many UIKit apps build their cells. Tapping it opens the
/// details screen, which grows from its photo on iOS 18 and newer.
///
/// `prefix` starts the identifiers, as the SwiftUI shop's `tagPrefix`: the card is
/// "SHP-04-grid-product-3" and its heart "SHP-04-grid-favorite-3".
final class UKShopProductCell: UICollectionViewCell {
    /// The cell from its XIB, filled in with a product by its number.
    static func registration(prefix: String, shop: ShopState) -> UICollectionView.CellRegistration<UKShopProductCell, Int> {
        UICollectionView.CellRegistration(cellNib: UINib(nibName: "UKShopProductCell", bundle: nil)) { cell, _, number in
            cell.show(ShopData.product(number), prefix: prefix, shop: shop)
        }
    }

    @IBOutlet private(set) var photo: UKShopImageBox!
    @IBOutlet private var tags: UKShopTagsView!
    @IBOutlet private var brand: UKShopStyledLabel!
    @IBOutlet private var rating: UKShopRatingView!
    @IBOutlet private var name: UKShopStyledLabel!
    @IBOutlet private var price: UKShopPriceView!
    @IBOutlet private var favorite: UKShopFavoriteButton!

    private(set) var productNumber = 0

    // UIKit declares `awakeFromNib` outside the main actor, but calls it on the main thread.
    override nonisolated func awakeFromNib() {
        super.awakeFromNib()
        MainActor.assumeIsolated {
            UKShopStyle.round(photo, Radius.medium)
            photo.isAccessibilityElement = true
            photo.accessibilityTraits = .image
        }
    }

    func show(_ product: Product, prefix: String, shop: ShopState) {
        productNumber = product.number
        photo.url = product.photos[0]
        photo.accessibilityLabel = product.name
        tags.show(product)
        brand.text = product.brand.uppercased()
        rating.show(rating: product.rating, count: product.reviewCount)
        name.text = product.name
        price.show(product)
        favorite.show(product.number, in: shop, id: "\(prefix)-favorite-\(product.number)")
        accessibilityIdentifier = "\(prefix)-product-\(product.number)"
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.contentView.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
                self.contentView.alpha = self.isHighlighted ? 0.92 : 1
            }
        }
    }
}
