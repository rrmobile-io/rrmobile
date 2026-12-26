package io.rrmobile.android.internal.react

import android.view.View
import io.rrmobile.android.internal.text.PreparedText
import io.rrmobile.android.internal.views.ViewTraits
import java.lang.reflect.Field
import java.lang.reflect.Method
import java.util.WeakHashMap

/**
 * Reads the views React Native draws itself (feature spec 010): its text view of 0.89, whose
 * text is no `TextView`, the overflow of its view group, and the tag it gives every view.
 *
 * The recorder does not depend on React Native and does not link to it (rule 1). Its views are
 * told by class name ([ViewTraits]), and what is read of them is read through reflection, looked
 * up once for each class. A class that lacks a member, and any failure, makes the view one that
 * is read by the native rules (rule 2). Main thread only.
 */
internal class ReactNativeViews {
    private val texts = HashMap<Class<*>, PreparedAccess?>()
    private val overflows = HashMap<Class<*>, Method?>()
    private val imageSources = HashMap<Class<*>, Field?>()
    private val sourceTexts = HashMap<Class<*>, Method?>()
    private val scaleTypes = HashMap<Class<*>, Field?>()
    private val expoPlaceholders = HashMap<Class<*>, Field?>()
    private val expoSources = HashMap<Class<*>, Field?>()
    private val expoUris = HashMap<Class<*>, Method?>()

    /** The tag each React Native view had at the last reading (rules 21 and 22). */
    private val tags = WeakHashMap<View, Int>()

    /**
     * True when [view], a React Native view, has another tag than at the last reading: React
     * Native handed it out again for another element, and it is recorded as a new view (rule 22).
     */
    fun retagged(view: View): Boolean {
        val now = view.id
        val before = tags[view]
        if (before == now) return false
        tags[view] = now
        return before != null
    }

    /**
     * True when [view], a `ReactViewGroup`, clips its children to its box: its `getOverflow()`
     * says `hidden` or `scroll` (rule 17). False when it cannot be read.
     */
    fun clipsChildren(view: View): Boolean = clips(view, overflows)

    /**
     * How [view], a `PreparedLayoutTextView`, keeps the text it draws (rules 5 and 6). Null when
     * its class lacks what these rules read: the view is then read by the native rules (rule 1).
     */
    fun access(view: View): PreparedAccess? = texts.getOrPut(view.javaClass) { PreparedAccess.of(view.javaClass) }

    /**
     * The text [view] draws, read with [access]. Null when it has no prepared layout yet. A
     * failure is thrown, for the caller to read the view by the native rules (rule 2).
     */
    fun prepared(
        view: View,
        access: PreparedAccess,
    ): PreparedText? = access.read(view) { clips(view, overflows) }

    /**
     * How the picture [view], a `ReactImageView`, shows fills its box: the `fit` of the scale type
     * its `resizeMode` gave it (rule 18). Null for `contain`, and when it cannot be read.
     */
    fun imageFit(view: View): String? =
        try {
            val type = view.javaClass
            val field = if (scaleTypes.containsKey(type)) scaleTypes[type] else fieldNamed(type, "scaleType").also { scaleTypes[type] = it }
            fitOf(field?.get(view))
        } catch (_: Throwable) {
            null
        }

    /**
     * The network address of the picture [view], a `ReactImageView`, shows: the `source` of the
     * `imageSource` React Native chose for it, when that is an http or https address (rule 18).
     * Null for a picture of the app's own, such as a resource or a file, and when it cannot be read.
     */
    fun imageUrl(view: View): String? =
        try {
            val type = view.javaClass
            val field =
                if (imageSources.containsKey(type)) {
                    imageSources[type]
                } else {
                    fieldNamed(type, "imageSource").also {
                        imageSources[type] = it
                    }
                }
            val source = field?.get(view)
            if (source == null) {
                null
            } else {
                val kind = source.javaClass
                val getter =
                    if (sourceTexts.containsKey(kind)) {
                        sourceTexts[kind]
                    } else {
                        method(kind, "getSource").also {
                            sourceTexts[kind] = it
                        }
                    }
                networkAddress(getter?.invoke(source) as? String)
            }
        } catch (_: Throwable) {
            null
        }

