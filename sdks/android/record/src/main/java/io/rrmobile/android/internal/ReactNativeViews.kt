package io.rrmobile.android.internal

import android.text.Layout
import android.text.Spanned
import android.view.View
import java.lang.reflect.Field
import java.lang.reflect.Method
import java.lang.reflect.Modifier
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

/**
 * The text a `PreparedLayoutTextView` draws: the [layout] it draws, [verticalOffset] pixels
 * below its padding (rule 7), and the whole text its `getText()` returns.
 */
internal class PreparedText(
    val layout: Layout,
    val verticalOffset: Float,
    /** The most lines the text may have, or 0 for any number. */
    val maxLines: Int,
    /** True when the text is justified. */
    val justified: Boolean,
    val whole: CharSequence?,
    /** True when the view's overflow cuts the text off at its padding. */
    val clips: Boolean,
)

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
