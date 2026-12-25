package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import io.rrmobile.android.internal.InlineSlot

/** What the last reading of one text found, and what it depended on. */
internal class KeptText(
    val text: String?,
    val modifiers: Array<Any>,
    val size: IntSize,
    val density: Float,
    val fontScale: Float,
    val direction: LayoutDirection,
    /** The style without the color, when the color comes from a function. */
    val style: Map<String, Any?>,
    val colorIsProduced: Boolean,
    /** Which modifier sizes the text to fit its box, or -1, and the size that was read from it. */
    val fittedBy: Int,
    val fittedSize: TextUnit,
    /** The text as the screen showed it, when the device cut it short. */
    val shown: String?,
    val lineBreaks: List<Int>?,
    val spans: List<Map<String, Any?>>?,
    val slots: List<InlineSlot>?,
) {
    fun holdsFor(
        text: String?,
        modifiers: List<ModifierInfo>,
        node: LayoutInfo,
    ): Boolean {
        if (text != this.text || modifiers.size != this.modifiers.size || node.coordinates.size != size) return false
        if (node.density.density != density || node.density.fontScale != fontScale || node.layoutDirection != direction) return false
        for (index in modifiers.indices) {
            val modifier = modifiers[index].modifier
            val kept = this.modifiers[index]
            if (modifier !== kept && modifier != kept) return false
        }
        return true
    }
}
