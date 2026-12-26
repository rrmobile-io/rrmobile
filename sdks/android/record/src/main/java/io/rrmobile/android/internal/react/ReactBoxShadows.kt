package io.rrmobile.android.internal.react

import java.lang.reflect.Field

/**
 * The box shadows React Native draws outside a view's box (feature spec 010, rule 25). Each is a
 * drawable of React Native's own that keeps its color, how far it is moved, its blur and its
 * spread, in points; they are read where the drawable has them. Main thread only.
 */
internal object ReactBoxShadows {
    private const val OUTSET = "com.facebook.react.uimanager.drawable.OutsetBoxShadowDrawable"

    /** A shadow as CSS has a `box-shadow`, in points. */
    class Shadow(
        val color: Int,
        val offsetX: Float,
        val offsetY: Float,
        val blur: Float,
        val spread: Float,
    )

    private class Fields(
        val color: Field,
        val offsetX: Field,
        val offsetY: Field,
        val blur: Field,
        val spread: Field,
    )

    private val fields = HashMap<Class<*>, Fields?>()

    /** The shadow [drawable] draws, or null when it is no outer box shadow of React Native's or lacks a member. */
    fun outset(drawable: Any): Shadow? {
        val type = drawable.javaClass
        val found = fields.getOrPut(type) { if (type.name == OUTSET) find(type) else null } ?: return null
        return try {
            Shadow(
                found.color.getInt(drawable),
                found.offsetX.getFloat(drawable),
                found.offsetY.getFloat(drawable),
                found.blur.getFloat(drawable),
                found.spread.getFloat(drawable),
            ).takeIf { it.offsetX.isFinite() && it.offsetY.isFinite() && it.blur.isFinite() && it.spread.isFinite() }
        } catch (_: Throwable) {
            null
        }
    }

    private fun find(type: Class<*>): Fields? {
        fun field(
            name: String,
            kind: Class<*>?,
        ): Field? =
            try {
                type.getDeclaredField(name).takeIf { it.type == kind }?.also { it.isAccessible = true }
            } catch (_: Throwable) {
                null
            }
        val float = Float::class.javaPrimitiveType
        return Fields(
            field("shadowColor", Int::class.javaPrimitiveType) ?: return null,
            field("offsetX", float) ?: return null,
            field("offsetY", float) ?: return null,
            field("blurRadius", float) ?: return null,
            field("spread", float) ?: return null,
        )
    }
}
