package io.rrmobile.demo.views.catalog.selection

import android.content.Context
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import androidx.annotation.ColorInt
import androidx.annotation.DrawableRes
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSelV04ItemBinding

/**
 * A disc with one letter on it: the avatar of an input chip (SEL-09). It is the same as the
 * avatar the Compose catalog draws in its input chips.
 */
internal class InitialDrawable(
    private val letter: String,
    @ColorInt disc: Int,
    @ColorInt ink: Int,
) : Drawable() {

    private val discPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = disc }
    private val inkPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ink
        textAlign = Paint.Align.CENTER
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
    }

    override fun draw(canvas: Canvas) {
        val radius = minOf(bounds.width(), bounds.height()) / 2f
        canvas.drawCircle(bounds.exactCenterX(), bounds.exactCenterY(), radius, discPaint)
        // The letter is half as tall as the disc, and sits in its middle.
        inkPaint.textSize = radius
        val baseline = bounds.exactCenterY() - (inkPaint.ascent() + inkPaint.descent()) / 2f
        canvas.drawText(letter, bounds.exactCenterX(), baseline, inkPaint)
    }

    override fun setAlpha(alpha: Int) {
        discPaint.alpha = alpha
        inkPaint.alpha = alpha
        invalidateSelf()
    }

    override fun setColorFilter(colorFilter: ColorFilter?) {
        discPaint.colorFilter = colorFilter
        inkPaint.colorFilter = colorFilter
        invalidateSelf()
    }

    @Deprecated("Deprecated in Java", ReplaceWith("PixelFormat.TRANSLUCENT", "android.graphics.PixelFormat"))
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
}

/**
 * The rows of the spinner with a row layout of the app (SEL-V04): an icon and a text. The same
 * layout shows the chosen row in the spinner and every row of its list.
 */
internal class DeliveryAdapter(context: Context) :
    ArrayAdapter<DeliveryAdapter.Option>(context, R.layout.views_cat_sel_v04_item, R.id.sel_v04_item_text, Options) {

    /** One way to get an order. A spinner shows an item as its `toString`. */
    class Option(private val label: String, @param:DrawableRes val icon: Int) {
        override fun toString(): String = label
    }

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View =
        super.getView(position, convertView, parent).also { withIcon(it, position) }

    override fun getDropDownView(position: Int, convertView: View?, parent: ViewGroup): View =
        super.getDropDownView(position, convertView, parent).also { withIcon(it, position) }

    private fun withIcon(row: View, position: Int) {
        ViewsCatSelV04ItemBinding.bind(row).selV04ItemIcon.setImageResource(Options[position].icon)
    }

    private companion object {
        val Options = listOf(
            Option("Standard delivery", R.drawable.ic_local_shipping),
            Option("Express delivery", R.drawable.ic_send),
            Option("Pick up in store", R.drawable.ic_store),
        )
    }
}
