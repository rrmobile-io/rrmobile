package io.rrmobile.demo.views.shop.bag

import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.view.isVisible
import androidx.transition.AutoTransition
import androidx.transition.TransitionManager
import io.rrmobile.demo.databinding.ViewsShopBagTotalsBinding
import io.rrmobile.demo.databinding.ViewsShopCheckoutTotalsBinding
import io.rrmobile.demo.shop.bag.Totals
import io.rrmobile.demo.shop.data.formatPrice

/**
 * Subtotal, discount, delivery and total: the same table as TotalsTable in the Compose shop. The
 * bag and the checkout each have a layout of it with IDs of their own, so this class takes the
 * views. The discount row slides in and out (ANI-01).
 */
class TotalsTable private constructor(
    private val table: ViewGroup,
    private val subtotal: TextView,
    private val discountRow: View,
    private val discountLabel: TextView,
    private val discountValue: TextView,
    private val delivery: TextView,
    private val total: TextView,
) {
    private var filled = false

    /** [discountCode] is the promo code that gave the discount, shown beside the word. */
    fun show(totals: Totals, discountCode: String?) {
        val hasDiscount = totals.discount > 0
        // Only a change the user caused slides; the first fill and a recycled view do not.
        if (filled && table.isLaidOut && hasDiscount != discountRow.isVisible) {
            TransitionManager.beginDelayedTransition(table, AutoTransition().setDuration(SLIDE_MILLIS))
        }
        filled = true
        subtotal.text = formatPrice(totals.subtotal)
        discountRow.isVisible = hasDiscount
        if (hasDiscount) {
            discountLabel.text = if (discountCode == null) "Discount" else "Discount ($discountCode)"
            discountValue.text = "−" + formatPrice(totals.discount)
        }
        delivery.text = if (totals.delivery == 0) "Free" else formatPrice(totals.delivery)
        total.text = formatPrice(totals.total)
    }

    companion object {
        private const val SLIDE_MILLIS = 200L

        fun of(binding: ViewsShopBagTotalsBinding) = TotalsTable(
            table = binding.root,
            subtotal = binding.shp08TotalsSubtotal,
            discountRow = binding.shp08TotalsDiscount,
            discountLabel = binding.shp08TotalsDiscountLabel,
            discountValue = binding.shp08TotalsDiscountValue,
            delivery = binding.shp08TotalsDelivery,
            total = binding.shp08TotalsTotalValue,
        )

        fun of(binding: ViewsShopCheckoutTotalsBinding) = TotalsTable(
            table = binding.root,
            subtotal = binding.shp09TotalsSubtotal,
            discountRow = binding.shp09TotalsDiscount,
            discountLabel = binding.shp09TotalsDiscountLabel,
            discountValue = binding.shp09TotalsDiscountValue,
            delivery = binding.shp09TotalsDelivery,
            total = binding.shp09TotalsTotalValue,
        )
    }
}
