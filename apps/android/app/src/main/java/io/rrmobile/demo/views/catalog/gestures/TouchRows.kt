package io.rrmobile.demo.views.catalog.gestures

import android.content.ClipData
import android.content.ClipDescription
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Point
import android.graphics.PointF
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.DragEvent
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.PointerIcon
import android.view.View
import android.view.ViewConfiguration
import android.widget.Magnifier
import android.widget.TextView
import androidx.core.view.isVisible
import io.rrmobile.demo.databinding.ViewsCatGesBinding
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * The rows of the Gestures section that are made of ordinary views with listeners: taps and their
 * feedback (GES-01), three gestures on one view (GES-02), drag and drop (GES-08), focus and hover
 * (GES-09) and the magnifier (GES-10). It lives as long as the section's view: [destroy] it in
 * onDestroyView.
 */
internal class TouchRows(private val binding: ViewsCatGesBinding, private val state: GesturesState) {

    private val handler = Handler(Looper.getMainLooper())
    private var magnifier: Magnifier? = null

    init {
        bindTaps()
        bindThreeGestures()
        bindDragAndDrop()
        bindFocus()
        bindMagnifier()
    }

    fun destroy() {
        handler.removeCallbacksAndMessages(null)
        magnifier?.dismiss()
        magnifier = null
    }

    /** GES-01: one click listener on five blocks; a touch listener notes where each tap landed. */
    private fun bindTaps() {
        val row = binding.ges01
        val targets = listOf(
            row.ges01Ripple to "Ripple",
            row.ges01Borderless to "Borderless",
            row.ges01Masked to "Masked ripple",
            row.ges01Custom to "Outline",
            row.ges01None to "None",
        )
        val show = {
            val taps = state.taps
            row.ges01Taps.text =
                "Taps: ripple ${taps[0]}, borderless ${taps[1]}, masked ${taps[2]}, outline ${taps[3]}, none ${taps[4]}"
            row.ges01Last.text = state.lastTap
        }
        targets.forEachIndexed { index, (target, name) ->
            val at = PointF()
            target.setOnTouchListener { _, event ->
                if (event.actionMasked == MotionEvent.ACTION_UP) at.set(event.x, event.y)
                false
            }
            target.setOnClickListener { view ->
                state.taps[index]++
                state.lastTap = "Last tap: $name at ${view.dpText(at.x, at.y)}"
                show()
            }
        }
        show()
    }

