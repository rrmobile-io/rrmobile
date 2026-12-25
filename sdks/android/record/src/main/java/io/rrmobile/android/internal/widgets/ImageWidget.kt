package io.rrmobile.android.internal.widgets

import android.graphics.RectF
import android.view.View
import android.widget.ImageView
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots
import io.rrmobile.android.internal.views.ViewTraits

/** An `ImageView`: the picture it shows, in the box it is drawn in (feature spec 007, rules 27 and 28). */
internal object ImageWidget : Widget {
    private val drawn = RectF()

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is ImageView) return null
        val parts = ViewParts()
        val padLeft = view.paddingLeft.toFloat()
        val padTop = view.paddingTop.toFloat()
        val innerRight = (view.width - view.paddingRight).toFloat()
        val innerBottom = (view.height - view.paddingBottom).toFloat()
        if (innerRight <= padLeft || innerBottom <= padTop) return parts
        val drawable = view.drawable
        // With the image URL marker the image is known by its address (rule 36). A picture of
        // expo-image's is known by the address of the source it shows (feature spec 010, rule 27).
        val url =
            reading.marks.imageUrl(view)
                ?: if (drawable != null && reading.trait and ViewTraits.EXPO_IMAGE != 0) reading.react.expoImageUrl(view) else null
        val bounds = drawable?.bounds
        if (drawable == null || bounds == null || bounds.isEmpty) {
            // Nothing is shown yet. With the marker, the image is known by its address already:
            // it will fill the room the view has for it the way the scale type says.
            if (url != null) {
                val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, padLeft, padTop, innerRight, innerBottom)
                image.src = url
                when (view.scaleType) {
                    ImageView.ScaleType.CENTER_CROP -> {
                        image.put("fit", "cover")
                    }

                    ImageView.ScaleType.FIT_XY -> {
                        image.put("fit", "fill")
                    }

                    else -> {}
                }
                parts.main = image
            }
            return parts
        }

        // Where the scale type puts the drawable: its bounds, moved by the view's matrix, inside the padding.
        drawn.set(bounds)
        view.imageMatrix.mapRect(drawn)
        drawn.offset(padLeft, padTop)
        if (drawn.width() <= 0f || drawn.height() <= 0f) return parts
        // The part of it the view shows: the view cuts the picture off at its padding only when asked to.
        val crop = view.cropToPadding
        val left = maxOf(drawn.left, if (crop) padLeft else 0f)
        val top = maxOf(drawn.top, if (crop) padTop else 0f)
        val right = minOf(drawn.right, if (crop) innerRight else view.width.toFloat())
        val bottom = minOf(drawn.bottom, if (crop) innerBottom else view.height.toFloat())
        if (right <= left || bottom <= top) return parts
        val cut = left > drawn.left + EDGE || top > drawn.top + EDGE || right < drawn.right - EDGE || bottom < drawn.bottom - EDGE

        if (url != null) {
            val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, left, top, right, bottom)
            image.src = url
            image.put("fit", if (cut) "cover" else "fill")
            parts.main = image
            return parts
        }
        val scaleX = drawn.width() / bounds.width()
        val scaleY = drawn.height() / bounds.height()
        val shown = ArrayList<Wireframe>(1)
        if (reading
                .drawable(
                    view,
                    drawable,
                    true,
                    ViewSlots.IMAGE,
                    ViewSlots.MOST_IMAGE,
                    drawn.left - bounds.left * scaleX,
                    drawn.top - bounds.top * scaleY,
                    scaleX,
                    scaleY,
                    shown,
                    view.imageTintList,
                )
        ) {
            parts.leftOut = true
        }
        if (shown.size == 1) {
            val only = shown[0]
            if (cut) {
                only.x = reading.points(left)
                only.y = reading.points(top)
                only.width = reading.points(right - left)
                only.height = reading.points(bottom - top)
                reading.box(view, only)
            }
            if (only.type == Wireframe.TYPE_IMAGE) only.put("fit", if (cut) "cover" else "fill")
            parts.main = only
        } else if (shown.isNotEmpty()) {
            // A drawable of several layers: each is a part of the view.
            parts.behind = shown
        }
        return parts
    }

    /** How far apart, in pixels, two edges may be and still count as the same. */
    private const val EDGE = 0.75f
}
