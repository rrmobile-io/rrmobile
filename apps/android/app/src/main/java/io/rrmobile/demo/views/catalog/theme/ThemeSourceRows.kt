package io.rrmobile.demo.views.catalog.theme

import android.graphics.drawable.BitmapDrawable
import android.util.DisplayMetrics
import android.util.TypedValue
import android.view.LayoutInflater
import androidx.appcompat.view.ContextThemeWrapper
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatThmBinding
import java.util.Locale

/**
 * THM-V01 to THM-V03: where a view's look comes from. A theme for one view, the four sources of
 * a style, and the resources the device picked.
 */
internal object ThemeSourceRows {

    fun bind(binding: ViewsCatThmBinding) {
        // THM-V01: a layout inflated in code, with a theme overlay put around the context.
        val wrapped = binding.thmV01.thmV01Wrapped
        val themed = ContextThemeWrapper(wrapped.context, R.style.ThemeOverlay_Rrmobile_Thm_Error)
        LayoutInflater.from(themed).inflate(R.layout.views_cat_thm_v01_wrapped, wrapped, true)

        // THM-V03: the bitmap of the density bucket the device picked, and the numbers.
        val row = binding.thmV03
        val metrics = row.root.context.resources.displayMetrics
        // The density of the file the device picked, before it was scaled to this screen.
        val picked = TypedValue()
        row.root.context.resources.getValue(R.drawable.views_cat_thm_v03_bucket, picked, true)
        val bitmap = (row.thmV03Bitmap.drawable as? BitmapDrawable)?.bitmap
        val size = 24 * picked.density / DisplayMetrics.DENSITY_MEDIUM
        row.thmV03Bucket.text = if (bitmap == null) {
            "No bitmap"
        } else {
            "From drawable-${bucket(picked.density)}: $size x $size px in the file, ${bitmap.width} x ${bitmap.height} px here, drawn 24 x 24 dp"
        }
        row.thmV03Density.text = String.format(
            Locale.US,
            "Density %.3f (%d dpi, %s): 1 dp is %.2f px. Font scale %.2f: 1 sp is %.2f px",
            metrics.density,
            metrics.densityDpi,
            bucket(metrics.densityDpi),
            metrics.density,
            row.root.context.resources.configuration.fontScale,
            TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 1f, metrics),
        )
    }

    /** The name of the density bucket nearest above [dpi], as resource folders name it. */
    private fun bucket(dpi: Int): String = when {
        dpi <= DisplayMetrics.DENSITY_MEDIUM -> "mdpi"
        dpi <= DisplayMetrics.DENSITY_HIGH -> "hdpi"
        dpi <= DisplayMetrics.DENSITY_XHIGH -> "xhdpi"
        dpi <= DisplayMetrics.DENSITY_XXHIGH -> "xxhdpi"
        else -> "xxxhdpi"
    }
}