    /**
     * The network address of the picture [view], an `ExpoImageView` of expo-image, shows (rule 27):
     * the first of the `sources` of the `ExpoImageViewWrapper` it is in that is an http or https
     * address. The wrapper keeps its image views in a layout of its own, so it is the view around
     * the view around [view]. Null while the view shows a placeholder, for a picture of the app's
     * own, and when it cannot be read.
     */
    fun expoImageUrl(view: View): String? =
        try {
            val type = view.javaClass
            val placeholder =
                if (expoPlaceholders.containsKey(type)) {
                    expoPlaceholders[type]
                } else {
                    fieldNamed(type, "isPlaceholder").also {
                        expoPlaceholders[type] = it
                    }
                }
            val around = view.parent
            val wrapper = if (around != null && named(around.javaClass, EXPO_IMAGE_WRAPPER)) around else around?.parent
            if (wrapper == null || placeholder?.getBoolean(view) == true || !named(wrapper.javaClass, EXPO_IMAGE_WRAPPER)) {
                null
            } else {
                val kind = wrapper.javaClass
                val field =
                    if (expoSources.containsKey(kind)) {
                        expoSources[kind]
                    } else {
                        fieldNamed(kind, "sources").also {
                            expoSources[kind] = it
                        }
                    }
                var found: String? = null
                for (source in field?.get(wrapper) as? List<*> ?: emptyList<Any?>()) {
                    if (source == null) continue
                    val of = source.javaClass
                    val getter = if (expoUris.containsKey(of)) expoUris[of] else method(of, "getUri").also { expoUris[of] = it }
                    found = networkAddress(getter?.invoke(source)?.toString())
                    if (found != null) break
                }
                found
            }
        } catch (_: Throwable) {
            null
        }

    companion object {
        const val PREPARED_TEXT = "com.facebook.react.views.text.PreparedLayoutTextView"
        const val PREPARED_LAYOUT = "com.facebook.react.views.text.PreparedLayout"
        const val VIEW_GROUP = "com.facebook.react.views.view.ReactViewGroup"
        const val IMAGE = "com.facebook.react.views.image.ReactImageView"

        /** expo-image's image view, an `ImageView` Glide draws in, and the view it is in, which keeps its sources (rule 27). */
        const val EXPO_IMAGE = "expo.modules.image.ExpoImageView"
        const val EXPO_IMAGE_WRAPPER = "expo.modules.image.ExpoImageViewWrapper"

        /** Whether [type], or a class it extends, has the name [name]. */
        fun named(
            type: Class<*>,
            name: String,
        ): Boolean {
            var current: Class<*>? = type
            while (current != null && current != Any::class.java) {
                if (current.name == name) return true
                current = current.superclass
            }
            return false
        }

        /** Every class of React Native's own is in this package. */
        const val PACKAGE = "com.facebook.react."

        private fun clips(
            view: Any,
            cache: HashMap<Class<*>, Method?>,
        ): Boolean {
            val type = view.javaClass
            val method = if (cache.containsKey(type)) cache[type] else method(type, "getOverflow").also { cache[type] = it }
            return try {
                overflowClips(method?.invoke(view))
            } catch (_: Throwable) {
                false
            }
        }

        /**
         * Whether an overflow value clips: `hidden` or `scroll`. `ReactViewGroup` answers with a
         * string, and `PreparedLayoutTextView` with an enum whose names are the same.
         */
        fun overflowClips(value: Any?): Boolean {
            val name = value?.toString() ?: return false
            return name.equals("hidden", ignoreCase = true) || name.equals("scroll", ignoreCase = true)
        }

        /**
         * The wireframe's `fit` for a Fresco scale type, told by its name: `center_crop`, React
         * Native's `cover`, is `cover`, and `fit_xy`, its `stretch` and `repeat`, is `fill`. Null for
         * the others, which are drawn as `contain`.
         */
        fun fitOf(scaleType: Any?): String? {
            if (scaleType == null) return null
            val name = scaleType.toString().lowercase() + " " + scaleType.javaClass.simpleName.lowercase()
            return when {
                "center_crop" in name || "centercrop" in name -> "cover"
                "fit_xy" in name || "fitxy" in name -> "fill"
                else -> null
            }
        }

        /** [text] when it is an http or https address with a host, or null. */
        fun networkAddress(text: String?): String? {
            if (text.isNullOrEmpty()) return null
            return try {
                val uri = java.net.URI(text)
                val scheme = uri.scheme?.lowercase()
                if ((scheme == "http" || scheme == "https") && !uri.host.isNullOrEmpty()) text else null
            } catch (_: Throwable) {
                null
            }
        }

        /** The field [name] of [type] or of a class it extends, made readable, or null. */
        fun fieldNamed(
            type: Class<*>,
            name: String,
        ): Field? {
            var current: Class<*>? = type
            while (current != null && current != Any::class.java) {
                val found =
                    try {
                        current.getDeclaredField(name)
                    } catch (_: Throwable) {
                        null
                    }
                if (found != null) {
                    return try {
                        found.apply { isAccessible = true }
                    } catch (_: Throwable) {
                        null
                    }
                }
                current = current.superclass
            }
            return null
        }

        /** A public method of [type] with no parameters, or null. */
        fun method(
            type: Class<*>,
            name: String,
        ): Method? =
            try {
                type.getMethod(name).apply { isAccessible = true }
            } catch (_: Throwable) {
                null
            }
    }
}
