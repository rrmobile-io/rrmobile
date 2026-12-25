package io.rrmobile.android.internal

import android.graphics.drawable.Drawable
import android.view.View
import android.webkit.WebView
import android.widget.AbsSeekBar
import android.widget.CalendarView
import android.widget.Checkable
import android.widget.DatePicker
import android.widget.EditText
import android.widget.NumberPicker
import android.widget.RatingBar
import android.widget.Spinner
import android.widget.TimePicker
import io.rrmobile.android.InputKind

/**
 * How the views of some classes are recorded: a text, an input, an image, content with no
 * structure.
 *
 * The walk ([TreeWalker]) records what every view has: its box, its background and foreground,
 * the views inside it, and the privacy controls. A widget adds what a view of its classes shows
 * between its background and the views inside it. The walk asks its widgets in order and takes
 * the first that knows the view, so a widget for a class comes before the widget for a class it
 * extends.
 *
 * To record a class in a way of its own, write a widget and add it to [TreeWalker.widgets].
 */
internal interface Widget {
    /**
     * Reads [view]. [wireframe] is the view's own wireframe: a `view` in the view's bounds, with
     * its ID and identifier set. A widget that makes the view itself something else, such as a
     * placeholder, changes [wireframe]: its type and its properties. What the view shows in a box
     * of its own, such as a text inside padding, goes into the parts it returns. Null when this
     * widget does not know the view.
     *
     * [reading] holds what the walk found out about this view, and is only good until [read]
     * returns: the walk uses it again for the next view.
     */
    fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts?
}

/**
 * What a view shows of its own, as wireframes placed in the view: `x` and `y` are measured from
 * the view's top left corner, in points.
 */
internal class ViewParts {
    /**
     * The one thing the view shows, when it shows one: its text or its picture, in the box that
     * is drawn in. When the view shows nothing else, this is recorded as the view itself, with
     * the view's ID and identifier (feature spec 007, rule 7). Otherwise it is a part like any other.
     */
    var main: Wireframe? = null

    /** Parts drawn before the views inside, from back to front: under [main]. */
    var behind: ArrayList<Wireframe>? = null

    /** Parts drawn over the views inside, from back to front. */
    var over: ArrayList<Wireframe>? = null

    /**
     * Parts drawn among the views inside: over the ones before [beforeChild] and under it, such
     * as the scrim Material draws behind a collapsing toolbar. Left out when that view is.
     */
    var between: ArrayList<Wireframe>? = null
    var beforeChild: View? = null

    /** The views inside are not recorded. */
    var leaf = false

    /** The view's own wireframe is all there is: no background, no parts, nothing inside. */
    var whole = false

    /**
     * What the view draws in its own drawing code is the widget's to read, or to leave: the walk
     * does not run it (feature spec 007, rule 29).
     */
    var ownsDrawing = false

    /**
     * True when part of what the view shows could not be recorded. A view that then shows
     * nothing at all is a placeholder (feature spec 007, rule 34).
     */
    var leftOut = false

    fun behind(part: Wireframe) {
        (behind ?: ArrayList<Wireframe>(2).also { behind = it }).add(part)
    }

    fun over(part: Wireframe) {
        (over ?: ArrayList<Wireframe>(2).also { over = it }).add(part)
    }
}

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
    fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    fun round1(value: Float): Float = Math.round(value * 10f) / 10f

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
                is Float -> style[key] = Math.round(value * scale * 10f) / 10f
                is List<*> -> style[key] = value.map { if (it is Float) Math.round(it * scale * 10f) / 10f else it }
            }
        }
        return style
    }

    private companion object {
        val SIZES = arrayOf("borderRadius", "borderWidth")
    }
}

/**
 * What a view's class says about it where the recorder must not depend on the class: a library's
 * class is known by its name, up the classes it extends (feature spec 007, rule 41). The answer
 * for a class never changes, so it is worked out once.
 */
internal class ViewTraits {
    private val known = HashMap<Class<*>, Int>()

    fun of(view: View): Int = known.getOrPut(view.javaClass) { read(view.javaClass) }

    private fun read(type: Class<*>): Int {
        val declarer = ViewDrawingReader.declarer(type)
        var traits = if (declarer != null) DRAWS else 0
        // AppCompat's seek bar draws what Android's draws, and its tick marks.
        if (declarer != null && declarer.name == "androidx.appcompat.widget.AppCompatSeekBar") traits = traits or DRAWS_AS_ANDROID
        var current: Class<*>? = type
        while (current != null && current != View::class.java) {
            val name = current.name
            when {
                name == "android.widget.ScrollView" || name == "androidx.core.widget.NestedScrollView" -> traits = traits or SCROLLS_DOWN

                name == "android.widget.HorizontalScrollView" -> traits = traits or SCROLLS_ACROSS

                name == "androidx.recyclerview.widget.RecyclerView" || name == "android.widget.AbsListView" -> traits = traits or LAZY

                name == "android.webkit.WebView" -> traits = traits or WEB

                name == "androidx.camera.view.PreviewView" -> traits = traits or CAMERA

                name.endsWith(".MapView") -> traits = traits or MAP

                name == "android.view.SurfaceView" || name == "android.view.TextureView" -> traits = traits or VIDEO

                name.endsWith("SearchView\$SearchAutoComplete") -> traits = traits or SEARCH

                name == "androidx.appcompat.widget.SwitchCompat" -> traits = traits or SWITCH

                name == "com.google.android.material.materialswitch.MaterialSwitch" -> traits = traits or MATERIAL_SWITCH

                name == "com.google.android.material.checkbox.MaterialCheckBox" -> traits = traits or MATERIAL_CHECK

                name == "com.google.android.material.chip.Chip" -> traits = traits or CHIP

                name == "com.google.android.material.slider.Slider" -> traits = traits or SLIDER

                name == "com.google.android.material.slider.BaseSlider" -> traits = traits or ANY_SLIDER

                name == "com.google.android.material.progressindicator.BaseProgressIndicator" -> traits = traits or INDICATOR

                name == "com.google.android.material.textfield.TextInputLayout" -> traits = traits or TEXT_FIELD

                name == "com.google.android.material.appbar.CollapsingToolbarLayout" -> traits = traits or COLLAPSING

                name == "com.google.android.material.imageview.ShapeableImageView" ||
                    name == "com.google.android.material.carousel.MaskableFrameLayout" -> traits = traits or SHAPED

                // React Native's own views (feature spec 010, rule 1).
                name == ReactNativeViews.PREPARED_TEXT -> traits = traits or REACT_TEXT

                name == ReactNativeViews.VIEW_GROUP -> traits = traits or REACT_GROUP

                name == ReactNativeViews.IMAGE -> traits = traits or REACT_IMAGE

                name == ReactNativeViews.EXPO_IMAGE -> traits = traits or EXPO_IMAGE

                // The view that hosts a Compose tree, told by name: the recorder does not know Compose.
                name == Toolkits.COMPOSE_VIEW -> traits = traits or COMPOSE
            }
            if (name.startsWith(ReactNativeViews.PACKAGE)) traits = traits or REACT
            current = current.superclass
        }
        return traits
    }

