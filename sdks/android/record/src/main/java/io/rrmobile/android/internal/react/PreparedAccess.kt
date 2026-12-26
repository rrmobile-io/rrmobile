package io.rrmobile.android.internal.react

import android.text.Layout
import io.rrmobile.android.internal.text.PreparedText
import java.lang.reflect.Field
import java.lang.reflect.Method
import java.lang.reflect.Modifier

/**
 * Where a class of `PreparedLayoutTextView` keeps its `PreparedLayout`, and where that keeps
 * its `Layout`. Both are found by their types, not by their names: an app that is shrunk may
 * rename the members but keeps the two classes (rule 6). The few members that are found by
 * name are details that are left out where they are missing.
 */
internal class PreparedAccess private constructor(
    private val holder: Field,
    private val layout: Field,
    private val offset: Field?,
    private val maxLines: Field?,
    private val justification: Field?,
    private val text: Method?,
) {
    /** Reads [view]. Null when it holds no prepared layout yet. */
    fun read(
        view: Any,
        clips: () -> Boolean,
    ): PreparedText? {
        val prepared = holder.get(view) ?: return null
        val layout = layout.get(prepared) as? Layout ?: return null
        val offset = (offset?.get(prepared) as? Float)?.takeIf { !it.isNaN() } ?: 0f
        val most = (maxLines?.get(prepared) as? Int)?.takeIf { it > 0 } ?: 0
        // Android's justification mode for justified text, LineBreaker.JUSTIFICATION_MODE_INTER_WORD, is 1.
        val justified = (justification?.get(prepared) as? Int) == 1
        val whole =
            try {
                text?.invoke(view) as? CharSequence
            } catch (_: Throwable) {
                null
            }
        return PreparedText(layout, offset, most, justified, whole, clips())
    }

    companion object {
        /** How [type] keeps its text, or null when it lacks what these rules need (rule 1). */
        fun of(type: Class<*>): PreparedAccess? =
            try {
                find(type)
            } catch (_: Throwable) {
                null
            }

        private fun find(type: Class<*>): PreparedAccess? {
            val holder = fieldOf(type) { it.type.name == ReactNativeViews.PREPARED_LAYOUT } ?: return null
            val prepared = holder.type
            val layout = fieldOf(prepared) { Layout::class.java.isAssignableFrom(it.type) } ?: return null
            // Each is found by name, and the offset also as the one float the class has.
            val offset = named(prepared, "verticalOffset") ?: only(prepared, java.lang.Float.TYPE)
            return PreparedAccess(
                holder,
                layout,
                offset,
                named(prepared, "maximumNumberOfLines"),
                named(prepared, "justificationMode"),
                ReactNativeViews.method(type, "getText"),
            )
        }

        /** The first field of [type] or a class it extends that [matches], made readable. */
        private fun fieldOf(
            type: Class<*>,
            matches: (Field) -> Boolean,
        ): Field? {
            var current: Class<*>? = type
            while (current != null && current != Any::class.java) {
                for (field in current.declaredFields) {
                    if (Modifier.isStatic(field.modifiers) || !matches(field)) continue
                    field.isAccessible = true
                    return field
                }
                current = current.superclass
            }
            return null
        }

        private fun named(
            type: Class<*>,
            name: String,
        ): Field? = fieldOf(type) { it.name == name }

        /** The one field of [type] of the primitive [kind], or null when there is none or more than one. */
        private fun only(
            type: Class<*>,
            kind: Class<*>,
        ): Field? {
            val found = type.declaredFields.filter { !Modifier.isStatic(it.modifiers) && it.type == kind }
            return found.singleOrNull()?.apply { isAccessible = true }
        }
    }
}
