package io.rrmobile.demo.views.catalog.overlays

import android.app.Dialog
import android.content.Context
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.View
import android.widget.TextView
import android.window.OnBackInvokedDispatcher
import androidx.activity.ComponentDialog
import androidx.activity.OnBackPressedCallback
import androidx.annotation.DrawableRes
import androidx.appcompat.content.res.AppCompatResources
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentManager
import io.rrmobile.demo.databinding.ViewsCatOvlBinding
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * What the rows of the Overlays section share while the section's view is on the screen: its
 * views, what the rows remember, and the windows that have to close with the page.
 *
 * Each row sets itself up with an extension function of this class, in the file that holds its
 * overlays.
 */
internal class OverlayRows(
    val fragment: OverlaysSectionFragment,
    val binding: ViewsCatOvlBinding,
    /**
     * What the rows keep while the section's view is away and when the activity is made again:
     * the choices made in an overlay, which the next one starts from.
     */
    val state: Bundle,
) {
    /** The activity, with its theme. */
    val context: Context get() = binding.root.context

    /** Where the overlays that are fragments are shown. They belong to the section. */
    val dialogs: FragmentManager get() = fragment.childFragmentManager

    /** False once the section's view is gone: a callback that comes late has nothing to write to. */
    var alive = true
        private set

    private val closers = mutableMapOf<String, () -> Unit>()

    /**
     * Writes what happened to a row's result line. The line keeps its text when the page is made
     * again, since the overlay it reports on is gone by then.
     */
    fun result(line: TextView, text: String) {
        if (!alive) return
        line.text = text
        state.remove(closedKey(line))
    }

    /**
     * A window the page made itself (a popup, a menu, a dialog with no fragment) is open.
     * [close] takes it away when the section's view is destroyed: such a window does not outlive
     * its activity. A later window with the same [name] takes the place of the earlier one.
     *
     * [closed] is what [line] says once the page is back, when the window was still open as the
     * page went away. The next result written to the line takes that away.
     */
    fun closeWithPage(name: String, line: TextView? = null, closed: String? = null, close: () -> Unit) {
        closers[name] = close
        if (line != null && closed != null) state.putString(closedKey(line), closed)
    }

    /** The page has the state of its views back: the lines of the windows it closed say so. */
    fun restored() {
        state.keySet().filter { it.startsWith(KEY_CLOSED) }.forEach { key ->
            binding.root.findViewById<TextView>(key.removePrefix(KEY_CLOSED).toInt())?.text = state.getString(key)
            state.remove(key)
        }
    }

    private fun closedKey(line: TextView): String = KEY_CLOSED + line.id

    /** The section's view is going away: closes the page's own windows. */
    fun destroy() {
        alive = false
        closers.values.forEach { it() }
        closers.clear()
    }

    /** An overlay that is a fragment of its own told what happened in it. */
    fun overlayResult(result: Bundle) {
        // What the overlay wants remembered: the next one starts from it.
        result.getBundle(RESULT_STATE)?.let(state::putAll)
        val line = when (result.getString(RESULT_LINE)) {
            LINE_ALERT -> binding.ovl01.ovl01Result
            LINE_APP_DIALOG -> binding.ovl02.ovl02Result
            LINE_MODAL_SHEET -> binding.ovl06.ovl06Result
            LINE_LIST_DIALOG -> binding.ovlV01.ovlV01Result
            LINE_PLATFORM_DIALOG -> binding.ovlV02.ovlV02Result
            LINE_SIDE_SHEET -> binding.ovlV03.ovlV03Result
            else -> return
        }
        result(line, result.getString(RESULT_TEXT).orEmpty())
    }
}

// What a line says after the page closed its window; the id of the line follows.
private const val KEY_CLOSED = "ovl_closed_"

/** The fragment result every overlay of the section reports with. */
internal const val OVERLAY_RESULT = "ovl_result"

private const val RESULT_LINE = "line"
private const val RESULT_TEXT = "text"
private const val RESULT_STATE = "state"

// The result lines an overlay that is a fragment can write to.
internal const val LINE_ALERT = "ovl_01"
internal const val LINE_APP_DIALOG = "ovl_02"
internal const val LINE_MODAL_SHEET = "ovl_06"
internal const val LINE_LIST_DIALOG = "ovl_v01"
internal const val LINE_PLATFORM_DIALOG = "ovl_v02"
internal const val LINE_SIDE_SHEET = "ovl_v03"

/**
 * Tells the section what happened in this overlay: [text] goes to the result line [line], and
 * [remember] into what the rows keep. The overlay is a fragment of the section, so the result
 * still arrives after the activity was made again under an open overlay.
 */
internal fun Fragment.reportOverlay(line: String, text: String, remember: Bundle? = null) {
    val result = Bundle()
    result.putString(RESULT_LINE, line)
    result.putString(RESULT_TEXT, text)
    if (remember != null) result.putBundle(RESULT_STATE, remember)
    parentFragmentManager.setFragmentResult(OVERLAY_RESULT, result)
}

/**
 * Runs [onBack] when Back is pressed or swiped while this dialog is open, in place of the
 * dialog's own answer to it. A dialog closes the same way for Back and for a tap outside it;
 * this is how a result line can tell the two apart.
 */
internal fun Dialog.onBack(onBack: () -> Unit) {
    if (this is ComponentDialog) {
        onBackPressedDispatcher.addCallback(
            this,
            object : OnBackPressedCallback(true) {
                override fun handleOnBackPressed() = onBack()
            },
        )
        return
    }
    // A dialog of the platform alone: the back callback where the system sends one, the key
    // where it still sends the key.
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT) { onBack() }
    }
    setOnKeyListener { _, code, event ->
        if (code == KeyEvent.KEYCODE_BACK && event.action == KeyEvent.ACTION_UP && !event.isCanceled) {
            onBack()
            true
        } else {
            false
        }
    }
}

/** How a dialog was closed when nothing in it was pressed. */
internal fun closedWithoutAnswer(back: Boolean): String =
    if (back) "closed without an answer, with Back" else "closed without an answer, by a tap outside"

/** One of the app's icons in the color a dialog's icon has. The icons are black with no tint of their own. */
internal fun dialogIcon(context: Context, @DrawableRes icon: Int): Drawable? =
    AppCompatResources.getDrawable(context, icon)?.mutate()?.apply {
        setTint(context.themeColor(MaterialR.attr.colorSecondary))
    }

/**
 * Keeps the window's insets away from [view] and what is inside it. A sheet or a snackbar adds
 * room for the system bars when it gets them; in a frame in the middle of the page there are no
 * bars to make room for.
 */
internal fun keepWindowInsetsOut(view: View) {
    ViewCompat.setOnApplyWindowInsetsListener(view) { _, _ -> WindowInsetsCompat.CONSUMED }
}
