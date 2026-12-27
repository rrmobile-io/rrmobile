package io.rrmobile.android.internal.react

import android.graphics.Canvas
import android.graphics.Path
import android.view.View
import android.view.ViewGroup
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.drawing.PlatformPaths
import java.lang.ref.WeakReference
import java.lang.reflect.Field
import java.lang.reflect.Method
import java.util.WeakHashMap

/**
 * Reads the shapes of react-native-svg (feature spec 010, rules 29 to 31). Its `SvgView` draws
 * them into a bitmap of its own and gives Android that, so its `onDraw` tells nothing. The code
 * that fills the bitmap, `drawChildren`, runs into the recorder's canvas instead, which writes
 * the shapes down and draws nothing.
 *
 * The library makes a new bitmap when it draws anew, and keeps the old one until then. So the
 * shapes are read once for each bitmap, however often the screen is read.
 *
 * Read through reflection, as all of React Native is (rule 1). Main thread only.
 */
internal class ReactSvgDrawings(
    private val density: Float,
    private val longest: Int,
    /** Whether the app blocks a view inside an `<Svg>`. */
    private val blocks: (View) -> Boolean,
) {
    private class Access(
        val draw: Method,
        val bitmap: Field,
        val canvas: Field?,
    )

    private class Kept {
        var bitmap = WeakReference<Any>(null)
        var drawing: Map<String, Any?>? = null
        var leftOut = false
        var failures = 0
    }

    private val canvas by lazy(LazyThreadSafetyMode.NONE) { RecordingCanvas(PlatformPaths, longest) }
    private val paints = ReactSvgPaints()
    private val accesses = HashMap<Class<*>, Access?>()
    private val pathFields = HashMap<Class<*>, Field?>()
    private val kept = WeakHashMap<View, Kept>()

    /** True when the last call of [read] found a drawing of which nothing can be recorded. */
    var leftOut = false
        private set

    /** The drawing of [view], a view of the class [SVG], in its box, or null. */
    fun read(view: View): Map<String, Any?>? {
        // An `<Svg>` inside another is drawn by the outer one.
        val inside =
            view.parent
                ?.javaClass
                ?.name
                ?.startsWith(PACKAGE) == true
        val shows = !inside && view.width >= 1 && view.height >= 1
        // The library draws its shapes all at once, so none is recorded when one is blocked. This is
        // asked every time: what the app blocks can change with nothing drawn anew.
        leftOut = shows && holdsBlocked(view)
        if (!shows || leftOut) return null
        val access = accesses.getOrPut(view.javaClass) { accessOf(view.javaClass) }
        val known = kept.getOrPut(view) { Kept() }
        val isRead = access != null && known.failures < MAX_FAILURES && refresh(view, access, known)
        leftOut = !isRead || known.leftOut
        return if (isRead) known.drawing else null
    }

    /** Reads the drawing anew when the library drew anew. False when it cannot be read. */
    private fun refresh(
        view: View,
        access: Access,
        known: Kept,
    ): Boolean =
        try {
            val bitmap = access.bitmap.get(view)
            if (bitmap == null || known.bitmap.get() !== bitmap) {
                if (cutsToLetters(view)) {
                    // The letters cannot be left out of such a clip, so nothing of the drawing is recorded.
                    known.drawing = null
                    known.leftOut = true
                } else {
                    run(view, access, known)
                }
                known.bitmap = WeakReference(bitmap)
            }
            true
        } catch (_: Throwable) {
            known.failures++
            known.bitmap = WeakReference(null)
            false
        }

    private fun run(
        view: View,
        access: Access,
        into: Kept,
    ) {
        into.drawing = null
        into.leftOut = true
        // The letters of a text are drawn as shapes. They are not recorded as such: a text could
        // then not be masked (rule 30). Each text keeps the path it draws, so that path is known.
        val before = ArrayList<Path?>(0)
        letters(view, before)
        canvas.reset(density, view.width, view.height, tints = true, ofView = true)
        canvas.skipped = before.takeIf { it.isNotEmpty() }
        canvas.shaded = { path, paint -> paints.first(view, path, paint) }
        val was = access.canvas?.get(view)
        try {
            access.draw.invoke(view, canvas)
        } finally {
            canvas.skipped = null
            canvas.shaded = null
            // The library asks the canvas it drew on last how large it is.
            access.canvas?.set(view, was)
        }
        val drawn = canvas.result()
        // A mask or another way to mix colors, which a drawing has no word for.
        if (canvas.mixed) return
        if (before.isNotEmpty()) {
            // A text that made its path anew drew one that was not known.
            val after = ArrayList<Path?>(before.size)
            letters(view, after)
            if (after.size != before.size || after.indices.any { after[it] !== before[it] }) return
        }
        into.drawing = drawn.behind
        into.leftOut = drawn.leftOut && drawn.behind == null
    }

    /** Whether a view inside [view] is blocked. */
    private fun holdsBlocked(view: View): Boolean =
        view is ViewGroup &&
            (0 until view.childCount).any { index -> view.getChildAt(index)?.let { blocks(it) || holdsBlocked(it) } == true }

    /**
     * Whether [svg] holds a `<ClipPath>` made of a text: what it cuts would have the outline of the
     * letters (rule 30). A `<Use>` in one may stand for any text of the `<Svg>`.
     */
    private fun cutsToLetters(svg: View): Boolean {
        val all = listOf(svg)
        val clips = found(CLIPS, all)
        return found(TEXTS, clips).isNotEmpty() || (found(USES, clips).isNotEmpty() && found(TEXTS, all).isNotEmpty())
    }

    /** The views in [views], themselves included, whose class or a class it extends is one of [names]. */
    private fun found(
        names: Set<String>,
        views: List<View>,
        into: MutableList<View> = ArrayList(0),
    ): List<View> {
        for (view in views) {
            if (generateSequence<Class<*>>(view.javaClass) { it.superclass }.any { it.name in names }) into.add(view)
            if (view is ViewGroup) found(names, List(view.childCount, view::getChildAt), into)
        }
        return into
    }

    /** The path each text inside [view] draws, null for one that has none. */
    private fun letters(
        view: View,
        out: MutableList<Path?>,
    ) {
        val type = view.javaClass
        if (type.name == LETTERS) {
            val field = pathFields.getOrPut(type) { ReactNativeViews.fieldNamed(type, "mPath") } ?: throw NoSuchFieldException("mPath")
            out.add(field.get(view) as Path?)
        }
        if (view is ViewGroup) for (index in 0 until view.childCount) view.getChildAt(index)?.let { letters(it, out) }
    }

    private fun accessOf(type: Class<*>): Access? =
        try {
            val svg = generateSequence<Class<*>>(type) { it.superclass }.first { it.name == SVG }
            val draw = svg.getDeclaredMethod("drawChildren", Canvas::class.java).apply { isAccessible = true }
            val bitmap = ReactNativeViews.fieldNamed(svg, "mBitmap") ?: throw NoSuchFieldException("mBitmap")
            Access(draw, bitmap, ReactNativeViews.fieldNamed(svg, "mCanvas"))
        } catch (_: Throwable) {
            null
        }

    companion object {
        private const val PACKAGE = "com.horcrux.svg."

        /** The view of an `<Svg>`. */
        const val SVG: String = PACKAGE + "SvgView"

        /** The view of a `<TSpan>` or of the letters of a `<Text>`. */
        private const val LETTERS = PACKAGE + "TSpanView"

        private val TEXTS = setOf(PACKAGE + "TextView", LETTERS)
        private val CLIPS = setOf(PACKAGE + "ClipPathView")
        private val USES = setOf(PACKAGE + "UseView")

        private const val MAX_FAILURES = 3
    }
}