    companion object {
        /** Lays its content out whole and moves it up and down by its scroll position (rule 31). */
        const val SCROLLS_DOWN = 1

        /** The same, from side to side. */
        const val SCROLLS_ACROSS = 2

        /** Makes its items as they come into view (rule 32). */
        const val LAZY = 4

        /** Content with no structure (rule 33). */
        const val WEB = 8
        const val CAMERA = 16
        const val MAP = 32
        const val VIDEO = 64

        /** The text field of a `SearchView` (rule 22). */
        const val SEARCH = 128

        /** AppCompat's switch, and so Material's two (rule 24). */
        const val SWITCH = 256

        /** Material's own switch, check box, chip and one-thumb slider (rules 24 and 25). */
        const val MATERIAL_SWITCH = 512
        const val MATERIAL_CHECK = 1024
        const val CHIP = 2048
        const val SLIDER = 4096

        /** Material's text field and collapsing toolbar, which draw a text in code (rule 30). */
        const val TEXT_FIELD = 8192
        const val COLLAPSING = 16384

        /** Has drawing code of its own that the recorder runs (rule 29). */
        const val DRAWS = 32768

        /** A bar whose drawing code draws what Android's own draws: read from its drawables (rule 25). */
        const val DRAWS_AS_ANDROID = 65536

        /** One of Material's progress indicators, which draw themselves in code (rule 25). */
        const val INDICATOR = 131072

        /** Any of Material's sliders, a `RangeSlider` included: an input whatever it is recorded as. */
        const val ANY_SLIDER = 262144

        /** A Material view that cuts what it shows to its shape: `ShapeableImageView` and the carousel's `MaskableFrameLayout` (rule 9). */
        const val SHAPED = 524288

        /** A view of React Native's own, or one that extends one: it has a React tag as its `id` (feature spec 010, rule 21). */
        const val REACT = 1 shl 20

        /** React Native's text view of 0.89, `PreparedLayoutTextView`, which draws its text itself (feature spec 010, rule 5). */
        const val REACT_TEXT = 1 shl 21

        /** React Native's `ReactViewGroup`, which clips its children by its overflow (feature spec 010, rule 17). */
        const val REACT_GROUP = 1 shl 22

        /** React Native's `ReactImageView`, whose pictures are not read (feature spec 010, rule 18). */
        const val REACT_IMAGE = 1 shl 23

        /** expo-image's `ExpoImageView`, an `ImageView` whose source the view around it keeps (feature spec 010, rule 27). */
        const val EXPO_IMAGE = 1 shl 24

        /** Hosts a Compose tree: a placeholder in an app without the artifact `record-compose` (rule 40). */
        const val COMPOSE = 1 shl 25
    }
}

/**
 * Which views are inputs for the ignore marker and selector (specs/api/privacy.md, "Ignore";
 * specs/platforms/android.md, "Markers on views"). On any other view, ignore has no effect.
 */
internal object Inputs {
    /**
     * True for a view that takes input: an editor, a spinner, anything that can be checked (a
     * check box, a switch, a toggle button, a chip, a checked text, a checkable Material button
     * or card), a bar the user can set, any Material slider, and Android's pickers. A picker is
     * one input with the editors and lists inside it.
     */
    fun takesInput(
        view: View,
        trait: Int,
    ): Boolean =
        view is EditText || view is Spinner || view is Checkable ||
            (view is AbsSeekBar && !(view is RatingBar && view.isIndicator)) ||
            trait and ViewTraits.ANY_SLIDER != 0 ||
            view is NumberPicker || view is DatePicker || view is TimePicker || view is CalendarView

    /**
     * True for a Material text field whose editor is ignored: the field draws the editor's
     * label, and holds its counter, its icons and its messages, which change with what is typed.
     */
    fun fieldIgnored(
        view: View,
        marks: ViewMarks,
        rules: PrivacyRules,
    ): Boolean {
        val editor =
            try {
                MaterialTextFields.editor(view)
            } catch (_: Throwable) {
                null
            } ?: return false
        val identifier = marks.identifier(editor)
        return marks.markers(editor) and ViewMarks.IGNORE != 0 ||
            (rules.flags(identifier) or marks.otherFlags(editor, identifier, rules)) and PrivacyRules.IGNORE != 0
    }
}
