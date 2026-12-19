package io.rrmobile.demo.views.shop.checkout

import android.view.View
import android.widget.RadioButton
import androidx.core.view.AccessibilityDelegateCompat
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.core.view.isVisible
import io.rrmobile.demo.databinding.ViewsShopCheckoutDeliveryBinding
import io.rrmobile.demo.databinding.ViewsShopCheckoutDeliveryOptionBinding
import io.rrmobile.demo.shop.data.DeliveryOption
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import androidx.appcompat.R as AppCompatR
import com.google.android.material.R as MaterialR

/**
 * The delivery step of the checkout (SEL-02): one of three options as a radio group, and the
 * store to pick the order up at when that option is chosen.
 */
internal class DeliveryOptions(
    private val binding: ViewsShopCheckoutDeliveryBinding,
    onSelect: (DeliveryOption) -> Unit,
    onChooseStore: () -> Unit,
) {
    private val options: Map<DeliveryOption, ViewsShopCheckoutDeliveryOptionBinding> = mapOf(
        DeliveryOption.Standard to binding.shp09DeliveryStandard,
        DeliveryOption.Express to binding.shp09DeliveryExpress,
        DeliveryOption.PickUp to binding.shp09DeliveryPickup,
    )

    init {
        options.forEach { (option, card) ->
            card.shp09DeliveryOptionTitle.text = option.title
            card.shp09DeliveryOptionDetail.text = option.detail
            card.root.setOnClickListener { onSelect(option) }
            // The card is the control, so it is the card a screen reader calls a radio button.
            ViewCompat.setAccessibilityDelegate(
                card.root,
                object : AccessibilityDelegateCompat() {
                    override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfoCompat) {
                        super.onInitializeAccessibilityNodeInfo(host, info)
                        info.className = RadioButton::class.java.name
                        info.isCheckable = true
                        info.checked = if (card.shp09DeliveryOptionRadio.isChecked) {
                            AccessibilityNodeInfoCompat.CHECKED_STATE_TRUE
                        } else {
                            AccessibilityNodeInfoCompat.CHECKED_STATE_FALSE
                        }
                    }
                },
            )
        }
        binding.shp09ChooseStore.setOnClickListener { onChooseStore() }
    }

    /**
     * [standardPrice] is what standard delivery costs for this bag: it is free from a set amount.
     * [storeName] is the store chosen for pick-up, and [showErrors] marks that none is.
     */
    fun show(selected: DeliveryOption, standardPrice: Int, storeName: String?, showErrors: Boolean) {
        val context = binding.root.context
        options.forEach { (option, card) ->
            val isSelected = option == selected
            val price = if (option == DeliveryOption.Standard) standardPrice else option.price
            card.shp09DeliveryOptionRadio.isChecked = isSelected
            card.shp09DeliveryOptionPrice.text = if (price == 0) "Free" else formatPrice(price)
            card.root.strokeWidth = context.dp(if (isSelected) 2 else 1)
            card.root.strokeColor =
                context.themeColor(if (isSelected) AppCompatR.attr.colorPrimary else MaterialR.attr.colorOutlineVariant)
        }
        binding.shp09StoreCard.isVisible = selected == DeliveryOption.PickUp
        binding.shp09Store.text = storeName ?: "No store chosen yet"
        binding.shp09Store.setTextColor(
            context.themeColor(if (storeName == null && showErrors) AppCompatR.attr.colorError else MaterialR.attr.colorOnSurface),
        )
        binding.shp09ChooseStore.text = if (storeName == null) "Choose" else "Change"
    }
}
