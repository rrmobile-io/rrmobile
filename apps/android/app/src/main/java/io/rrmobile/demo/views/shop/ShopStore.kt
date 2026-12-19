package io.rrmobile.demo.views.shop

import androidx.lifecycle.LiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.shop.BagLine
import io.rrmobile.demo.shop.ShopState
import io.rrmobile.demo.shop.bag.Totals
import io.rrmobile.demo.shop.data.DeliveryOption
import io.rrmobile.demo.shop.data.Order
import io.rrmobile.demo.shop.data.OrderStatus
import io.rrmobile.demo.shop.data.PromoCode
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.ShopData
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * What the Views shop remembers while it runs: the bag, the wishlist, orders placed in this run
 * and recent searches. It is the twin of the Compose shop's ShopState, with LiveData where that
 * has Compose state, and the same fake data and rules.
 *
 * It is a ViewModel of [ViewsShopActivity]: it lives across rotation and a change of settings,
 * and every new visit to the shop starts the same. A screen reads it with `store` and watches a
 * list with `store.bag.observe(viewLifecycleOwner) { ... }`.
 */
class ShopStore : ViewModel() {
    private val bagData = MutableLiveData<List<BagLine>>(emptyList())
    private val favoritesData = MutableLiveData<Set<Int>>(emptySet())
    private val ordersData = MutableLiveData<List<Order>>(emptyList())
    private val recentSearchesData = MutableLiveData(listOf("linen dress", "tote"))
    private val promoCodeData = MutableLiveData<PromoCode?>(null)
    private val pickUpStoreData = MutableLiveData<String?>(null)

    /** The rows of the bag. */
    val bag: LiveData<List<BagLine>> get() = bagData

    /** The numbers of the products on the wishlist. */
    val favorites: LiveData<Set<Int>> get() = favoritesData

    /** Orders the signed-in customer placed while the app runs, newest first. Past orders are in ShopAccount. */
    val orders: LiveData<List<Order>> get() = ordersData
    val recentSearches: LiveData<List<String>> get() = recentSearchesData
    val promoCode: LiveData<PromoCode?> get() = promoCodeData

    /** The store the checkout's pick-up option uses, chosen on the store locator. */
    val pickUpStoreId: LiveData<String?> get() = pickUpStoreData

    /** The order placed last, signed in or not, for the checkout's confirmation. */
    var lastOrder: Order? = null
        private set

    /** What a photo search found, waiting for the search screen to show it. */
    var photoSearchQuery: String? = null

    /** False for a guest. A signed-in customer is always the demo customer in ShopAccount. */
    var signedIn = false

    private var nextLineId = 1
    private var ordersPlaced = 0

    init {
        // The bag is not empty on the first visit: a signed-in customer left two things in it.
        addToBag(productNumber = 3, color = ShopData.product(3).colors.first().name, size = "M", quantity = 1)
        addToBag(productNumber = 19, color = ShopData.product(19).colors.first().name, size = "One size", quantity = 1)
    }

    val bagLines: List<BagLine> get() = bagData.value.orEmpty()
    val bagCount: Int get() = bagLines.sumOf { it.quantity }
    val subtotal: Int get() = bagLines.sumOf { it.total }
    val favoriteNumbers: Set<Int> get() = favoritesData.value.orEmpty()
    val currentPromoCode: PromoCode? get() = promoCodeData.value

    fun isFavorite(productNumber: Int): Boolean = productNumber in favoriteNumbers

    fun toggleFavorite(productNumber: Int) {
        val current = favoriteNumbers
        favoritesData.value = if (productNumber in current) current - productNumber else current + productNumber
    }

