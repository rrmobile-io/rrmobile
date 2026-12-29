@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.os.Build
import android.os.SystemClock
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.drawing.DrawableReader
import io.rrmobile.android.internal.drawing.InsideDrawables
import io.rrmobile.android.internal.drawing.OneColorPictures
import io.rrmobile.android.internal.drawing.ViewDrawingReader
import io.rrmobile.android.internal.react.ReactNativeViews
import io.rrmobile.android.internal.react.ReactSvgDrawings
import io.rrmobile.android.internal.text.ViewTextReader
import io.rrmobile.android.internal.views.GuestViewReader
import io.rrmobile.android.internal.views.Inputs
import io.rrmobile.android.internal.views.ViewContent
import io.rrmobile.android.internal.views.ViewHits
import io.rrmobile.android.internal.views.ViewMarks
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewTraits
import io.rrmobile.android.internal.views.windowOnScreen
import io.rrmobile.android.internal.web.WebViewRegistry
import io.rrmobile.android.internal.widgets.ControlWidget
import io.rrmobile.android.internal.widgets.EditorWidget
import io.rrmobile.android.internal.widgets.ImageWidget
import io.rrmobile.android.internal.widgets.MaterialChips
import io.rrmobile.android.internal.widgets.MaterialLayoutWidget
import io.rrmobile.android.internal.widgets.ReactGradientWidget
import io.rrmobile.android.internal.widgets.ReactImageWidget
import io.rrmobile.android.internal.widgets.ReactTextWidget
import io.rrmobile.android.internal.widgets.SpinnerWidget
import io.rrmobile.android.internal.widgets.TextWidget
import io.rrmobile.android.internal.widgets.UnstructuredWidget
import io.rrmobile.android.internal.widgets.Widget

/**
 * Reads the app's windows into a tree of wireframes (feature spec 007). Runs on the main thread,
 * because the UI may only be read there, and returns plain objects that any thread can use.
 *
 * This is the walk of Android views. It records what every view has: where it is, how it is
 * turned, faded, raised and cut off, its background and foreground, and the views inside it in
 * the order they are drawn. What a view of some class shows of its own, such as a text or a
 * picture, is read by a [Widget]: [widgets] are asked in order. What a view draws in its
 * own drawing code is read by a [ViewDrawingReader]. A Compose tree is read by the Compose walk,
 * which this class knows only as a [ComposeDoor] and makes only in an app that has Compose.
 */
