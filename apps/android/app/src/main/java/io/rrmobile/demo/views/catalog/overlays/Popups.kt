package io.rrmobile.demo.views.catalog.overlays

import android.graphics.PixelFormat
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.PopupWindow
import androidx.appcompat.content.res.AppCompatResources
import androidx.appcompat.widget.TooltipCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnAttach
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvl03PopupBinding
import io.rrmobile.demo.databinding.ViewsCatOvl12TooltipBinding
import io.rrmobile.demo.databinding.ViewsCatOvlV06PanelBinding
import io.rrmobile.demo.views.ui.dp

/*
 * OVL-03, OVL-11, OVL-12 and OVL-V06: small windows the page opens itself: popups, tooltips and
 * a view added to the WindowManager. None of them is kept by a fragment, so each one closes
 * with the page.
 */

// Whether the panel of OVL-V06 is shown. The page adds it again when it is made again.
private const val KEY_PANEL = "ovl_v06_shown"

/** How long a tooltip that a button opened stays, as one opened by a long press does. */
private const val TOOLTIP_MILLIS = 1500L

/**
 * The layout direction for the content of a window the page opens. A new window does not get
 * the direction of the page's views; the activity's configuration has it.
 */
private val OverlayRows.windowDirection: Int get() = context.resources.configuration.layoutDirection

/** OVL-03: the buttons that show a PopupWindow. */
internal fun OverlayRows.setUpPopups() {
    val row = binding.ovl03
    row.ovl03Toggle.setOnClickListener { anchor ->
        showPopup("The popup under the button", "A popup anchored to its button", focusable = true) {
            it.showAsDropDown(anchor, 0, context.dp(4))
        }
    }
    row.ovl03AtLocation.setOnClickListener {
        showPopup("The popup in the middle", "A popup at a place on the screen: its middle", focusable = true) {
            it.showAtLocation(binding.root, Gravity.CENTER, 0, 0)
        }
    }
    row.ovl03NoFocus.setOnClickListener { anchor ->
        showPopup("The popup with no focus", "A popup that takes no focus: Back goes to the page", focusable = false) {
            it.showAsDropDown(anchor, 0, context.dp(4))
        }
    }
}

/**
 * Shows one PopupWindow with a rounded background, a shadow and an animation of its own.
 * [focusable] says whether the popup takes the focus, and with it Back.
 */
private fun OverlayRows.showPopup(name: String, text: String, focusable: Boolean, show: (PopupWindow) -> Unit) {
    val line = binding.ovl03.ovl03Result
    val content = ViewsCatOvl03PopupBinding.inflate(LayoutInflater.from(context))
    content.root.layoutDirection = windowDirection
    content.ovl03PopupText.text = text
    content.ovl03PopupClose.isVisible = !focusable

    // The popup gets the width of its content as a number: right to left, a popup that wraps
    // its content is placed as if it had no width, past the edge of its anchor.
    content.root.measure(View.MeasureSpec.UNSPECIFIED, View.MeasureSpec.UNSPECIFIED)
    val popup = PopupWindow(content.root, content.root.measuredWidth, ViewGroup.LayoutParams.WRAP_CONTENT, focusable)
    // The background's outline is the shape of the popup's shadow.
    popup.setBackgroundDrawable(AppCompatResources.getDrawable(context, R.drawable.views_cat_ovl_popup_bg))
    popup.elevation = context.dp(6f)
    popup.animationStyle = R.style.Animation_Rrmobile_Ovl_Popup
    popup.isOutsideTouchable = true

    // A popup closes the same way for Back and for a touch outside it. The touch is seen here.
    var how = if (focusable) "with Back" else "by the page"
    popup.setTouchInterceptor { view, event ->
        val outside = event.actionMasked == MotionEvent.ACTION_OUTSIDE ||
            (event.actionMasked == MotionEvent.ACTION_DOWN && !event.isInside(view))
        if (outside) how = "by a tap outside"
        false
    }
    content.ovl03PopupClose.setOnClickListener {
        how = "with its button"
        popup.dismiss()
    }
    popup.setOnDismissListener { result(line, "$name was closed $how") }

    show(popup)
    result(line, "$name is open")
    closeWithPage("popup", line, "$name was closed with the page") {
        popup.setOnDismissListener(null)
        popup.dismiss()
    }
}

private fun MotionEvent.isInside(view: View): Boolean = x >= 0 && x < view.width && y >= 0 && y < view.height

/** OVL-11: the platform's tooltip on two icons and on a toolbar action. */
internal fun OverlayRows.setUpTooltips() {
    val row = binding.ovl11
    val line = row.ovl11Result

    // The second icon has its tooltip from android:tooltipText in the layout.
    TooltipCompat.setTooltipText(row.ovl11PlainAnchor, "Add to favorites")

    // A long press shows the tooltip after this listener says it did not use the press.
    row.ovl11PlainAnchor.setOnLongClickListener {
        result(line, "Tooltip shown: Add to favorites, set with TooltipCompat")
        false
    }
    row.ovl11XmlAnchor.setOnLongClickListener {
        result(line, "Tooltip shown: Size guide, set in the layout")
        false
    }
    row.ovl11PlainShow.setOnClickListener { showTooltipOf(row.ovl11PlainAnchor, "Add to favorites") }
    row.ovl11XmlShow.setOnClickListener { showTooltipOf(row.ovl11XmlAnchor, "Size guide") }

    // The toolbar makes the view of its action once it is laid out, and gives it its title as
    // a tooltip.
    row.ovl11Toolbar.doOnLayout { toolbar ->
        toolbar.findViewById<View>(R.id.ovl_11_action)?.setOnLongClickListener {
            result(line, "Tooltip shown: Share, the title of the toolbar's action")
            false
        }
    }
    row.ovl11ActionShow.setOnClickListener {
        row.ovl11Toolbar.findViewById<View>(R.id.ovl_11_action)?.let { showTooltipOf(it, "Share") }
    }
}

