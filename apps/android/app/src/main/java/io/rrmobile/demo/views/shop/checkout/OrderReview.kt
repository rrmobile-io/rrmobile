package io.rrmobile.demo.views.shop.checkout

import android.view.LayoutInflater
import io.rrmobile.demo.databinding.ViewsShopCheckoutReviewBinding
import io.rrmobile.demo.databinding.ViewsShopCheckoutReviewItemBinding
import io.rrmobile.demo.shop.BagLine
import io.rrmobile.demo.shop.bag.Totals
import io.rrmobile.demo.shop.data.Address
import io.rrmobile.demo.shop.data.DeliveryOption
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.shop.bag.TotalsTable

/**
 * The review step of the checkout: everything chosen so far, each part with an Edit button that
 * goes back to its step, then the totals. The address and the card are private, so their parts
 * are masked in the layout.
 */
internal class OrderReview(
    private val binding: ViewsShopCheckoutReviewBinding,
    onEdit: (CheckoutStep) -> Unit,
) {
    private val totalsTable = TotalsTable.of(binding.shp09Totals)

    init {
        binding.shp09ReviewEditAddress.setOnClickListener { onEdit(CheckoutStep.Address) }
        binding.shp09ReviewEditDelivery.setOnClickListener { onEdit(CheckoutStep.Delivery) }
        binding.shp09ReviewEditPayment.setOnClickListener { onEdit(CheckoutStep.Payment) }
    }

    fun show(
        address: Address,
        delivery: DeliveryOption,
        storeName: String?,
        card: CardForm,
        lines: List<BagLine>,
        totals: Totals,
        promoCode: String?,
    ) {
        val pickUp = delivery == DeliveryOption.PickUp
        binding.shp09ReviewAddressTitle.text = if (pickUp) "Billing address" else "Ship to"
        binding.shp09ReviewAddressName.text = address.fullName
        val (street, city, country) = address.lines
        binding.shp09ReviewAddressStreet.text = street
        binding.shp09ReviewAddressCity.text = city
        binding.shp09ReviewAddressCountry.text = country
        binding.shp09ReviewAddressPhone.text = address.phone

        binding.shp09ReviewDelivery.text = delivery.title
        binding.shp09ReviewDeliveryDetail.text = if (pickUp) storeName.orEmpty() else delivery.detail

        binding.shp09ReviewCardNumber.text = "Card ending in ${card.last4}"
        binding.shp09ReviewCardDetail.text = "Expires ${card.expiryText} · ${card.name}"

        binding.shp09ReviewItemsTitle.text = "Items (${lines.sumOf { it.quantity }})"
        val items = binding.shp09ReviewItems
        items.removeAllViews()
        val inflater = LayoutInflater.from(items.context)
        lines.forEach { line ->
            val item = ViewsShopCheckoutReviewItemBinding.inflate(inflater, items, true)
            item.shp09ReviewItem.text = "${line.quantity} × ${line.product.name}, ${line.color}, ${line.size}"
            item.shp09ReviewItemTotal.text = formatPrice(line.total)
        }

        totalsTable.show(totals, promoCode)
    }
}
