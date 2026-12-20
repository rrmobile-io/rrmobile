package io.rrmobile.demo.views.catalog.overlays

import android.content.Intent
import android.widget.Toast
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import com.google.android.material.snackbar.BaseTransientBottomBar
import com.google.android.material.snackbar.Snackbar

/*
 * OVL-13 and OVL-14: what shows over the page for a moment. A snackbar is a view of the page;
 * a toast, the share sheet and the keyboard are windows of the system.
 */

/** Compose's short snackbar stays this long; Material's own short one leaves after 1.5 seconds. */
private const val SHORT_MILLIS = 4000

/** What one snackbar shows. */
private class SnackbarRequest(
    val message: String,
    val action: String? = null,
    val indefinite: Boolean = false,
    val anchored: Boolean = false,
    val maxLines: Int = 2,
    /** How the result line names this snackbar. */
    val name: String = message,
)

/**
 * Shows the snackbars of OVL-13 one after the other. Material shows one snackbar at a time and
 * drops the one that waits when a third is asked for, so the page keeps its own queue.
 */
private class SnackbarQueue(private val rows: OverlayRows) {
    private val row = rows.binding.ovl13
    private val waiting = ArrayDeque<SnackbarRequest>()
    private var showing: Snackbar? = null

    fun show(request: SnackbarRequest) {
        waiting.addLast(request)
        if (showing == null) showNext()
    }

    /** Drops what waits and takes the snackbar on the screen away. */
    fun clear() {
        waiting.clear()
        showing?.dismiss()
    }

    private fun showNext() {
        val request = waiting.removeFirstOrNull() ?: return
        val duration = if (request.indefinite) Snackbar.LENGTH_INDEFINITE else SHORT_MILLIS
        val bar = Snackbar.make(row.ovl13Host, request.message, duration)
        // A press on the action closes the snackbar; the callback below says that it was pressed.
        if (request.action != null) bar.setAction(request.action) { }
        // One that never leaves by itself has a button that dismisses it.
        if (request.indefinite) bar.setCloseIconVisible(true)
        if (request.anchored) bar.setAnchorView(row.ovl13Anchor)
        bar.setTextMaxLines(request.maxLines)
        // The frame is in the middle of the page: no room is needed for the gesture bar.
        bar.setGestureInsetBottomIgnored(true)
        bar.addCallback(object : Snackbar.Callback() {
            override fun onDismissed(transientBottomBar: Snackbar, event: Int) {
                showing = null
                val how = when (event) {
                    BaseTransientBottomBar.BaseCallback.DISMISS_EVENT_ACTION -> "its action was tapped"
                    BaseTransientBottomBar.BaseCallback.DISMISS_EVENT_SWIPE -> "swiped away"
                    BaseTransientBottomBar.BaseCallback.DISMISS_EVENT_TIMEOUT -> "left by itself"
                    BaseTransientBottomBar.BaseCallback.DISMISS_EVENT_MANUAL -> "closed with its close button"
                    else -> "dismissed"
                }
                rows.result(row.ovl13Result, "${request.name}: $how")
                if (rows.alive) showNext()
            }
        })
        showing = bar
        bar.show()
        rows.closeWithPage("snackbars", row.ovl13Result, "${request.name}: gone with the page", ::clear)
    }
}

/** OVL-13: the buttons that show a snackbar in the row's frame. */
internal fun OverlayRows.setUpSnackbars() {
    val row = binding.ovl13
    keepWindowInsetsOut(row.ovl13Host)
    val queue = SnackbarQueue(this)

    row.ovl13Short.setOnClickListener { queue.show(SnackbarRequest("Added to your bag")) }
    row.ovl13Action.setOnClickListener { queue.show(SnackbarRequest("Removed from your bag", action = "Undo")) }
    row.ovl13Indefinite.setOnClickListener {
        queue.show(SnackbarRequest("You are offline", action = "Retry", indefinite = true))
    }
    row.ovl13Queue.setOnClickListener {
        queue.show(SnackbarRequest("First of three"))
        queue.show(SnackbarRequest("Second of three"))
        queue.show(SnackbarRequest("Third of three"))
    }
    row.ovl13Anchored.setOnClickListener { queue.show(SnackbarRequest("Free delivery over \$50", anchored = true)) }
    row.ovl13Long.setOnClickListener {
        queue.show(
            SnackbarRequest(
                "Order 1042 left the warehouse this morning. It arrives on Friday between 8 and 10 am at your home address.",
                action = "Track",
                maxLines = 4,
                name = "Order 1042",
            ),
        )
    }
}

/**
 * OVL-14: windows of the system: a toast, the permission dialog, the share sheet and the
 * keyboard. [askForCamera] asks for the camera permission; its answer comes to the section.
 */
internal fun OverlayRows.setUpSystemOverlays(askForCamera: () -> Unit) {
    val row = binding.ovl14
    val line = row.ovl14Result

    row.ovl14Toast.setOnClickListener {
        Toast.makeText(context, "A toast from the system", Toast.LENGTH_SHORT).show()
        result(line, "A toast was asked for")
    }
    row.ovl14Permission.setOnClickListener { askForCamera() }
    row.ovl14Share.setOnClickListener {
        val send = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_TEXT, "Linen Button Midi, from the demo shop")
        context.startActivity(Intent.createChooser(send, "Share a product"))
        result(line, "The share sheet was asked for")
    }
    row.ovl14Keyboard.setOnClickListener {
        row.ovl14Field.requestFocus()
        WindowCompat.getInsetsController(fragment.requireActivity().window, row.ovl14Field)
            .show(WindowInsetsCompat.Type.ime())
        result(line, "The keyboard was asked for")
    }
}
