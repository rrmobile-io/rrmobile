package io.rrmobile.android.internal.drawing

import android.graphics.drawable.ClipDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.DrawableWrapper
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import android.graphics.drawable.RotateDrawable
import android.graphics.drawable.ScaleDrawable
import android.graphics.drawable.TransitionDrawable
import java.lang.reflect.Method

/**
 * What kind of drawable a drawable is, by its class: one that is read as it is, one that holds
 * others, or a picture, which is never asked to draw (feature spec 007, rule 14). Main thread only.
 */
internal class DrawableKinds {
    private val kinds = HashMap<Class<*>, Int>()
    private val wrapped = HashMap<Class<*>, Method?>()

    /** What kind of drawable this is, by its class: found once for each class. */
    fun kindOf(drawable: Drawable): Int =
        kinds.getOrPut(drawable.javaClass) {
            when {
                isPicture(drawable.javaClass) -> PICTURE

                drawable is RippleDrawable -> RIPPLE

                // A transition draws its two layers one over the other, each as far along as it is.
                drawable is TransitionDrawable -> CHANGES_CHILD

                drawable is LayerDrawable -> LAYERS

                drawable is ClipDrawable || drawable is ScaleDrawable || drawable is RotateDrawable -> CHANGES_CHILD

                drawable is DrawableWrapper -> WRAPPER

                named(drawable.javaClass, COMPAT_WRAPPERS) -> COMPAT_WRAPPER

                else -> OTHER
            }
        }

    /** True for a drawable that is a picture, or holds one, so that it is never asked to draw. */
    fun holdsPicture(
        drawable: Drawable,
        depth: Int,
    ): Boolean {
        if (depth > MAX_DEPTH) return true
        return when (kindOf(drawable)) {
            PICTURE -> {
                true
            }

            RIPPLE, LAYERS -> {
                (drawable as LayerDrawable).let { layers ->
                    (0 until layers.numberOfLayers).any { index -> layers.getDrawable(index)?.let { holdsPicture(it, depth + 1) } == true }
                }
            }

            WRAPPER -> {
                (drawable as DrawableWrapper).drawable?.let { holdsPicture(it, depth + 1) } == true
            }

            COMPAT_WRAPPER -> {
                wrappedBy(drawable)?.let { holdsPicture(it, depth + 1) } == true
            }

            CHANGES_CHILD -> {
                when (drawable) {
                    is LayerDrawable -> {
                        (0 until drawable.numberOfLayers).any { index ->
                            drawable.getDrawable(index)?.let { holdsPicture(it, depth + 1) } == true
                        }
                    }

                    is DrawableWrapper -> {
                        drawable.drawable?.let { holdsPicture(it, depth + 1) } == true
                    }

                    else -> {
                        true
                    }
                }
            }

            else -> {
                val current = drawable.current
                current !== drawable && holdsPicture(current, depth + 1)
            }
        }
    }

    private fun isPicture(type: Class<*>): Boolean = named(type, PICTURES)

    /** True when [type] or a class it extends has one of [names]. */
    private fun named(
        type: Class<*>,
        names: Set<String>,
    ): Boolean {
        var current: Class<*>? = type
        while (current != null && current != Drawable::class.java) {
            if (current.name in names) return true
            current = current.superclass
        }
        return false
    }

    /** The drawable inside one of AndroidX's wrapper drawables, which the app brings: its `getDrawable()`, called by name. */
    fun wrappedBy(wrapper: Drawable): Drawable? {
        val type = wrapper.javaClass
        val method =
            if (wrapped.containsKey(type)) {
                wrapped[type]
            } else {
                val found =
                    try {
                        type.getMethod("getDrawable")
                    } catch (_: Throwable) {
                        null
                    }
                wrapped[type] = found
                found
            }
        return try {
            method?.invoke(wrapper) as? Drawable
        } catch (_: Throwable) {
            null
        }
    }

    companion object {
        const val OTHER = 0
        const val PICTURE = 1
        const val RIPPLE = 2
        const val LAYERS = 3
        const val WRAPPER = 4
        const val COMPAT_WRAPPER = 5
        const val CHANGES_CHILD = 6

        const val MAX_DEPTH = 12

        /**
         * The drawables that are pictures (rule 14), by class name: some are newer than the oldest
         * Android the recorder runs on, and AndroidX's come with the app. Android gives an app no
         * path of a vector drawable, and drawing one would make it paint itself into a bitmap:
         * only [OneColorPictures] draws one, a copy, into a bitmap of its own.
         */
        private val PICTURES =
            setOf(
                "android.graphics.drawable.BitmapDrawable",
                "android.graphics.drawable.NinePatchDrawable",
                "android.graphics.drawable.VectorDrawable",
                "android.graphics.drawable.AnimatedVectorDrawable",
                "android.graphics.drawable.AnimatedImageDrawable",
                "android.graphics.drawable.PictureDrawable",
                "android.graphics.drawable.AdaptiveIconDrawable",
                "androidx.vectordrawable.graphics.drawable.VectorDrawableCompat",
                "androidx.vectordrawable.graphics.drawable.AnimatedVectorDrawableCompat",
            )

        /** AndroidX's own wrapper drawable, which is not the platform's. consumer-rules.pro keeps its name. */
        private val COMPAT_WRAPPERS = setOf("androidx.appcompat.graphics.drawable.DrawableWrapperCompat")
    }
}
