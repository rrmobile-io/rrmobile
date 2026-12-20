package io.rrmobile.demo.views.shop.components

import android.content.Context
import android.util.AttributeSet
import android.view.Gravity
import android.view.LayoutInflater
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.widget.TextViewCompat
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopStepperBinding
import io.rrmobile.demo.views.shop.ShopStore

/**
 * A minus, number and plus stepper. The number slides up or down as it changes (ANI-02): it is a
 * TextSwitcher. Its parts have the IDs `stepper_minus`, `stepper_value` and `stepper_plus`.
 */
class QuantityStepperView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : LinearLayout(context, attrs) {

    private val binding = ViewsShopStepperBinding.inflate(LayoutInflater.from(context), this)

    /** Called with the new quantity when minus or plus is pressed. The owner then sets [quantity]. */
    var onChange: ((Int) -> Unit)? = null

    var max: Int = ShopStore.MAX_QUANTITY
        set(value) {
            field = value
            showButtons()
        }

    var quantity: Int = 1
        set(value) {
            if (value == field && shown) return
            val up = value > field
            field = value
            if (shown) {
                binding.stepperValue.setInAnimation(context, if (up) R.anim.views_slide_in_up else R.anim.views_slide_in_down)
                binding.stepperValue.setOutAnimation(context, if (up) R.anim.views_slide_out_up else R.anim.views_slide_out_down)
                binding.stepperValue.setText(value.toString())
            } else {
                binding.stepperValue.setCurrentText(value.toString())
                shown = true
            }
            showButtons()
        }

    private var shown = false

    init {
        orientation = HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        binding.stepperValue.setFactory {
            TextView(context).apply {
                TextViewCompat.setTextAppearance(this, textAppearance(com.google.android.material.R.attr.textAppearanceTitleMedium))
                gravity = Gravity.CENTER
            }
        }
        binding.stepperMinus.setOnClickListener { onChange?.invoke(quantity - 1) }
        binding.stepperPlus.setOnClickListener { onChange?.invoke(quantity + 1) }
        quantity = 1
    }

    private fun showButtons() {
        binding.stepperMinus.isEnabled = quantity > 1
        binding.stepperPlus.isEnabled = quantity < max
    }

    private fun textAppearance(attr: Int): Int {
        val value = android.util.TypedValue()
        context.theme.resolveAttribute(attr, value, true)
        return value.resourceId
    }
}