    /**
     * GES-02: a click listener, a long-click listener and a GestureDetector on one view. The
     * click is reported once the double-tap time has passed without a second tap, and the
     * second tap of a double tap is kept from the view, so it is not also a click.
     */
    private fun bindThreeGestures() {
        val row = binding.ges02
        val target = row.ges02Target
        val at = PointF()
        var secondTap = false
        val show = { row.ges02Last.text = "Last gesture: ${state.lastGesture}. Gestures in all: ${state.gestures}" }
        val report = { kind: String, x: Float, y: Float ->
            state.lastGesture = "$kind at ${target.dpText(x, y)}"
            state.gestures++
            show()
        }
        var pendingTap: Runnable? = null
        val detector = GestureDetector(
            target.context,
            object : GestureDetector.SimpleOnGestureListener() {
                override fun onDoubleTap(e: MotionEvent): Boolean {
                    pendingTap?.let(handler::removeCallbacks)
                    pendingTap = null
                    secondTap = true
                    report("double tap", e.x, e.y)
                    return true
                }
            },
        )
        detector.setIsLongpressEnabled(false)
        target.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) at.set(event.x, event.y)
            detector.onTouchEvent(event)
            val keep = secondTap
            if (event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL) {
                secondTap = false
            }
            keep
        }
        target.setOnClickListener {
            val x = at.x
            val y = at.y
            val tap = Runnable {
                pendingTap = null
                report("tap", x, y)
            }
            pendingTap = tap
            handler.postDelayed(tap, ViewConfiguration.getDoubleTapTimeout().toLong())
        }
        target.setOnLongClickListener {
            report("long press", at.x, at.y)
            true
        }
        show()
    }

    /** GES-08: fruits dragged with startDragAndDrop into a basket with a View.OnDragListener. */
    private fun bindDragAndDrop() {
        val row = binding.ges08
        val showBasket = {
            row.ges08BasketText.text =
                if (state.basket.isEmpty()) "Basket" else "Basket: " + state.basket.joinToString(", ")
            row.ges08Count.text = "Fruits in the basket: ${state.basket.size}"
            row.ges08Empty.isVisible = state.basket.isNotEmpty()
        }
        val shadowColor = row.root.context.themeColor(MaterialR.attr.colorTertiary)
        listOf(row.ges08Apple, row.ges08Pear, row.ges08Plum).forEach { fruit ->
            fruit.setOnLongClickListener { view ->
                val name = (view as TextView).text.toString()
                val shadow = if (view === row.ges08Plum) CircleShadow(view, shadowColor) else View.DragShadowBuilder(view)
                view.startDragAndDrop(ClipData.newPlainText("fruit", name), shadow, null, 0)
            }
        }
        row.ges08Basket.setOnDragListener { basket, event ->
            when (event.action) {
                DragEvent.ACTION_DRAG_STARTED ->
                    event.clipDescription?.hasMimeType(ClipDescription.MIMETYPE_TEXT_PLAIN) == true
                DragEvent.ACTION_DRAG_ENTERED -> {
                    basket.isActivated = true
                    row.ges08BasketText.text = "Let go to drop it here"
                    true
                }
                DragEvent.ACTION_DRAG_EXITED -> {
                    basket.isActivated = false
                    showBasket()
                    true
                }
                DragEvent.ACTION_DROP -> {
                    val fruit = event.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.text?.toString()
                    if (fruit != null) state.basket += fruit
                    fruit != null
                }
                DragEvent.ACTION_DRAG_ENDED -> {
                    basket.isActivated = false
                    showBasket()
                    true
                }
                else -> true
            }
        }
        row.ges08Empty.setOnClickListener {
            state.basket.clear()
            showBasket()
        }
        showBasket()
    }

    /** GES-09: which box has the focus, and the pointer over B3. */
    private fun bindFocus() {
        val row = binding.ges09
        val plain = listOf(row.ges09A1, row.ges09A2, row.ges09A3, row.ges09B1, row.ges09B2, row.ges09B3)
        val rings = listOf(
            row.ges09RingA1, row.ges09RingA2, row.ges09RingA3, row.ges09RingB1, row.ges09RingB2, row.ges09RingB3,
        )
        var focused: String? = null
        val listener = View.OnFocusChangeListener { view, hasFocus ->
            val box = view as TextView
            val name = if (box in rings) "${box.text}, with a focus ring" else box.text.toString()
            if (hasFocus) focused = name else if (focused == name) focused = null
            row.ges09Focused.text = "Focused: ${focused ?: "none"}"
        }
        (plain + rings).forEach { it.onFocusChangeListener = listener }
        row.ges09FocusFirst.setOnClickListener { row.ges09A1.requestFocus() }

        val hover = row.ges09B3
        hover.pointerIcon = PointerIcon.getSystemIcon(hover.context, PointerIcon.TYPE_HAND)
        hover.setOnHoverListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_HOVER_ENTER, MotionEvent.ACTION_HOVER_MOVE -> {
                    view.isHovered = true
                    row.ges09Hover.text = "A pointer is over B3, at ${view.dpText(event.x, event.y)}"
                }
                MotionEvent.ACTION_HOVER_EXIT -> {
                    view.isHovered = false
                    row.ges09Hover.text = "No pointer over B3"
                }
            }
            true
        }
    }

    /** GES-10: the Magnifier widget over the picture, while a finger is on it. */
    private fun bindMagnifier() {
        val row = binding.ges10
        val picture = row.ges10Picture
        val context = picture.context
        magnifier = when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> Magnifier.Builder(picture)
                .setInitialZoom(2f)
                .setSize(context.dp(120), context.dp(72))
                .setCornerRadius(context.dp(12f))
                .build()
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P -> oldMagnifier(picture)
            else -> null
        }
        if (magnifier == null) row.ges10State.text = "No magnifier before Android 9"
        picture.setOnTouchListener { view, event ->
            val magnifier = magnifier ?: return@setOnTouchListener false
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE -> {
                    magnifier.show(event.x, event.y)
                    row.ges10State.text = "Magnifying around ${view.dpText(event.x, event.y)}"
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    magnifier.dismiss()
                    row.ges10State.text = "Not magnifying"
                }
            }
            true
        }
    }

    /** Android 9 has the magnifier, but not its builder. */
    @Suppress("DEPRECATION")
    private fun oldMagnifier(view: View): Magnifier? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) Magnifier(view) else null

    /** GES-08: the plum's dragged copy, a plain circle in the accent color. */
    private class CircleShadow(view: View, color: Int) : View.DragShadowBuilder(view) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }

        override fun onProvideShadowMetrics(outShadowSize: Point, outShadowTouchPoint: Point) {
            val size = view.height
            outShadowSize.set(size, size)
            outShadowTouchPoint.set(size / 2, size / 2)
        }

        override fun onDrawShadow(canvas: Canvas) {
            val radius = view.height / 2f
            canvas.drawCircle(radius, radius, radius, paint)
        }
    }
}
