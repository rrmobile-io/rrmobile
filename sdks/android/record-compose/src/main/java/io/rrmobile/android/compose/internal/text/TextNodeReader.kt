package io.rrmobile.android.compose.internal.text

import android.text.Layout
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorProducer
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.text.Paragraph
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.TextUnit
import io.rrmobile.android.internal.Reflection

/** What the text's own node knows about how the text was drawn. */
internal class DrawnText(
    /** The text is larger than its box. */
    val sticksOut: Boolean,
    /** The platform's own layout of the text. Null for a text of more than one paragraph. */
    val platform: Layout?,
    /** The area, in pixels, a brush is spread over: the size the text was laid out at. */
    val painted: Size,
)

/**
 * Reads what Compose's public API does not say about a text: the color a function gives it, the
 * size it was fitted to its box with, and how the screen drew it.
 */
internal class TextNodeReader(
    private val reflection: Reflection,
) {
    /** Material's `Text(color = { ... })` keeps the color as a function, outside the text style. */
    fun producedColor(modifiers: List<ModifierInfo>): Color? {
        for (info in modifiers) {
            val producer = reflection.get(info.modifier, "color") as? ColorProducer ?: continue
            return try {
                producer().takeIf { it.isSpecified }
            } catch (_: Throwable) {
                null
            }
        }
        return null
    }

    /** Which of [modifiers] sizes the text to fit its box. -1 when none does. */
    fun fittedBy(modifiers: List<ModifierInfo>): Int = modifiers.indexOfFirst { reflection.get(it.modifier, "autoSize") != null }

    /**
     * The size Compose chose for a text that is sized to fit its box (`autoSize`), read from the
     * layout its node keeps. The layout that Compose hands out carries the style as the app wrote
     * it. Unspecified where it cannot be read; the text then keeps the size the app wrote.
     */
    fun fittedSize(info: ModifierInfo): TextUnit {
        val node = reflection.get(info.coordinates, "layoutModifierNode") ?: return TextUnit.Unspecified
        // A text that can be selected is drawn by a node inside its own.
        val text = reflection.get(node, "delegate") ?: node
        val cache = reflection.get(text, "_layoutCache") ?: return TextUnit.Unspecified
        val layout = reflection.get(cache, "layoutCache") as? TextLayoutResult ?: return TextUnit.Unspecified
        return layout.layoutInput.style.fontSize
    }

    /** Null where Compose's private fields cannot be read. The text is then recorded in full. */
    fun drawn(modifiers: List<ModifierInfo>): DrawnText? {
        for (info in modifiers) {
            val node = reflection.get(info.coordinates, "layoutModifierNode") ?: continue
            val cache = reflection.get(reflection.get(node, "delegate") ?: node, "_layoutCache") ?: continue
            // A plain text keeps its one paragraph. A text with styles keeps a layout result.
            val plain = reflection.get(cache, "paragraph")
            if (plain != null) {
                val paragraph = plain as? Paragraph ?: return null
                return DrawnText(reflection.get(cache, "didOverflow") == true, platform(plain), Size(paragraph.width, paragraph.height))
            }
            val layout = reflection.get(cache, "layoutCache") as? TextLayoutResult ?: return null
            val paragraphs = reflection.get(layout.multiParagraph, "paragraphInfoList") as? List<*>
            val only = paragraphs?.singleOrNull()?.let { reflection.get(it, "paragraph") }
            val drawn = layout.multiParagraph
            return DrawnText(
                layout.didOverflowWidth || layout.size.height < drawn.height,
                only?.let { platform(it) },
                Size(drawn.width, drawn.height),
            )
        }
        return null
    }

    private fun platform(paragraph: Any): Layout? = reflection.get(paragraph, "layout")?.let { reflection.get(it, "layout") } as? Layout

    /**
     * The text as the screen showed it: what the platform's own layout of the text holds, up to
     * the end of its last line. That is where an ellipsis is, at whichever end, and where a text
     * of more lines than it may have stops. Compose hands out neither, and makes an ellipsis at
     * the start or in the middle in two different ways, by Android version.
     */
    fun shownText(
        platform: Layout?,
        maxLines: Int,
    ): String? {
        if (platform == null) return null
        return try {
            // Android can lay out a line more than the text may have.
            val lines = minOf(platform.lineCount, maxLines)
            if (lines <= 0) return null
            // Android puts a zero-width character where each letter behind an ellipsis was.
            platform.text
                .subSequence(0, platform.getLineEnd(lines - 1))
                .toString()
                .replace("\uFEFF", "")
        } catch (_: RuntimeException) {
            null
        }
    }
}
