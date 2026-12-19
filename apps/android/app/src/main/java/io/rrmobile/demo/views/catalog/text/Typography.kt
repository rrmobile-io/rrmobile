package io.rrmobile.demo.views.catalog.text

import android.graphics.LinearGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.text.style.LeadingMarginSpan
import io.rrmobile.demo.databinding.ViewsCatTxt10Binding
import io.rrmobile.demo.databinding.ViewsCatTxt12Binding
import io.rrmobile.demo.databinding.ViewsCatTxtBinding
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * What TXT-10 and TXT-12 set in code: typefaces made with the Typeface class, and the three
 * decorations a layout cannot say with the theme's colors.
 */
internal class Typography(binding: ViewsCatTxtBinding) : TextPart {

    init {
        typefaces(binding.txt10)
        decoration(binding.txt12)
    }

    /** TXT-10: the same system families as above them in the row, set with a Typeface. */
    private fun typefaces(row: ViewsCatTxt10Binding) {
        row.txt10TypefaceSerif.typeface = Typeface.SERIF
        row.txt10TypefaceMonospaceBold.typeface = Typeface.create(Typeface.MONOSPACE, Typeface.BOLD)
        row.txt10TypefaceCondensedItalic.typeface = Typeface.create("sans-serif-condensed", Typeface.ITALIC)
        row.txt10TypefaceWeight.typeface = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            Typeface.create(Typeface.SANS_SERIF, 800, false)
        } else {
            Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
    }

    /** TXT-12: the shadow, the first-line indent and the gradient on the letters. */
    private fun decoration(row: ViewsCatTxt12Binding) {
        val context = row.root.context
        val accent = context.themeColor(MaterialR.attr.colorTertiary)
        val ink = context.themeColor(MaterialR.attr.colorOnSurface)

        // The same shadow as in the Compose row: 4 pixels down and to the side, blurred by 8.
        row.txt12Shadow.setShadowLayer(8f, 4f, 4f, accent)

        Styled(row.txt12Indent.text)
            .onParagraph(0, LeadingMarginSpan.Standard(context.sp(28f).roundToInt(), 0))
            .into(row.txt12Indent)

        // A shader on the paint fills the letters. It runs from the top of the first letter to
        // the bottom of the last one.
        val gradient = row.txt12Gradient
        gradient.paint.shader = LinearGradient(
            0f,
            0f,
            gradient.paint.measureText(gradient.text.toString()),
            gradient.textSize,
            accent,
            ink,
            Shader.TileMode.CLAMP,
        )
    }
}
