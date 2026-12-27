package io.rrmobile.android.internal.views

import android.graphics.drawable.Drawable
import android.view.View
import android.webkit.WebView
import io.rrmobile.android.InputKind
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.ViewPart
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.drawing.DrawableReader
import io.rrmobile.android.internal.drawing.Inside
import io.rrmobile.android.internal.drawing.Piece
import io.rrmobile.android.internal.drawing.ViewDrawingReader
import io.rrmobile.android.internal.events.Changes
import io.rrmobile.android.internal.react.ReactNativeViews
import io.rrmobile.android.internal.react.ReactSvgDrawings
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.text.ViewTextReader
import io.rrmobile.android.internal.toPoints

/**
 * What the walk knows about the view it is reading, and the readers it shares with its widgets.
 * One object serves every view: the fields about "this view" change as the walk moves on, so a
 * widget reads them before it returns and keeps none of them.
 */
internal class ViewReading(
    val ids: IdRegistry,
    val density: Float,
    private val rules: PrivacyRules,
    val marks: ViewMarks,
    val drawables: DrawableReader,
    val texts: ViewTextReader,
    val drawings: ViewDrawingReader,
    val traits: ViewTraits,
    /** The recorded web views this reading found, and whether each one is blocked. */
    val webViews: MutableMap<WebView, Boolean>,
    /** Reads React Native's own views (feature spec 010). */
    val react: ReactNativeViews,
    /** Reads the shapes of react-native-svg (feature spec 010, rules 29 to 31). */
    val svgs: ReactSvgDrawings,
) {
    /** What holds for this view about masking: its own marker, or the nearest one around it. */
    var scope = Wireframe.MASK_DEFAULT

    /** The markers on this view itself: bits of [ViewMarks]. */
    var markers = 0

    /** What the selectors and keywords say about this view's identifier: bits of [PrivacyRules]. */
    var flags = 0

    var identifier: String? = null

    /** What this view's class says about it: bits of [ViewTraits]. */
    var trait = 0

    /** Which reading of the UI this is, counted from the walker's first. */
    var walk = 0

    /**
     * The editor whose hint the view around it draws as a label, as Material's text field does
     * (feature spec 007, rule 30). The label is recorded there, so the editor records no hint.
     * Set by the widget of the view around it, which is read first.
     */
    var labelled: View? = null

    private val pieces = ArrayList<Piece>(4)

    /** Changes to the value of this view, when it is an input, are not recorded. */
    val ignored: Boolean
        get() = markers and ViewMarks.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0

    /**
     * Whether a text of this view is masked (specs/api/privacy.md, "Which control wins"). With
     * [keywords] off, the keywords of the view's identifier do not count: a hint inside an input
     * is a label, and the identifier names the input.
     */
    fun textMask(keywords: Boolean = true): Int =
        when {
            scope != Wireframe.MASK_DEFAULT -> scope
            keywords && flags and PrivacyRules.KEYWORD != 0 -> Wireframe.MASK_ALWAYS
            else -> Wireframe.MASK_DEFAULT
        }

    /** Whether the value of this view, an input of [kind], is masked. */
    fun inputMask(
        kind: InputKind?,
        password: Boolean,
    ): Int =
        when {
            // Only an unmask marker on the password input itself unmasks it.
            password -> {
                if (markers and (ViewMarks.MASK or ViewMarks.UNMASK) ==
                    ViewMarks.UNMASK
                ) {
                    Wireframe.MASK_NEVER
                } else {
                    Wireframe.MASK_ALWAYS
                }
            }

            scope != Wireframe.MASK_DEFAULT -> {
                scope
            }

            rules.masksInput(kind) -> {
                Wireframe.MASK_ALWAYS
            }

            else -> {
                Wireframe.MASK_NEVER
            }
        }

    /** Pixels to points, rounded to one decimal place. */
    fun points(pixels: Float): Float = toPoints(pixels, density)

    /**
     * A wireframe for a part of [view]: the rectangle, in the view's pixels, is its box. [slot]
     * is the part's number in [ViewSlots], which gives it the same ID at every reading.
     */
    fun part(
        view: View,
        slot: Int,
        type: String,
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
    ): Wireframe {
        val wireframe = Wireframe(ids.part(view, slot), type, points(left), points(top), points(right - left), points(bottom - top))
        wireframe.box = ViewPart(view, left, top, right, bottom)
        wireframe.ownerIdentifier = identifier
        return wireframe
    }

    /** Gives [wireframe], a part of [view] that a reader placed in points, its box in pixels. */
    fun box(
        view: View,
        wireframe: Wireframe,
    ) {
        val left = wireframe.x * density
        val top = wireframe.y * density
        wireframe.box = ViewPart(view, left, top, left + wireframe.width * density, top + wireframe.height * density)
    }

    /**
     * Whether a picture of this view may be recorded with its pixels: not in a masked view
     * (feature spec 005, rule 11). Inside a blocked view nothing is read.
     */
    val inline: Boolean get() = scope != Wireframe.MASK_ALWAYS

    /**
     * Reads [drawable] and adds what it shows to [out] as parts of [view], from back to front
     * (feature spec 007, rules 11 to 14): a plain box as a `view` with its style, a drawing as an
     * image with `vector`, a small vector drawable in one color as an image with its PNG
     * (feature spec 005, rule 16), and, with [pictures], any other picture as an image with
     * neither.
     *
     * The drawable's own space is moved by ([dx], [dy]) pixels and scaled by [scaleX] and [scaleY]
     * to where the view draws it. The parts get the slots from [slot] on, at most [most] of them.
     * [tint] is the tint the view gives the drawable, where it has one. True when the drawable
     * drew something and nothing of it could be recorded.
     */
    fun drawable(
        view: View,
        drawable: Drawable,
        pictures: Boolean,
        slot: Int,
        most: Int,
        dx: Float,
        dy: Float,
        scaleX: Float,
        scaleY: Float,
        out: MutableList<Wireframe>,
        tint: Any? = null,
    ): Boolean {
        pieces.clear()
        drawables.read(drawable, pieces, pictures, inline, scaleX, scaleY, tint)
        for (index in 0 until minOf(pieces.size, most)) {
            val piece = pieces[index]
            val left = dx + piece.left * scaleX
            val top = dy + piece.top * scaleY
            val style = piece.style
            val part =
                part(
                    view,
                    slot + index,
                    if (style != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_IMAGE,
                    left,
                    top,
                    left + piece.width * scaleX,
                    top + piece.height * scaleY,
                )
            if (style != null) {
                part.style = if (scaleX == 1f) style else scaled(style, scaleX)
            } else if (piece.vector != null) {
                part.put("vector", piece.vector)
                part.drawn = true
                // The drawing is stretched to the box it is drawn in.
                if (scaleX != scaleY) part.put("fit", "fill")
            } else if (piece.src != null) {
                // The PNG was made as large as the picture is drawn: the box is its place.
                part.put("src", piece.src)
                part.put("fit", "fill")
            }
            out.add(part)
        }
        if (pieces.size > most) cut = true
        pieces.clear()
        return drawables.leftOut
    }

    /** True when the last call of [drawable] had more to record than it was given slots for. */
    private var cut = false

    /**
     * Reads a drawable that is part of how a control looks, as [drawable] does, and tells whether
     * all of it was recorded: a control that shows something the recorder cannot read holds
     * nothing, and the replay draws a control of its own (feature spec 007, rule 25). What was
     * read is added to [out] either way.
     */
    fun look(
        view: View,
        drawable: Drawable,
        slot: Int,
        most: Int,
        dx: Float,
        dy: Float,
        out: MutableList<Wireframe>,
        tint: Any? = null,
    ): Boolean {
        cut = false
        val from = out.size
        drawable(view, drawable, true, slot, most, dx, dy, 1f, 1f, out, tint)
        if (cut || drawables.incomplete) return false
        // A picture is an image with nothing in it, unless it was recorded with its pixels.
        for (index in from until out.size) {
            val part = out[index]
            if (part.type == Wireframe.TYPE_IMAGE && part.props?.get("vector") == null && part.props?.get("src") == null) return false
        }
        return true
    }

    /** The style of a box that the view draws larger or smaller than the drawable is. */
    private fun scaled(
        style: MutableMap<String, Any?>,
        scale: Float,
    ): MutableMap<String, Any?> {
        for (key in SIZES) {
            when (val value = style[key]) {
                is Float -> style[key] = round1(value * scale)
                is List<*> -> style[key] = value.map { if (it is Float) round1(it * scale) else it }
            }
        }
        return style
    }

    private companion object {
        val SIZES = arrayOf("borderRadius", "borderWidth")
    }
}
