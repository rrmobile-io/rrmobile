import SwiftUI

/// One row of the bag: a product in one colour and size.
nonisolated struct BagLine: Identifiable, Hashable, Sendable {
    var id: Int
    let productNumber: Int
    let color: String
    let size: String
    var quantity: Int

    var product: Product { ShopData.product(productNumber) }
    var total: Int { product.price * quantity }
}

/// What the shop remembers while the app runs: the bag, the wishlist, orders placed in this run
/// and recent searches. Memory only, so every launch starts the same.
@Observable
final class ShopState {
    static let maxQuantity = 9
    private static let maxRecentSearches = 5

    private(set) var bag: [BagLine] = []
    private(set) var favorites: Set<Int> = []

    /// Orders the signed-in customer placed while the app runs, newest first.
    /// Past orders are in `ShopAccount`.
    private(set) var orders: [Order] = []

    /// The order placed last, signed in or not, for the checkout's confirmation.
    private(set) var lastOrder: Order?
    private(set) var recentSearches = ["linen dress", "tote"]
    var promoCode: PromoCode?

    /// What a photo search found, waiting for the search screen to show it.
    var photoSearchQuery: String?

    /// The store the checkout's pick-up option uses, chosen on the store locator.
    var pickUpStoreId: String?

    /// False for a guest. A signed-in customer is always the demo customer in `ShopAccount`.
    var signedIn = false

    private var nextLineId = 1
    private var ordersPlaced = 0

    init() {
        // The bag is not empty on the first visit: a signed-in customer left two things in it.
        addToBag(productNumber: 3, color: ShopData.product(3).colors[0].name, size: "M", quantity: 1)
        addToBag(productNumber: 19, color: ShopData.product(19).colors[0].name, size: "One size", quantity: 1)
    }

    var bagCount: Int { bag.reduce(0) { $0 + $1.quantity } }
    var subtotal: Int { bag.reduce(0) { $0 + $1.total } }

    func isFavorite(_ productNumber: Int) -> Bool {
        favorites.contains(productNumber)
    }

    func toggleFavorite(_ productNumber: Int) {
        if favorites.remove(productNumber) == nil {
            favorites.insert(productNumber)
        }
    }

    /// Adds to the bag, joining a row with the same product, colour and size. Returns the row's id.
    @discardableResult
    func addToBag(productNumber: Int, color: String, size: String, quantity: Int) -> Int {
        if let index = bag.firstIndex(where: { $0.productNumber == productNumber && $0.color == color && $0.size == size }) {
            bag[index].quantity = min(bag[index].quantity + quantity, Self.maxQuantity)
            return bag[index].id
        }
        let line = BagLine(id: nextLineId, productNumber: productNumber, color: color, size: size, quantity: quantity)
        nextLineId += 1
        bag.append(line)
        return line.id
    }

    /// Undoes `addToBag`: takes `quantity` off the row, and removes the row when nothing is left.
    func takeFromBag(lineId: Int, quantity: Int) {
        guard let index = bag.firstIndex(where: { $0.id == lineId }) else { return }
        let left = bag[index].quantity - quantity
        if left > 0 {
            bag[index].quantity = left
        } else {
            bag.remove(at: index)
        }
    }

    func setQuantity(lineId: Int, quantity: Int) {
        guard let index = bag.firstIndex(where: { $0.id == lineId }) else { return }
        bag[index].quantity = min(max(quantity, 1), Self.maxQuantity)
    }

    /// Removes a row and returns where it was, so the caller can offer Undo.
    func removeFromBag(lineId: Int) -> (index: Int, line: BagLine)? {
        guard let index = bag.firstIndex(where: { $0.id == lineId }) else { return nil }
        return (index, bag.remove(at: index))
    }

    /// Puts a removed row back where it was.
    func restoreToBag(index: Int, line: BagLine) {
        var line = line
        line.id = nextLineId
        nextLineId += 1
        bag.insert(line, at: min(max(index, 0), bag.count))
    }

    func recordSearch(_ query: String) {
        let clean = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !clean.isEmpty else { return }
        recentSearches.removeAll { $0 == clean }
        recentSearches.insert(clean, at: 0)
        if recentSearches.count > Self.maxRecentSearches {
            recentSearches.removeLast(recentSearches.count - Self.maxRecentSearches)
        }
    }

    func forgetSearch(_ query: String) {
        recentSearches.removeAll { $0 == query }
    }

    /// Turns the bag into an order with today's date, then empties the bag.
    @discardableResult
    func placeOrder(total: Int) -> Order {
        ordersPlaced += 1
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "d MMM yyyy"
        let order = Order(
            number: "RR-\(10500 + ordersPlaced)",
            date: formatter.string(from: Date()),
            status: .processing,
            itemCount: bagCount,
            total: total
        )
        // A guest's order is not kept in the account's order list.
        if signedIn {
            orders.insert(order, at: 0)
        }
        lastOrder = order
        Recording.addCustomEvent("order-placed", payload: ["order": order.number, "items": order.itemCount, "total": total])
        bag.removeAll()
        promoCode = nil
        return order
    }
}