    /** Adds to the bag, joining a row with the same product, colour and size. Returns the row's id. */
    fun addToBag(productNumber: Int, color: String, size: String, quantity: Int): Int {
        val lines = bagLines.toMutableList()
        val index = lines.indexOfFirst { it.productNumber == productNumber && it.color == color && it.size == size }
        if (index >= 0) {
            val line = lines[index]
            lines[index] = line.copy(quantity = (line.quantity + quantity).coerceAtMost(MAX_QUANTITY))
            bagData.value = lines
            return line.id
        }
        val line = BagLine(nextLineId++, productNumber, color, size, quantity)
        bagData.value = lines + line
        return line.id
    }

    /** Undoes [addToBag]: takes [quantity] off the row, and removes the row when nothing is left. */
    fun takeFromBag(lineId: Int, quantity: Int) {
        val lines = bagLines.toMutableList()
        val index = lines.indexOfFirst { it.id == lineId }
        if (index < 0) return
        val left = lines[index].quantity - quantity
        if (left > 0) lines[index] = lines[index].copy(quantity = left) else lines.removeAt(index)
        bagData.value = lines
    }

    fun setQuantity(lineId: Int, quantity: Int) {
        val lines = bagLines.toMutableList()
        val index = lines.indexOfFirst { it.id == lineId }
        if (index < 0) return
        lines[index] = lines[index].copy(quantity = quantity.coerceIn(1, MAX_QUANTITY))
        bagData.value = lines
    }

    /** Removes a row and returns where it was, so the caller can offer Undo. */
    fun removeFromBag(lineId: Int): Pair<Int, BagLine>? {
        val lines = bagLines.toMutableList()
        val index = lines.indexOfFirst { it.id == lineId }
        if (index < 0) return null
        val line = lines.removeAt(index)
        bagData.value = lines
        return index to line
    }

    /** Puts a removed row back where it was. It gets a new id, as in the Compose shop. */
    fun restoreToBag(index: Int, line: BagLine) {
        val lines = bagLines.toMutableList()
        lines.add(index.coerceIn(0, lines.size), line.copy(id = nextLineId++))
        bagData.value = lines
    }

    fun setPromoCode(code: PromoCode?) {
        promoCodeData.value = code
    }

    fun setPickUpStore(storeId: String?) {
        pickUpStoreData.value = storeId
    }

    fun recordSearch(query: String) {
        val clean = query.trim().lowercase()
        if (clean.isEmpty()) return
        val searches = recentSearchesData.value.orEmpty().toMutableList()
        searches.remove(clean)
        searches.add(0, clean)
        recentSearchesData.value = searches.take(MAX_RECENT_SEARCHES)
    }

    /** The money in the bag for a delivery option. Standard delivery is free from a set amount. */
    fun totals(option: DeliveryOption = DeliveryOption.Standard): Totals {
        val subtotal = subtotal
        val discount = currentPromoCode?.discount?.invoke(subtotal) ?: 0
        val delivery = when (option) {
            DeliveryOption.Standard ->
                if (subtotal - discount >= ShopAccount.FREE_DELIVERY_FROM) 0 else ShopAccount.STANDARD_FEE
            DeliveryOption.Express -> option.price
            DeliveryOption.PickUp -> 0
        }
        return Totals(subtotal, discount, delivery)
    }

    /** Turns the bag into an order with today's date, then empties the bag. */
    fun placeOrder(total: Int): Order {
        val order = Order(
            number = "RR-" + (10500 + ++ordersPlaced),
            date = SimpleDateFormat("d MMM yyyy", Locale.US).format(Date()),
            status = OrderStatus.Processing,
            itemCount = bagCount,
            total = total,
        )
        // A guest's order is not kept in the account's order list.
        if (signedIn) ordersData.value = listOf(order) + ordersData.value.orEmpty()
        lastOrder = order
        Recording.event("order-placed", mapOf("order" to order.number, "items" to order.itemCount, "total" to total))
        bagData.value = emptyList()
        promoCodeData.value = null
        return order
    }

    companion object {
        const val MAX_QUANTITY = ShopState.MAX_QUANTITY
        private const val MAX_RECENT_SEARCHES = 5
    }
}
