package io.rrmobile.android.internal.recorder

import android.app.Application
import android.graphics.Rect
import android.os.Build
import android.view.View
import android.view.WindowInsets

/** Sees the on-screen keyboard open, close and change height. Main thread only. */
internal class KeyboardWatcher(
    private val application: Application,
    private val onChange: (visible: Boolean, height: Float) -> Unit,
) {
    private var visible = false
    private var height = 0f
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
            main.getLocationOnScreen(location)
            val covered = location[1] + main.height - frame.bottom

            @Suppress("DEPRECATION")
            val bars = insets.stableInsetBottom
            pixels = if (covered - bars > main.height / 8) covered else 0
        }
        val visible = pixels > 0
        val height = Math.round(pixels / application.resources.displayMetrics.density * 10f) / 10f
        if (visible == this.visible && height == this.height) return
        this.visible = visible
        this.height = height
        onChange(visible, height)
    }
}
