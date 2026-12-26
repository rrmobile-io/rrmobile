package io.rrmobile.android.internal.react

import android.text.Spanned
import io.rrmobile.android.internal.views.styleOf
import java.lang.reflect.Field
import java.lang.reflect.Modifier

/**
 * The lines React Native draws on a text itself (feature spec 010, rule 24). From 0.89 an
 * underline and a line through are spans that draw after the letters and change no paint, so the
 * paint of a piece of the text does not say it has them. Each keeps its color and how it is
 * drawn, which are read where the span has them. Main thread only.
 */
internal object ReactTextLines {
    private const val SPANS = "com.facebook.react.views.text.internal.span."
    private const val UNDERLINE = SPANS + "ReactUnderlineSpan"
    private const val STRIKE = SPANS + "ReactStrikethroughSpan"

    /** The lines on a piece of a text: [color] is transparent for the color of the letters. */
    class Lines(
        val underline: Boolean,
        val strike: Boolean,
        val color: Int,
        val style: String?,
    )

    private class Kind(
        val underline: Boolean,
        val color: Field?,
        val style: Field?,
    )

    /** The class every span that draws on the text is one of. Null in a release without it. */
    private val effect: Class<*>? by lazy {
        try {
            Class.forName(SPANS + "CanvasEffectSpan")
        } catch (_: Throwable) {
            null
        }
    }
    private val kinds = HashMap<Class<*>, Kind?>()

    /** True for a span of React Native's own. */
    fun isReacts(span: Any): Boolean = span.javaClass.name.startsWith(SPANS)

    /** Where the spans that draw on [text] next start or end after [from], and no further than [limit]. */
    fun next(
        text: Spanned,
        from: Int,
        limit: Int,
    ): Int {
        val type = effect ?: return limit
        return text.nextSpanTransition(from, limit, type).coerceAtMost(limit)
    }

    /** The lines drawn on [text] from [from] to [to], or null when there are none. */
    fun at(
        text: Spanned,
        from: Int,
        to: Int,
    ): Lines? {
        val type = effect ?: return null
        val spans = text.getSpans(from, to, type)
        if (spans.isEmpty()) return null
        var underline: Any? = null
        var strike: Any? = null
        for (span in spans) {
            val kind = kind(span.javaClass) ?: continue
            if (kind.underline) underline = span else strike = span
        }
        // Where both are drawn, the underline says how (specs/format/wireframes.md#for-text-and-inputs, rule 2).
        val look = underline ?: strike ?: return null
        val kind = kind(look.javaClass) ?: return null
        val color =
            try {
                kind.color?.getInt(look) ?: 0
            } catch (_: Throwable) {
                0
            }
        val style =
            try {
                styleOf((kind.style?.get(look) as? Enum<*>)?.name)
            } catch (_: Throwable) {
                null
            }
        return Lines(underline != null, strike != null, color, style)
    }

    /** How a line is drawn, from the name React Native gives it. A solid line is the format's default. */
    fun styleOf(name: String?): String? =
        when (name) {
            "DOUBLE" -> "double"
            "DOTTED" -> "dotted"
            "DASHED" -> "dashed"
            "WAVY" -> "wavy"
            else -> null
        }

    private fun kind(type: Class<*>): Kind? =
        kinds.getOrPut(type) {
            val underline =
                when (type.name) {
                    UNDERLINE -> true
                    STRIKE -> false
                    else -> return@getOrPut null
                }
            Kind(underline, field(type) { it.type == Int::class.javaPrimitiveType }, field(type) { it.type.isEnum })
        }

    private fun field(
        type: Class<*>,
        matches: (Field) -> Boolean,
    ): Field? =
        try {
            type.declaredFields.firstOrNull { !Modifier.isStatic(it.modifiers) && matches(it) }?.also { it.isAccessible = true }
        } catch (_: Throwable) {
            null
        }
}
