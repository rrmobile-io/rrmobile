package io.rrmobile.demo.views.catalog.buttons

import android.os.Bundle
import io.rrmobile.demo.databinding.ViewsCatBtnV01Binding
import io.rrmobile.demo.databinding.ViewsCatBtnV02Binding
import io.rrmobile.demo.databinding.ViewsCatBtnV05Binding

/*
 * Rows BTN-V01, BTN-V02 and BTN-V05: the buttons of the platform that came before Material.
 * BTN-V03 only counts its taps, which the section does for it.
 */

/**
 * BTN-V01: the image buttons count their taps. Three are disabled here and not in the layout:
 * a view that is not a TextView does not read android:enabled.
 */
internal fun setUpImageButtons(row: ViewsCatBtnV01Binding, state: Bundle) {
    listOf(row.btnV01PlatformDisabled, row.btnV01AppcompatDisabled, row.btnV01StateDisabled).forEach { it.isEnabled = false }
    countTaps(row.root, row.btnV01Taps, state, "btnV01Taps")
}

/** BTN-V02: the four toggle buttons that can be pressed say whether they are on. */
internal fun setUpOldToggles(row: ViewsCatBtnV02Binding, state: Bundle) {
    val toggles = listOf(row.btnV02PlatformOn, row.btnV02PlatformOff, row.btnV02AppcompatOn, row.btnV02AppcompatOff)
    val checked = state.getBooleanArray(KEY_TOGGLES) ?: booleanArrayOf(true, false, true, false)
    state.putBooleanArray(KEY_TOGGLES, checked)
    fun show() {
        row.btnV02Checked.text = "Checked: " + checked.joinToString { if (it) "yes" else "no" }
    }
    toggles.forEachIndexed { index, toggle ->
        toggle.isChecked = checked[index]
        toggle.setOnCheckedChangeListener { _, isChecked ->
            checked[index] = isChecked
            show()
        }
    }
    show()
}

/**
 * BTN-V05: ZoomControls changes the zoom in steps of 10 between 50 and 200 percent, and switches
 * a button off at each end. ZoomButton counts its clicks: it clicks by itself, again and again,
 * while it is held down.
 */
@Suppress("DEPRECATION") // ZoomControls and ZoomButton are deprecated; they are shown on purpose.
internal fun setUpZoomButtons(row: ViewsCatBtnV05Binding, state: Bundle) {
    val controls = row.btnV05Controls
    fun showZoom() {
        val zoom = state.getInt(KEY_ZOOM, 100)
        row.btnV05Zoom.text = "Zoom: $zoom%"
        controls.setIsZoomInEnabled(zoom < 200)
        controls.setIsZoomOutEnabled(zoom > 50)
    }
    controls.setOnZoomInClickListener {
        state.putInt(KEY_ZOOM, (state.getInt(KEY_ZOOM, 100) + 10).coerceAtMost(200))
        showZoom()
    }
    controls.setOnZoomOutClickListener {
        state.putInt(KEY_ZOOM, (state.getInt(KEY_ZOOM, 100) - 10).coerceAtLeast(50))
        showZoom()
    }
    showZoom()

    fun showClicks() {
        row.btnV05Clicks.text = "Clicks: ${state.getInt(KEY_ZOOM_CLICKS)}"
    }
    // Five clicks a second while it is held. Left alone, it clicks once a second.
    row.btnV05Button.setZoomSpeed(200)
    row.btnV05Button.setOnClickListener {
        state.addOne(KEY_ZOOM_CLICKS)
        showClicks()
    }
    showClicks()
}

private const val KEY_TOGGLES = "btnV02Checked"
private const val KEY_ZOOM = "btnV05Zoom"
private const val KEY_ZOOM_CLICKS = "btnV05Clicks"
