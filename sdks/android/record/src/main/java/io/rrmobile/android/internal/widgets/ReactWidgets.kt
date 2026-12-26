package io.rrmobile.android.internal.widgets

import android.view.View
import android.widget.TextView
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots
import io.rrmobile.android.internal.views.ViewTraits

/**
 * React Native's text view of 0.89, `PreparedLayoutTextView`, which is no `TextView` and draws its
 * text itself: a text, as a `TextView` with the same layout is (feature spec 010, rules 5 to 8
 * and 11). The views inside it, such as a view inside the text, are read as its children.
 */
internal object ReactTextWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (reading.trait and ViewTraits.REACT_TEXT == 0) return null
        // A class that lacks what these rules read, and any failure, leaves the view to the native rules (rules 1 and 2).
        val access = reading.react.access(view) ?: return null
        val parts = ViewParts()
        val text = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
        val read =
            try {
                val prepared = reading.react.prepared(view, access)
                prepared != null && reading.texts.prepared(view, prepared, text, reading)
            } catch (_: Throwable) {
                return null
            }
        // Its drawing code draws the text, which is recorded as a text: it is not run (rule 8).
        // One with no prepared layout yet is a view with its box.
        parts.ownsDrawing = true
        if (read) {
            reading.box(view, text)
            text.mask = reading.textMask()
            parts.main = text
        }
        return parts
    }
}

/**
 * React Native's `ReactImageView`: an image with the view's box, as an image the recorder cannot
 * read is, known by the network address of its source when it has one. The pictures Fresco draws
 * in it are not read (feature spec 010, rule 18).
 */
internal object ReactImageWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (reading.trait and ViewTraits.REACT_IMAGE == 0) return null
        val parts = ViewParts()
        parts.ownsDrawing = true
        val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, 0f, 0f, view.width.toFloat(), view.height.toFloat())
        // With the image URL marker the image is known by its address (feature spec 007, rule 36);
        // without it, by the address of the source React Native shows (feature spec 010, rule 18).
        (reading.marks.imageUrl(view) ?: reading.react.imageUrl(view))?.let { image.src = it }
        // React Native's resizeMode, cover by default, as the wireframe's fit (feature spec 010, rule 18).
        reading.react.imageFit(view)?.let { image.put("fit", it) }
        parts.main = image
        return parts
    }
}
