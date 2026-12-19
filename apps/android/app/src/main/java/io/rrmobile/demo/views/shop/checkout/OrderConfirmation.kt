package io.rrmobile.demo.views.shop.checkout

import androidx.core.view.isVisible
import com.airbnb.lottie.LottieProperty
import com.airbnb.lottie.model.KeyPath
import com.airbnb.lottie.value.LottieValueCallback
import io.rrmobile.demo.databinding.ViewsShopCheckoutConfirmationBinding
import io.rrmobile.demo.shop.data.Order
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.ui.themeColor
import androidx.appcompat.R as AppCompatR
import com.google.android.material.R as MaterialR

/**
 * The last part of the checkout. A Lottie animation (PLC-07) draws a check mark once; a recorder
 * must show it as a placeholder. The animation is recolored from the theme.
 */
internal class OrderConfirmation(
    private val binding: ViewsShopCheckoutConfirmationBinding,
    onContinueShopping: () -> Unit,
    onViewOrders: () -> Unit,
) {
    init {
        val context = binding.root.context
        val accent = context.themeColor(AppCompatR.attr.colorPrimary)
        val onAccent = context.themeColor(MaterialR.attr.colorOnPrimary)
        val animation = binding.shp09Animation
        animation.addValueCallback(KeyPath("circle", "**"), LottieProperty.COLOR, LottieValueCallback(accent))
        animation.addValueCallback(KeyPath("ring", "**"), LottieProperty.STROKE_COLOR, LottieValueCallback(accent))
        animation.addValueCallback(KeyPath("check", "**"), LottieProperty.STROKE_COLOR, LottieValueCallback(onAccent))
        // Until it is played, or when the screen is made again, it shows the finished check mark.
        animation.progress = 1f
        binding.shp09ContinueShopping.setOnClickListener { onContinueShopping() }
        binding.shp09ViewOrders.setOnClickListener { onViewOrders() }
    }

    fun show(order: Order, signedIn: Boolean) {
        val customer = ShopAccount.customer
        binding.shp09Thanks.text = if (signedIn) "Thank you, ${customer.firstName}" else "Thank you"
        binding.shp09OrderNumber.text =
            "Order ${order.number} is confirmed: ${order.itemCount} items, ${formatPrice(order.total)}."
        binding.shp09Receipt.text =
            if (signedIn) "A receipt is on its way to ${customer.email}." else "Keep the order number to track it."
        // A guest has no account to keep orders in.
        binding.shp09ViewOrders.isVisible = signedIn
    }

    /** Draws the check mark, once. */
    fun play() {
        binding.shp09Animation.progress = 0f
        binding.shp09Animation.playAnimation()
    }
}
