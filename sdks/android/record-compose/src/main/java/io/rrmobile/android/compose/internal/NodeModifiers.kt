package io.rrmobile.android.compose.internal

import androidx.compose.ui.layout.ModifierInfo
import io.rrmobile.android.compose.MarkerElement
import io.rrmobile.android.compose.internal.drawing.DrawingCode
import io.rrmobile.android.compose.internal.drawing.DrawingReader

/** What the modifiers of one view say beside its style: its markers, its picture and its drawing code. */
internal class NodeModifiers {
    /** The markers of [MarkerElement], added up. */
    var marker = 0
        private set

    /** The address the app gave the picture. */
    var imageUrl: String? = null
        private set

    /** The modifier that paints a picture. */
    var painter: ModifierInfo? = null
        private set

    var drawingCode: ArrayList<DrawingCode>? = null
        private set

    companion object {
        private const val PAINTER = "androidx.compose.ui.draw.PainterElement"

        fun of(
            modifiers: List<ModifierInfo>,
            drawings: DrawingReader,
        ): NodeModifiers {
            val found = NodeModifiers()
            for ((index, info) in modifiers.withIndex()) {
                val modifier = info.modifier
                if (modifier is MarkerElement) {
                    found.marker = found.marker or modifier.control
                    if (modifier.url != null) found.imageUrl = modifier.url
                } else {
                    if (modifier.javaClass.name == PAINTER) {
                        if (found.painter == null) found.painter = info
                    } else if (drawings.isDrawing(modifier)) {
                        val code = found.drawingCode ?: ArrayList<DrawingCode>().also { found.drawingCode = it }
                        code.add(DrawingCode(index, modifier, info.coordinates))
                    }
                }
            }
            return found
        }
    }
}