/**
 * Shows the tooltip of [anchor] as a long press does. A tooltip leaves when the finger that
 * opened it is lifted; here no finger is on the view, so it is taken away after the same time
 * by setting the text again.
 */
private fun showTooltipOf(anchor: View, text: String) {
    anchor.performLongClick()
    anchor.postDelayed({
        TooltipCompat.setTooltipText(anchor, null)
        TooltipCompat.setTooltipText(anchor, text)
    }, TOOLTIP_MILLIS)
}

/** OVL-12: a tooltip the app builds itself: a card in a PopupWindow, above its anchor. */
internal fun OverlayRows.setUpOwnTooltip() {
    val row = binding.ovl12
    var open: PopupWindow? = null

    fun show() {
        if (open != null) return
        val content = ViewsCatOvl12TooltipBinding.inflate(LayoutInflater.from(context))
        content.root.layoutDirection = windowDirection
        // Measured first: the popup needs its size as numbers to be placed above its anchor.
        content.root.measure(View.MeasureSpec.UNSPECIFIED, View.MeasureSpec.UNSPECIFIED)
        val popup = PopupWindow(content.root, content.root.measuredWidth, ViewGroup.LayoutParams.WRAP_CONTENT, false)
        popup.isOutsideTouchable = true
        popup.animationStyle = R.style.Animation_Rrmobile_Ovl_Popup

        var how = "by a tap outside"
        content.ovl12Action.setOnClickListener {
            how = "with its button"
            popup.dismiss()
        }
        popup.setOnDismissListener {
            open = null
            result(row.ovl12Result, "Tooltip: hidden, $how")
        }

        // Above the anchor, with their start edges in line; below it when there is no room above.
        val anchor = row.ovl12Anchor
        val height = content.root.measuredHeight
        val place = IntArray(2).also(anchor::getLocationInWindow)
        val top = ViewCompat.getRootWindowInsets(anchor)?.getInsets(WindowInsetsCompat.Type.systemBars())?.top ?: 0
        val above = place[1] - height >= top
        popup.showAsDropDown(anchor, 0, if (above) -(anchor.height + height) else 0, Gravity.START)

        open = popup
        result(row.ovl12Result, "Tooltip: showing")
        closeWithPage("own-tooltip", row.ovl12Result, "Tooltip: hidden, with the page") {
            popup.setOnDismissListener(null)
            popup.dismiss()
        }
    }

    row.ovl12Anchor.setOnLongClickListener {
        show()
        true
    }
    row.ovl12Show.setOnClickListener { show() }
}

/** OVL-V06: a panel the app adds to the WindowManager itself, as a sub-window of the activity. */
internal fun OverlayRows.setUpWindowPanel() {
    val row = binding.ovlV06
    val manager = fragment.requireActivity().windowManager
    var panel: View? = null

    fun remove() {
        panel?.let(manager::removeViewImmediate)
        panel = null
    }

    fun add() {
        if (panel != null) return
        val content = ViewsCatOvlV06PanelBinding.inflate(LayoutInflater.from(context))
        content.root.layoutDirection = windowDirection
        content.ovlV06PanelRemove.setOnClickListener {
            remove()
            state.putBoolean(KEY_PANEL, false)
            result(row.ovlV06Result, "The panel is not shown: removed with its own button")
        }
        // Under the top bar, at the end edge. A sub-window is placed inside its activity's window.
        val bars = ViewCompat.getRootWindowInsets(binding.root)?.getInsets(WindowInsetsCompat.Type.systemBars())
        val params = WindowManager.LayoutParams(
            ViewGroup.LayoutParams.WRAP_CONTENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_PANEL,
            // Touches beside the panel and the keys go on to the page.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            // The window manager does not turn "end" into a side for a window added like this.
            gravity = Gravity.TOP or Gravity.getAbsoluteGravity(Gravity.END, windowDirection)
            x = context.dp(8)
            y = (bars?.top ?: 0) + context.dp(72)
            token = binding.root.windowToken
            title = "Catalog panel"
        }
        try {
            manager.addView(content.root, params)
            panel = content.root
            state.putBoolean(KEY_PANEL, true)
            result(row.ovlV06Result, "The panel is shown")
        } catch (_: WindowManager.BadTokenException) {
            // The activity's window is not there to hold a sub-window.
            result(row.ovlV06Result, "The panel is not shown: the window could not be added")
        }
    }

    row.ovlV06Add.setOnClickListener { add() }
    row.ovlV06Remove.setOnClickListener {
        if (panel == null) return@setOnClickListener
        remove()
        state.putBoolean(KEY_PANEL, false)
        result(row.ovlV06Result, "The panel is not shown")
    }
    // The panel went away with the page it was added from. It is added again once the page
    // is in its window.
    if (state.getBoolean(KEY_PANEL)) binding.root.doOnAttach { if (alive) add() }
    closeWithPage("window-panel") { remove() }
}