internal class TreeWalker(
    private val ids: IdRegistry,
    val density: Float,
    private val rules: PrivacyRules,
    /** How large a drawing, and a picture recorded with its pixels, may be. */
    options: RecordOptions = RecordOptions(),
) : ViewWalk {
    /**
     * The recorded web views the last reading found, and whether each one is blocked. Its id is the
     * one its `web` wireframe has, and its page's events carry.
     */
    val webViews = HashMap<WebView, Boolean>()

    override val maxDrawingLength: Int = options.maxDrawingLength

    private val marks = ViewMarks()
    private val traits = ViewTraits()
    private val drawings = ViewDrawingReader(density, options.maxDrawingLength)
    private val react = ReactNativeViews()

    /** The PNGs of small one-color vector drawables (feature spec 005, rules 11 to 20). */
    val pictures = OneColorPictures(density, options.inlineIconSize, options.maxInlineIconLength)
    private val reading =
        ViewReading(
            ids,
            density,
            rules,
            marks,
            drawableReader(),
            ViewTextReader(density, options.maxDrawingLength),
            drawings,
            traits,
            webViews,
            react,
            ReactSvgDrawings(density, options.maxDrawingLength, ::blocks),
        )

    /** Whether the app blocks [view], by a marker or by one of its identifiers. */
    private fun blocks(view: View): Boolean {
        if (marks.markers(view) and ViewMarks.BLOCK != 0) return true
        val identifier = marks.identifier(view)
        return (rules.flags(identifier) or marks.otherFlags(view, identifier, rules)) and PrivacyRules.BLOCK != 0
    }

    /** Reads drawables, and the icons that Material's chips draw inside theirs (rule 10). */
    private fun drawableReader(): DrawableReader {
        val reader = DrawableReader(density, maxDrawingLength, pictures)
        reader.inside = InsideDrawables { drawable, out -> MaterialChips.icons(drawable, out) }
        return reader
    }

    /**
     * Which toolkits the last reading recorded, for the meta event's `toolkit`: `views` when its
     * windows hold no Compose tree, `compose` when they hold one and the views around it show
     * nothing of their own, and `compose+views` when they hold one and a view shows something.
     */
    var toolkit = TOOLKIT_VIEWS
        private set

    /**
     * True when the last reading recorded the view of a guest, and nothing else that a native
     * view shows: the meta event's `toolkit` is then the guest's alone (feature spec 012, rule 49).
     */
    var guestsOnly = false
        private set

    /** The reading met a Compose tree. */
    private var composed = false

    /**
     * Null in an app without the artifact `record-compose`, and when the app's Compose is one its
     * reader cannot read.
     */
    private val compose: ComposeDoor? =
        try {
            Toolkits.composeReader?.door(ids, density, rules, this, webViews)
        } catch (error: Throwable) {
            Toolkits.warnUnreadable(error)
            null
        }

    private val controls = ControlWidget()

    /**
     * The widgets, in the order they are asked. The first that knows a view reads it, so the
     * widget of a class stands before the widget of a class it extends: an editor is a text view.
     */
    val widgets: Array<Widget> =
        arrayOf(
            UnstructuredWidget,
            SpinnerWidget,
            EditorWidget(),
            controls,
            TextWidget,
            ReactTextWidget,
            ReactImageWidget,
            ReactGradientWidget(),
            ImageWidget,
            MaterialLayoutWidget(),
        )

    private val contents = ViewContent(reading, widgets, this)
    private val guests = GuestViewReader(ids, density, this, compose, contents)
    private val hits = ViewHits(compose)
    private val location = IntArray(2)

    /** [main] is the window whose size is the size of the root wireframe. */
    fun walk(
        windows: List<View>,
        main: View,
    ): Wireframe {
        webViews.clear()
        composed = false
        contents.showsSomething = false
        reading.walk++
        reading.labelled = null
        compose?.begin()
        windowOnScreen(main, location)
        val originX = location[0]
        val originY = location[1]
        guests.begin(originX, originY)
        val root = Wireframe(IdRegistry.ROOT_ID, Wireframe.TYPE_ROOT, 0f, 0f, points(main.width.toFloat()), points(main.height.toFloat()))
        for (window in windows) {
            // A window Flutter made to draw a native view in: the view is read inside its guest's subtree.
            if (window !== main && Guests.holdsNative(window)) continue
            window.getLocationOnScreen(location)
            val x = (location[0] - originX).toFloat()
            val y = (location[1] - originY).toFloat()
            // A window is always recorded (rule 6), also one that shows nothing.
            val wireframe =
                view(window, x, y, Wireframe.MASK_DEFAULT, null, true)
                    ?: Wireframe(
                        ids.of(window),
                        Wireframe.TYPE_VIEW,
                        points(x),
                        points(y),
                        points(window.width.toFloat()),
                        points(window.height.toFloat()),
                    ).also { it.box = window }
            root.add(wireframe)
        }
        compose?.end()
        controls.forget(reading.walk)
        toolkit =
            if (!composed) {
                TOOLKIT_VIEWS
            } else if (contents.showsSomething) {
                TOOLKIT_BOTH
            } else {
                TOOLKIT_COMPOSE
            }
        guestsOnly = guests.met && !composed && !contents.showsSomething
        return root
    }

    override fun view(
        view: View,
        x: Float,
        y: Float,
        inherited: Int,
        identifier: String?,
    ): Wireframe? = view(view, x, y, inherited, identifier, false)

    /**
     * Records one view and everything inside it. [x] and [y] are where it is drawn in the box of
     * the wireframe around it, in pixels. [inherited] is what the nearest view around this one
     * says about masking. [given] is the identifier of the composable that shows this view, for a
     * view with none of its own. [window] is true for the root view of a window.
     */
    private fun view(
        view: View,
        x: Float,
        y: Float,
        inherited: Int,
        given: String?,
        window: Boolean,
    ): Wireframe? {
        // A view that is not visible, is fully transparent or takes no space is left out with
        // everything inside it (rule 5).
        if (view.visibility != View.VISIBLE) return null
        val width = view.width
        val height = view.height
        if (width <= 0 || height <= 0) return null
        val alpha = if (Build.VERSION.SDK_INT >= 29) view.alpha * view.transitionAlpha else view.alpha
        if (alpha <= 0f) return null

        // A Compose tree is recorded in its place, by the Compose rules (rule 2).
        val door = compose
        if (door != null && door.isRoot(view)) {
            composed = true
            return door.root(view, x, y, inherited)
        }

        // What a view of this class shows, worked out once for each class.
        val trait = traits.of(view)
        // With no reader, a Compose tree is a placeholder of its size, and the log says why (rule 40).
        if (door == null && trait and ViewTraits.COMPOSE != 0) {
            Toolkits.warnNoReader()
            val unread =
                Wireframe(ids.of(view), Wireframe.TYPE_PLACEHOLDER, points(x), points(y), points(width.toFloat()), points(height.toFloat()))
            unread.box = view
            unread.put("label", "compose")
            contents.showsSomething = true
            return unread
        }
        // A React Native view that React Native handed out again for another element is a new
        // view, with new wireframe IDs (feature spec 010, rule 22).
        if (trait and ViewTraits.REACT != 0 && react.retagged(view)) ids.forget(view)

        val markers = marks.markers(view)
        val identifier = marks.identifier(view) ?: given
        // A React Native view has two identifiers, and a selector or keyword of either holds (feature spec 010, rule 12).
        val flags = rules.flags(identifier) or marks.otherFlags(view, identifier, rules)
        // Block wins over everything: a placeholder of the same size, and nothing else about the view.
        if (markers and ViewMarks.BLOCK != 0 || flags and PrivacyRules.BLOCK != 0) {
            val blocked =
                Wireframe(ids.of(view), Wireframe.TYPE_PLACEHOLDER, points(x), points(y), points(width.toFloat()), points(height.toFloat()))
            blocked.box = view
            blocked.put("label", "blocked")
            contents.showsSomething = true
            // The pages of recorded web views in here are not recorded either.
            if (WebViewRegistry.isRecordingAny()) blockWebViews(view)
            return blocked
        }
        // A view that shows Flutter. Nothing inside it says what Flutter drew: its guest hands
        // that over, and with no guest it is a placeholder (feature spec 012, rules 10 and 20).
        val guest = Guests.of(view)
        // What this view says about masking, and what holds for it and for the views inside it.
        val own =
            when {
                markers and ViewMarks.MASK != 0 -> Wireframe.MASK_ALWAYS
                markers and ViewMarks.UNMASK != 0 -> Wireframe.MASK_NEVER
                flags and PrivacyRules.MASK != 0 || sensitive(view, guest) -> Wireframe.MASK_ALWAYS
                else -> Wireframe.MASK_DEFAULT
            }
        val scope = if (own != Wireframe.MASK_DEFAULT) own else inherited
        if (guest != null || Guests.isFlutter(view)) {
            // A mask or an ignore of this SDK's does not reach what the guest reads. Until it
            // does, a guest's view under one shows nothing of the guest (feature spec 012, rule 20).
            val hidden = scope == Wireframe.MASK_ALWAYS || markers and ViewMarks.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0
            // The pages of the web views inside it are not recorded while it is hidden.
            if (guest != null) GuestWebs.readWebs(guest, hidden, webViews)
            return guests.flutter(view, if (hidden) null else guest, x, y, identifier, hidden)
        }

        val wireframe =
            Wireframe(ids.of(view), Wireframe.TYPE_VIEW, points(x), points(y), points(width.toFloat()), points(height.toFloat()))
        wireframe.box = view
        wireframe.source = view
        wireframe.identifier = identifier

        // The reading is shared with every view, so it is filled in here and not looked at
        // again once the views inside have been read.
        val marked = guests.ignoreInside || markers and ViewMarks.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0
        val ignores =
            (marked && Inputs.takesInput(view, trait)) ||
                (trait and ViewTraits.TEXT_FIELD != 0 && Inputs.fieldIgnored(view, marks, rules))
        reading.scope = scope
        reading.markers = markers
        reading.flags = flags
        reading.identifier = identifier
        reading.trait = trait
        val recorded = contents.read(view, wireframe, trait, scope, identifier, alpha, window) ?: return null
        // An ignored input keeps the look it was recorded with, all of it, what is inside it
        // included (specs/api/privacy.md, "Ignore"): the pipeline holds it as it was until the
        // next full snapshot ([Ignored]).
        if (ignores) recorded.ignored = true
        return recorded
    }

    /** Whether Android says that [view] is sensitive, and not only because of content its [guest] masks. */
    private fun sensitive(
        view: View,
        guest: Guest?,
    ): Boolean {
        val marked = marks.sensitive(view)
        return guest?.sensitiveMark?.hides(marked, guest.sensitiveContent, SystemClock.uptimeMillis()) ?: marked
    }

    /** Notes every recorded web view inside [view], which is blocked, as blocked. */
    override fun blockWebViews(view: View) {
        if (view is WebView) {
            if (WebViewRegistry.isRecorded(view)) webViews[view] = true
            return
        }
        val door = compose
        if (door != null && door.isRoot(view)) {
            door.blockWebViews(view)
            return
        }
        if (view is ViewGroup) for (index in 0 until view.childCount) blockWebViews(view.getChildAt(index) ?: continue)
    }

    /**
     * Whether the point ([x], [y]), in pixels of the window, lies in [box], the [Wireframe.box]
     * of a wireframe of the last reading. False for a view that has left the screen since.
     */
    fun contains(
        box: Any?,
        x: Float,
        y: Float,
    ): Boolean = hits.contains(box, x, y)

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)

    companion object {
        private const val TOOLKIT_VIEWS = "views"
        private const val TOOLKIT_COMPOSE = "compose"
        private const val TOOLKIT_BOTH = "compose+views"
    }
}
