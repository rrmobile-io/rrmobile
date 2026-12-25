package io.rrmobile.android.internal.text

import android.graphics.Typeface

/**
 * Tells which of the four font families a typeface is: the system's font for `sans-serif`,
 * `serif`, `monospace` or `cursive`, upright, bold, italic or both (feature spec 007, rule 16).
 * Android hands out the same typeface each time it is asked for one of these, so a typeface is
 * looked up by what it is. Any other font, such as one the app brings, has no family here.
 */
internal object SystemTypefaces {
    private val families: Map<Typeface, String> by lazy {
        val map = HashMap<Typeface, String>()
        // sans-serif comes last: a device that lacks one of the others answers with its default font.
        for (family in arrayOf("cursive", "monospace", "serif", "sans-serif")) {
            for (style in 0..3) {
                try {
                    map[Typeface.create(family, style)] = family
                } catch (_: Throwable) {
                }
            }
        }
        map[Typeface.MONOSPACE] = "monospace"
        map[Typeface.SERIF] = "serif"
        map[Typeface.SANS_SERIF] = "sans-serif"
        map[Typeface.DEFAULT] = "sans-serif"
        map[Typeface.DEFAULT_BOLD] = "sans-serif"
        map
    }

    fun family(typeface: Typeface?): String? = if (typeface == null) "sans-serif" else families[typeface]
}
