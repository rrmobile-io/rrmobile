package io.rrmobile.demo.views.shop.details

import android.annotation.SuppressLint
import android.content.Context
import android.util.AttributeSet
import android.view.GestureDetector
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.databinding.ViewsShopDetailsPhotoBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.views.ui.loadImage
import kotlin.math.atan2
import kotlin.math.hypot

/** The pages of the photo pager (SCR-08): the product's photos, each one zoomable. */
internal class PhotoPagerAdapter(private val product: Product) : RecyclerView.Adapter<PhotoPagerAdapter.Holder>() {

    class Holder(val page: ViewsShopDetailsPhotoBinding) : RecyclerView.ViewHolder(page.root)

    private val photos = product.photos

    override fun getItemCount(): Int = photos.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsShopDetailsPhotoBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.page.shp07Photo.contentDescription = "${product.name}, photo ${position + 1} of ${photos.size}"
        holder.page.shp07Photo.loadImage(photos[position])
    }

    /** A photo that was swiped away comes back as it was at first. */
    override fun onViewAttachedToWindow(holder: Holder) = holder.page.root.reset()
}

/**
 * GES-06: holds one view and lets two fingers zoom, turn and move it; a double tap puts it back.
 * One finger moves it only while it is zoomed in, so a swipe still turns the page and a drag
 * still scrolls the screen until then.
 *
 * The view inside is the one that changes, not this one: the fingers are measured against a
 * frame that stays still.
 */
class ZoomablePhotoView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    private var zoom = 1f
    private var turn = 0f
    private var moveX = 0f
    private var moveY = 0f

    // Where the fingers were at the event before: their middle, and for two fingers how far
    // apart they were and at what angle.
    private var lastX = 0f
    private var lastY = 0f
    private var lastSpan = 0f
    private var lastAngle = 0f

    private val doubleTap = GestureDetector(
        context,
        object : GestureDetector.SimpleOnGestureListener() {
            override fun onDoubleTap(e: MotionEvent): Boolean {
                reset()
                return true
            }
        },
    )

    /** Puts the view back: not zoomed, not turned, not moved. */
    fun reset() {
        zoom = 1f
        turn = 0f
        moveX = 0f
        moveY = 0f
        show()
    }

    // A tap on the photo does nothing, so there is no click to report.
    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        doubleTap.onTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                // A zoomed photo keeps the finger; otherwise the pager and the page may take it.
                parent?.requestDisallowInterceptTouchEvent(zoom > 1f)
                follow(event, change = false)
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
                parent?.requestDisallowInterceptTouchEvent(true)
                follow(event, change = false)
            }
            MotionEvent.ACTION_POINTER_UP -> follow(event, change = false)
            MotionEvent.ACTION_MOVE -> follow(event, change = true)
        }
        return true
    }

    /**
     * Reads where the fingers are. With [change], the view zooms, turns and moves by as much as
     * they did since the event before. Without, the fingers on the screen have just changed, so
     * this only notes where they are.
     */
    private fun follow(event: MotionEvent, change: Boolean) {
        // A finger that is lifting is still in the event; it is left out.
        val lifting = if (event.actionMasked == MotionEvent.ACTION_POINTER_UP) event.actionIndex else -1
        var fingers = 0
        var sumX = 0f
        var sumY = 0f
        var firstX = 0f
        var firstY = 0f
        var secondX = 0f
        var secondY = 0f
        for (index in 0 until event.pointerCount) {
            if (index == lifting) continue
            val x = event.getX(index)
            val y = event.getY(index)
            when (fingers) {
                0 -> {
                    firstX = x
                    firstY = y
                }
                1 -> {
                    secondX = x
                    secondY = y
                }
            }
            sumX += x
            sumY += y
            fingers++
        }
        if (fingers == 0) return
        val x = sumX / fingers
        val y = sumY / fingers
        val two = fingers >= 2
        val span = if (two) hypot(secondX - firstX, secondY - firstY) else 0f
        val angle = if (two) Math.toDegrees(atan2(secondY - firstY, secondX - firstX).toDouble()).toFloat() else 0f

        if (change) {
            if (two) {
                if (lastSpan > 0f && span > 0f) zoom = (zoom * span / lastSpan).coerceIn(1f, MAX_ZOOM)
                // The shorter way round, when the angle passes from 180 to -180 degrees.
                var turned = angle - lastAngle
                if (turned > 180f) turned -= 360f
                if (turned < -180f) turned += 360f
                turn += turned
            }
            if (two || zoom > 1f) {
                moveX += x - lastX
                moveY += y - lastY
            }
            show()
        }
        lastX = x
        lastY = y
        lastSpan = span
        lastAngle = angle
    }

    private fun show() {
        val view = getChildAt(0) ?: return
        view.scaleX = zoom
        view.scaleY = zoom
        view.rotation = turn
        view.translationX = moveX
        view.translationY = moveY
    }

    private companion object {
        const val MAX_ZOOM = 4f
    }
}
