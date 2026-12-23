package io.rrmobile.demo.kmp.shop

import io.rrmobile.demo.kmp.shop.bag.totals
import io.rrmobile.demo.kmp.shop.data.DemoImages
import io.rrmobile.demo.kmp.shop.data.formatPrice

/** One row of the bag, as plain values a SwiftUI view can show. */
data class NativeBagLine(
    val id: Int,
    val name: String,
    val detail: String,
    val price: String,
    val quantity: Int,
    val photoUrl: String,
)

/**
 * The shop's bag for a screen that is not Compose (catalog row NAV-K03): the same shop state and
 * the same sums as the Compose bag, with nothing of Compose in what it hands out. It keeps a bag
 * of its own, apart from the Compose shop's.
 */
class NativeBag {
    private val state = ShopState()

    fun lines(): List<NativeBagLine> = state.bag.map { line ->
        NativeBagLine(
            id = line.id,
            name = line.product.name,
            detail = "${line.color}, ${line.size}",
            price = formatPrice(line.total),
            quantity = line.quantity,
            photoUrl = DemoImages.product(line.productNumber),
        )
    }

    fun setQuantity(lineId: Int, quantity: Int) = state.setQuantity(lineId, quantity)

    fun remove(lineId: Int) {
        state.removeFromBag(lineId)
    }

    fun subtotal(): String = formatPrice(state.totals().subtotal)

    fun delivery(): String = state.totals().delivery.let { if (it == 0) "Free" else formatPrice(it) }

    fun total(): String = formatPrice(state.totals().total)
}
