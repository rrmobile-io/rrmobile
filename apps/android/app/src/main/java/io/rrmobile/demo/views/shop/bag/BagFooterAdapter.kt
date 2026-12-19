package io.rrmobile.demo.views.shop.bag

import android.text.InputFilter
import android.view.KeyEvent
import android.view.LayoutInflater
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import androidx.core.view.isVisible
import androidx.core.widget.doAfterTextChanged
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.databinding.ViewsShopBagFooterBinding
import io.rrmobile.demo.shop.bag.Totals
import io.rrmobile.demo.shop.data.PromoCode
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.formatPrice

/**
 * The one item after the rows of the bag: how far the bag is from free delivery, the promo code
 * field (INP-01) and the totals. It is part of the list, so it scrolls with the rows.
 *
 * The item keeps its view while what it shows changes: a text field that was bound again on
 * every key would lose its place.
 */
internal class BagFooterAdapter(
    private val onPromoTextChange: (String) -> Unit,
    private val onApplyPromo: () -> Unit,
    private val onRemovePromo: () -> Unit,
) : RecyclerView.Adapter<BagFooterAdapter.Holder>() {

    /** What the footer shows. [promoText] is what is typed in the field, [promoError] what is wrong with it. */
    data class Content(
        val totals: Totals,
        val promoCode: PromoCode?,
        val promoText: String,
        val promoError: String?,
    )

    class Holder(val binding: ViewsShopBagFooterBinding) : RecyclerView.ViewHolder(binding.root) {
        val totals = TotalsTable.of(binding.shp08Totals)
    }

    private var content: Content? = null
    private var holder: Holder? = null

    /** Shows [content], in place when the item is on the screen. */
    fun show(content: Content) {
        this.content = content
        holder?.let { fill(it, content) }
    }

    override fun getItemCount(): Int = 1

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val holder = Holder(ViewsShopBagFooterBinding.inflate(LayoutInflater.from(parent.context), parent, false))
        val binding = holder.binding
        binding.shp08FreeDeliveryProgress.max = ShopAccount.FREE_DELIVERY_FROM
        // Capital letters and digits only, as the Compose field keeps them.
        binding.shp08Promo.filters = arrayOf(
            InputFilter { source, start, end, _, _, _ ->
                val typed = source.subSequence(start, end)
                if (typed.all(Char::isLetterOrDigit)) null else typed.filter(Char::isLetterOrDigit)
            },
            InputFilter.AllCaps(),
            InputFilter.LengthFilter(MAX_CODE_LENGTH),
        )
        binding.shp08Promo.doAfterTextChanged { text -> onPromoTextChange(text?.toString().orEmpty()) }
        // Done on the keyboard applies the code, and so does Enter on a keyboard with keys.
        binding.shp08Promo.setOnEditorActionListener { _, action, event ->
            val done = action == EditorInfo.IME_ACTION_DONE
            val enter = action == EditorInfo.IME_NULL && event?.keyCode == KeyEvent.KEYCODE_ENTER
            if (done || (enter && event.action == KeyEvent.ACTION_DOWN)) onApplyPromo()
            done || enter
        }
        binding.shp08PromoApply.setOnClickListener { onApplyPromo() }
        binding.shp08PromoRemove.setOnClickListener { onRemovePromo() }
        return holder
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        this.holder = holder
        content?.let { fill(holder, it) }
    }

    override fun onViewRecycled(holder: Holder) {
        if (this.holder === holder) this.holder = null
    }

    private fun fill(holder: Holder, content: Content) {
        val binding = holder.binding
        val totals = content.totals

        val forDelivery = totals.subtotal - totals.discount
        val missing = ShopAccount.FREE_DELIVERY_FROM - forDelivery
        binding.shp08FreeDelivery.text =
            if (missing > 0) "Add ${formatPrice(missing)} more for free delivery" else "Your delivery is free"
        binding.shp08FreeDeliveryProgress.setProgressCompat(
            forDelivery.coerceIn(0, ShopAccount.FREE_DELIVERY_FROM),
            binding.root.isLaidOut,
        )

        val applied = content.promoCode
        binding.shp08PromoApplied.isVisible = applied != null
        binding.shp08PromoField.isVisible = applied == null
        if (applied != null) {
            binding.shp08PromoAppliedCode.text = applied.code
            binding.shp08PromoAppliedLabel.text = applied.label
        }
        // Setting the same text again would move the cursor to the start.
        if (binding.shp08Promo.text?.toString() != content.promoText) binding.shp08Promo.setText(content.promoText)
        val field = binding.shp08PromoLayout
        if (content.promoError != null) {
            field.error = content.promoError
        } else {
            field.error = null
            field.isErrorEnabled = false
            field.helperText = "Try ${ShopAccount.promoCodes.first().code}."
        }

        holder.totals.show(totals, applied?.code)
    }

    private companion object {
        const val MAX_CODE_LENGTH = 16
    }
}
