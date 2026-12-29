package io.rrmobile.android.internal.recorder

import android.app.Application
import android.content.Context
import android.graphics.Rect
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.view.WindowInsets
import android.view.inputmethod.InputMethodManager
import io.rrmobile.android.internal.views.windowOnScreen

/** Sees the on-screen keyboard open, close, and change height or language. Main thread only. */
internal class KeyboardWatcher(
    private val application: Application,
    private val onChange: (visible: Boolean, height: Float, language: String?) -> Unit,
) {
    private var visible = false
    private var height = 0f
    private var language: String? = null
    private var askedAt = 0L
    private val location = IntArray(2)
    private val frame = Rect()

    /** Looks at the keyboard over the frontmost activity of [windows], and calls [onChange] when it is not as it was. */
    fun look(windows: List<View>) {
        val main = windows.lastOrNull { activityOf(it)?.window?.decorView === it } ?: return
        val insets = main.rootWindowInsets ?: return
        val pixels: Int
        if (Build.VERSION.SDK_INT >= 30) {
            pixels = if (insets.isVisible(WindowInsets.Type.ime())) insets.getInsets(WindowInsets.Type.ime()).bottom else 0
        } else {
            // Before Android 11 the system does not say where the keyboard is. It is what
            // covers the bottom of the window beyond the navigation bar.
            main.getWindowVisibleDisplayFrame(frame)
            windowOnScreen(main, location)
            val covered = location[1] + main.height - frame.bottom

            @Suppress("DEPRECATION")
            val bars = insets.stableInsetBottom
            pixels = if (covered - bars > main.height / 8) covered else 0
        }
        val visible = pixels > 0
        val height = Math.round(pixels / application.resources.displayMetrics.density * 10f) / 10f
        // Android does not say when the language changes, and the answer comes from another
        // process, so an open keyboard is asked about now and then and not at every look.
        val now = SystemClock.uptimeMillis()
        var language = this.language
        if (!visible) {
            language = null
        } else if (!this.visible || now - askedAt >= ASK_EVERY_MS) {
            askedAt = now
            language = currentLanguage()
        }
        if (visible == this.visible && height == this.height && language == this.language) return
        this.visible = visible
        this.height = height
        this.language = language
        onChange(visible, height, language)
    }

    private fun currentLanguage(): String? {
        val manager = application.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
        val subtype = manager?.currentInputMethodSubtype ?: return null

        // The older of the two. A keyboard can give only this one, as Gboard does in its built-in list.
        @Suppress("DEPRECATION")
        val locale = subtype.locale
        return languageOf(subtype.languageTag, locale)
    }

    internal companion object {
        private const val ASK_EVERY_MS = 500L
        private val TAG = Regex("[A-Za-z]{2,3}(-[A-Za-z0-9]{1,8})*")

        /** Tags that stand for no language, or for several. `zz` is the plain alphabet of some keyboards. */
        private val NO_LANGUAGE = setOf("zz", "und", "mul", "zxx")

        /** The language in what a keyboard says of itself, or null when that is none (feature spec 017, rule 30). */
        fun languageOf(
            tag: String?,
            locale: String? = null,
        ): String? {
            val name = if (tag.isNullOrEmpty()) locale?.replace('_', '-') else tag
            return name?.takeIf { TAG.matches(it) && it.substringBefore('-').lowercase() !in NO_LANGUAGE }
        }
    }
}
