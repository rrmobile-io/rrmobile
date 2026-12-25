@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Outline
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.widget.HorizontalScrollView
import android.widget.ImageView
import android.widget.ScrollView
import android.widget.TextView
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import java.util.WeakHashMap

/**
 * Reads the app's windows into a tree of wireframes (feature spec 007). Runs on the main thread,
 * because the UI may only be read there, and returns plain objects that any thread can use.
 *
 * This is the walk of Android views. It records what every view has: where it is, how it is
 * turned, faded, raised and cut off, its background and foreground, and the views inside it in
 * the order they are drawn. What a view of some class shows of its own, such as a text or a
 * picture, is read by a [Widget]: the walk asks [widgets] in order. What a view draws in its
 * own drawing code is read by a [ViewDrawingReader]. A Compose tree is read by the Compose walk,
 * which this class knows only as a [ComposeDoor] and makes only in an app that has Compose.
 */
internal class TreeWalker(
    private val ids: IdRegistry,
    val density: Float,
    private val rules: PrivacyRules,
    /** The option `inlineIconSize`: how large, in points, a picture recorded with its pixels may be (feature spec 005). */
    inlineIconSize: Int = DEFAULT_ICON_SIZE,
) : ViewWalk {
    /**
     * The recorded web views the last reading found, and whether each one is blocked. Its id is the
     * one its `web` wireframe has, and its page's events carry.
     */
    val webViews = HashMap<WebView, Boolean>()

    private val marks = ViewMarks()
    private val traits = ViewTraits()
    private val drawings = ViewDrawingReader(density)
    private val react = ReactNativeViews()

    /** The PNGs of small one-color vector drawables (feature spec 005, rules 11 to 20). */
    val pictures = OneColorPictures(density, inlineIconSize)
    private val reading =
        ViewReading(ids, density, rules, marks, drawableReader(), ViewTextReader(density), drawings, traits, webViews, react)

    /** Reads drawables, and the icons that Material's chips draw inside theirs (rule 10). */
    private fun drawableReader(): DrawableReader {
        val reader = DrawableReader(density, pictures)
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

    /** The reading recorded the view of a guest. */
    private var guests = false

    /** True while a native view is read that a marker of its guest's ignores: every input inside it is ignored (rule 35). */
    private var ignoreInside = false

    /** Where the root wireframe starts on the screen, in pixels. */
    private var rootX = 0
    private var rootY = 0
    private val guestLocation = IntArray(2)

    /** The reading met a Compose tree. */
    private var composed = false

    /**
     * The reading recorded something that a view shows: a text, an input, an image, a control, a
     * drawing or a placeholder. A box with a background is not counted, so the window's own
     * background does not make a Compose screen one of both toolkits.
     */
    private var viewContent = false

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
            ImageWidget,
            MaterialLayoutWidget(),
        )

    private val location = IntArray(2)
    private val outline = Outline()
    private val outlineRect = Rect()
    private val reach = RectF()
    private val matrix = Matrix()
    private val inverse = Matrix()
    private val point = FloatArray(2)

    /** The views that were scrolled once, and in which directions. Each stays a scrolling wireframe (rule 31). */
    private val scrolled = WeakHashMap<View, Int>()

    /** [main] is the window whose size is the size of the root wireframe. */
    fun walk(
        windows: List<View>,
        main: View,
    ): Wireframe {
        webViews.clear()
        composed = false
        viewContent = false
        guests = false
        reading.walk++
        reading.labelled = null
        compose?.begin()
        main.getLocationOnScreen(location)
        val originX = location[0]
        val originY = location[1]
        rootX = originX
        rootY = originY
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
            } else if (viewContent) {
                TOOLKIT_BOTH
            } else {
                TOOLKIT_COMPOSE
            }
        guestsOnly = guests && !composed && !viewContent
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
            viewContent = true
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
            viewContent = true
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
                flags and PrivacyRules.MASK != 0 || marks.sensitive(view) -> Wireframe.MASK_ALWAYS
                else -> Wireframe.MASK_DEFAULT
            }
        val scope = if (own != Wireframe.MASK_DEFAULT) own else inherited
        if (guest != null || Guests.isFlutter(view)) {
            // A mask or an ignore of this SDK's does not reach what the guest reads. Until it
            // does, a guest's view under one shows nothing of the guest (feature spec 012, rule 20).
            val hidden = scope == Wireframe.MASK_ALWAYS || markers and ViewMarks.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0
            // The pages of the web views inside it are not recorded while it is hidden.
            if (guest != null) Guests.readWebs(guest, hidden, webViews)
            return flutter(view, if (hidden) null else guest, x, y, identifier, hidden)
        }

        val wireframe =
            Wireframe(ids.of(view), Wireframe.TYPE_VIEW, points(x), points(y), points(width.toFloat()), points(height.toFloat()))
        wireframe.box = view
        wireframe.source = view
        wireframe.identifier = identifier

        // The reading is shared with every view, so it is filled in here and not looked at
        // again once the views inside have been read.
        val ignores =
            ((ignoreInside || markers and ViewMarks.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0) && Inputs.takesInput(view, trait)) ||
                (trait and ViewTraits.TEXT_FIELD != 0 && Inputs.fieldIgnored(view, marks, rules))
        reading.scope = scope
        reading.markers = markers
        reading.flags = flags
        reading.identifier = identifier
        reading.trait = trait
        val recorded = content(view, wireframe, trait, scope, identifier, alpha, window) ?: return null
        // An ignored input keeps the look it was recorded with, all of it, what is inside it
        // included (specs/api/privacy.md, "Ignore"): the pipeline holds it as it was until the
        // next full snapshot ([Ignored]).
        if (ignores) recorded.ignored = true
        return recorded
    }

    private fun flutter(
        view: View,
        guest: Guest?,
        x: Float,
        y: Float,
        identifier: String?,
        hidden: Boolean,
    ): Wireframe {
        val type = if (guest != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_PLACEHOLDER
        val wireframe = Wireframe(ids.of(view), type, points(x), points(y), points(view.width.toFloat()), points(view.height.toFloat()))
        wireframe.box = view
        wireframe.identifier = identifier
        if (guest == null) {
            wireframe.put("label", "flutter")
            viewContent = true
            if (hidden) Guests.warnHidden() else Guests.warnNoGuest()
        } else {
            wireframe.guest = guest
            guests = true
            // The places of the guest's touches are measured in its view (rule 23).
            view.getLocationOnScreen(guestLocation)
            guest.originX = points((guestLocation[0] - rootX).toFloat())
            guest.originY = points((guestLocation[1] - rootY).toFloat())
            wireframe.natives = natives(guest)
        }
        return wireframe
    }

    /**
     * Reads the native views inside what [guest] shows, each by the rules of any view, from the
     * mask and the ignore the guest's own markers gave it (feature spec 012, rules 33 and 35).
     * A web view to record is left out: its wireframe is the guest's, and has nothing inside it.
     */
    private fun natives(guest: Guest): List<NativeWireframe>? {
        val named = guest.natives
        if (named.isEmpty()) return null
        var list: ArrayList<NativeWireframe>? = null
        for (native in named) {
            if (native.web != null) continue
            val view = native.view
            if (!view.isAttachedToWindow) continue
            val inherited =
                when (native.mask) {
                    true -> Wireframe.MASK_ALWAYS
                    false -> Wireframe.MASK_NEVER
                    null -> Wireframe.MASK_DEFAULT
                }
            ignoreInside = native.ignore
            compose?.ignoreInside = native.ignore
            val read =
                try {
                    // At the start of the guest's wireframe, which has the native view's box.
                    view(view, 0f, 0f, inherited, null, false)
                } finally {
                    ignoreInside = false
                    compose?.ignoreInside = false
                }
            if (read != null) (list ?: ArrayList<NativeWireframe>().also { list = it }).add(NativeWireframe(native.id, read))
        }
        return list
    }

    /** What [view] shows, and the views inside it: the rest of [view], for a view that is recorded. */
    private fun content(
        view: View,
        wireframe: Wireframe,
        trait: Int,
        scope: Int,
        identifier: String?,
        alpha: Float,
        window: Boolean,
    ): Wireframe? {
        val width = view.width
        val height = view.height
        var parts: ViewParts? = null
        for (widget in widgets) {
            parts = widget.read(view, wireframe, reading)
            if (parts != null) break
        }

        look(view, alpha, wireframe)
        // A view that does not react to the user says so (rule 26), on the wireframe it ends up as.
        val disabled = !view.isEnabled
        if (parts?.whole == true) {
            viewContent = true
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }

        // What the view shows, from back to front (rule 7): its background, its content, the
        // views inside it, and its foreground.
        val shown = ArrayList<Wireframe>()
        var leftOut = parts?.leftOut == true
        val background = view.background
        if (background != null &&
            reading.drawable(
                view,
                background,
                false,
                ViewSlots.BACKGROUND,
                ViewSlots.MOST_LAYERS,
                0f,
                0f,
                1f,
                1f,
                shown,
                view.backgroundTintList,
            )
        ) {
            leftOut = true
        }
        // A React Native view group whose overflow is hidden clips its children (feature spec 010,
        // rule 17). A release of React Native may also say so as its clip bounds, which then are
        // not bounds the view draws itself in: its background and border are not cut off.
        val reactClips = trait and ViewTraits.REACT_GROUP != 0 && react.clipsChildren(view)
        // A plain box that fills the view is the view's own style, unless the view cuts itself off.
        val cut = if (reactClips) null else view.clipBounds
        val first = shown.firstOrNull()
        if (cut == null && first != null && first.type == Wireframe.TYPE_VIEW && wireframe.type == Wireframe.TYPE_VIEW &&
            fills(first.box, 0f, 0f, width.toFloat(), height.toFloat())
        ) {
            first.style?.let { style(wireframe).putAll(it) }
            shown.removeAt(0)
        }
        outline(view, wireframe, shown)

        // What the view draws in its own drawing code, behind what is inside it (rule 29). A
        // text view and an image view are read by their widgets, and so is a control.
        var drawing: Wireframe? = null
        if (trait and ViewTraits.DRAWS != 0 && parts?.ownsDrawing != true && view !is TextView && view !is ImageView) {
            val vector = drawings.read(view)
            if (vector != null) {
                drawing = Wireframe(ids.drawing(view, 0), Wireframe.TYPE_IMAGE, 0f, 0f, wireframe.width, wireframe.height)
                drawing.box = ViewPart(view, 0f, 0f, width.toFloat(), height.toFloat())
                drawing.ownerIdentifier = identifier
                drawing.put("vector", vector)
                drawing.drawn = true
                shown.add(drawing)
            } else if (drawings.leftOut) {
                leftOut = true
            }
        }

        parts?.behind?.let(shown::addAll)
        val main = parts?.main
        if (main != null) shown.add(main)
        val before = shown.size
        if (view is ViewGroup && parts?.leaf != true) children(view, wireframe, shown, scope, parts, reactClips)
        val after = shown.size
        parts?.over?.let(shown::addAll)
        val foreground = view.foreground
        if (foreground != null &&
            reading.drawable(
                view,
                foreground,
                false,
                ViewSlots.FOREGROUND,
                ViewSlots.MOST_LAYERS,
                0f,
                0f,
                1f,
                1f,
                shown,
                view.foregroundTintList,
            )
        ) {
            leftOut = true
        }

        if (trait and ViewTraits.SHAPED != 0) shape(view, shown, before, after)
        // A view with clip bounds draws nothing of itself outside them (rule 9).
        if (cut != null && shown.isNotEmpty()) {
            val holder =
                reading
                    .part(
                        view,
                        ViewSlots.CLIP_BOUNDS,
                        Wireframe.TYPE_VIEW,
                        cut.left.toFloat(),
                        cut.top.toFloat(),
                        cut.right.toFloat(),
                        cut.bottom.toFloat(),
                    )
            holder.ownerIdentifier = null
            style(holder)["clip"] = true
            for (child in shown) {
                child.x = round1(child.x - holder.x)
                child.y = round1(child.y - holder.y)
                holder.add(child)
            }
            shown.clear()
            shown.add(holder)
        }

        // The drawing was made in the space of the view's content. Where the wireframe moves what
        // it holds by its scroll position, the drawing is put where the view shows it now.
        if (drawing != null) {
            (wireframe.props?.get("scrollX") as? Float)?.let { drawing.x = it }
            (wireframe.props?.get("scrollY") as? Float)?.let { drawing.y = it }
        }
        if (!viewContent) viewContent = wireframe.type != Wireframe.TYPE_VIEW || shows(shown, 0, before) || shows(shown, after, shown.size)

        // A view that shows one thing only is that thing (rule 7): the text of a view with
        // nothing but letters has the view's ID and identifier, and so has a drawing that is
        // all a view shows and fills it.
        val only = if (shown.size == 1 && !window) shown[0] else null
        val one =
            when {
                only == null -> null

                only === main -> only

                only.type == Wireframe.TYPE_IMAGE && (only.box as? ViewPart)?.view === view &&
                    fills(only.box, 0f, 0f, width.toFloat(), height.toFloat()) -> only

                else -> null
            }
        if (one != null && wireframe.type == Wireframe.TYPE_VIEW && wireframe.props == null) {
            val style = wireframe.style
            val opacity = style?.get("opacity")
            if (style == null || (style.size == 1 && opacity != null)) {
                one.id = wireframe.id
                one.identifier = identifier
                one.ownerIdentifier = null
                one.source = view
                one.box = view
                one.x = round1(one.x + wireframe.x)
                one.y = round1(one.y + wireframe.y)
                if (opacity != null) (one.style ?: LinkedHashMap<String, Any?>().also { one.style = it })["opacity"] = opacity
                if (disabled) one.put("disabled", true)
                return one
            }
        }
        if (shown.isNotEmpty()) wireframe.children = shown
        if (window) {
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }
        // Its drawing has nothing recordable left, and it shows nothing else (rule 34).
        if (leftOut && shown.isEmpty() && wireframe.type == Wireframe.TYPE_VIEW && !Shows.paints(wireframe)) {
            wireframe.type = Wireframe.TYPE_PLACEHOLDER
            wireframe.put("label", "drawing")
            viewContent = true
            if (disabled) wireframe.put("disabled", true)
            return wireframe
        }
        // A view that shows nothing and is left out has nothing to say it on.
        val kept = Shows.simplify(wireframe)
        if (disabled && kept === wireframe) wireframe.put("disabled", true)
        return kept
    }

    /** True when one of [list] from [from] to [to] is more than a box: something a view shows. */
    private fun shows(
        list: List<Wireframe>,
        from: Int,
        to: Int,
    ): Boolean {
        for (index in from until to) if (list[index].type != Wireframe.TYPE_VIEW) return true
        return false
    }

    /** How the view is faded and turned (rule 8). A move is in its position already. */
    private fun look(
        view: View,
        alpha: Float,
        wireframe: Wireframe,
    ) {
        if (alpha < 1f) style(wireframe)["opacity"] = Math.round(alpha * 100f) / 100f
        val rotation = view.rotation
        val scaleX = view.scaleX
        val scaleY = view.scaleY
        if (rotation == 0f && scaleX == 1f && scaleY == 1f) return
        val transform = LinkedHashMap<String, Any?>()
        if (rotation != 0f) transform["rotation"] = round1(rotation)
        if (scaleX != 1f) transform["scaleX"] = round3(scaleX)
        if (scaleY != 1f) transform["scaleY"] = round3(scaleY)
        // The pivot, as fractions of the box. The middle is the format's default.
        val originX = round3(view.pivotX / view.width)
        val originY = round3(view.pivotY / view.height)
        if (originX != 0.5f) transform["originX"] = originX
        if (originY != 0.5f) transform["originY"] = originY
        style(wireframe)["transform"] = transform
    }

    /**
     * What the view's outline says (rules 8 and 9): a view that is raised has `elevation` when
     * its outline casts a shadow, and a view that clips to its outline has `clip`, with the
     * outline's corner radius. [layers] are the wireframes of its background.
     */
    private fun outline(
        view: View,
        wireframe: Wireframe,
        layers: List<Wireframe>,
    ) {
        val raised = view.elevation + view.translationZ
        val clips = view.clipToOutline
        if (raised <= 0f && !clips) return
        val provider = view.outlineProvider ?: return
        outline.setEmpty()
        outline.alpha = 1f
        try {
            provider.getOutline(view, outline)
        } catch (_: Throwable) {
            return
        }
        if (outline.isEmpty) return
        val rect = outline.getRect(outlineRect)
        if (clips && outline.canClip()) {
            val style = style(wireframe)
            style["clip"] = true
            val radius = outline.radius
            if (rect && radius > 0f &&
                !style.containsKey("borderRadius")
            ) {
                style["borderRadius"] = points(minOf(radius, minOf(outlineRect.width(), outlineRect.height()) / 2f))
            }
        }
        // A view whose shadow colors are both transparent, as Material's search bar has them, casts no shadow.
        val casts =
            Build.VERSION.SDK_INT < 28 || Color.alpha(view.outlineAmbientShadowColor) != 0 || Color.alpha(view.outlineSpotShadowColor) != 0
        if (raised > 0f && outline.alpha > 0f && casts) {
            // The shadow follows the outline. When that is the box of a layer of the background,
            // such as a button's shape inside its inset, the layer is what is raised.
            var target = wireframe
            if (rect &&
                !(outlineRect.left == 0 && outlineRect.top == 0 && outlineRect.right == view.width && outlineRect.bottom == view.height)
            ) {
                for (layer in layers) {
                    if (layer.type == Wireframe.TYPE_VIEW &&
                        fills(
                            layer.box,
                            outlineRect.left.toFloat(),
                            outlineRect.top.toFloat(),
                            outlineRect.right.toFloat(),
                            outlineRect.bottom.toFloat(),
                        )
                    ) {
                        target = layer
                        break
                    }
                }
            }
            style(target)["elevation"] = points(raised)
        }
    }

    /**
     * Adds the views inside [group] to [shown], in the order they are drawn (rule 4), and writes
     * how [group] scrolls them and cuts them off (rules 9, 31 and 32). [clips] says that [group]
     * cuts off what it holds at its own box, as a React Native view group with its overflow
     * hidden does (feature spec 010, rule 17).
     */
    private fun children(
        group: ViewGroup,
        wireframe: Wireframe,
        shown: MutableList<Wireframe>,
        scope: Int,
        parts: ViewParts?,
        clips: Boolean,
    ) {
        // The reading has moved on to the views inside by the time this is needed again.
        val trait = traits.of(group)
        val beforeChild = parts?.beforeChild
        val between = parts?.between
        val start = shown.size
        val scrollX = group.scrollX
        val scrollY = group.scrollY
        val padLeft = group.paddingLeft
        val padTop = group.paddingTop
        val innerRight = group.width - group.paddingRight
        val innerBottom = group.height - group.paddingBottom
        var outside = false
        var inPadding = false

        val count = group.childCount
        val ordered = ordered(group, count)
        for (index in 0 until count) {
            val child = ordered?.get(index) ?: group.getChildAt(index) ?: continue
            val x = child.left + child.translationX
            val y = child.top + child.translationY
            // What the view draws under this child and over the ones before it, also when the
            // child shows nothing itself. Android draws it only with a child that is visible.
            if (between != null && child === beforeChild && child.visibility == View.VISIBLE) shown.addAll(between)
            val recorded =
                try {
                    view(child, x, y, scope, null, false)
                } catch (_: Throwable) {
                    // A view that cannot be read is left out, and the reading goes on.
                    null
                } ?: continue
            shown.add(recorded)
            // Where the child is drawn in the view, to see what it reaches into.
            if (child.matrix.isIdentity) {
                reach.set(x, y, x + child.width, y + child.height)
            } else {
                reach.set(0f, 0f, child.width.toFloat(), child.height.toFloat())
                child.matrix.mapRect(reach)
                reach.offset(child.left.toFloat(), child.top.toFloat())
            }
            reach.offset(-scrollX.toFloat(), -scrollY.toFloat())
            if (reach.left < -EDGE || reach.top < -EDGE || reach.right > group.width + EDGE ||
                reach.bottom > group.height + EDGE
            ) {
                outside = true
            }
            if (reach.left < padLeft - EDGE || reach.top < padTop - EDGE || reach.right > innerRight + EDGE ||
                reach.bottom > innerBottom + EDGE
            ) {
                inPadding = true
            }
        }

        // A view that moves its content by its scroll position is a scrolling wireframe (rule 31).
        // One that was scrolled once stays one, so that scrolling back to the start is a scroll too.
        var axes = trait and SCROLLS
        if (scrollX != 0 || scrollY != 0 || (scrolled.isNotEmpty() && scrolled.containsKey(group))) {
            val before = scrolled[group] ?: 0
            val now = before or (if (scrollY != 0) ViewTraits.SCROLLS_DOWN else 0) or (if (scrollX != 0) ViewTraits.SCROLLS_ACROSS else 0)
            if (now != before) scrolled[group] = now
            axes = axes or now
        }
        val lazy = trait and ViewTraits.LAZY != 0

        // A view that clips its children to its padding holds them in a box of the padding that
        // cuts them off (rule 9). A view that scrolls, or makes its items as they come, always
        // has that box: its children reach into the padding as soon as they move.
        var holder = wireframe
        val padded = padLeft != 0 || padTop != 0 || innerRight != group.width || innerBottom != group.height
        if (padded && group.clipToPadding && innerRight > padLeft && innerBottom > padTop && (axes != 0 || lazy || inPadding)) {
            holder =
                reading.part(
                    group,
                    ViewSlots.PADDING_BOX,
                    Wireframe.TYPE_VIEW,
                    padLeft.toFloat(),
                    padTop.toFloat(),
                    innerRight.toFloat(),
                    innerBottom.toFloat(),
                )
            holder.ownerIdentifier = null
            if (axes == 0) style(holder)["clip"] = true
            while (shown.size > start) {
                val child = shown.removeAt(start)
                child.x = round1(child.x - holder.x)
                child.y = round1(child.y - holder.y)
                holder.add(child)
            }
            shown.add(holder)
        }
        if (axes and ViewTraits.SCROLLS_ACROSS != 0) holder.put("scrollX", points(scrollX.toFloat()))
        if (axes and ViewTraits.SCROLLS_DOWN != 0) holder.put("scrollY", points(scrollY.toFloat()))
        if (trait and SCROLLS != 0) {
            val boxed = holder !== wireframe
            end(group, trait, holder, if (boxed) holder.children else shown.subList(start, shown.size), boxed)
        }

        // A view that makes its items as they come into view is a view that cuts them off
        // (rule 32). Any other view cuts off the views that reach outside it when the view around
        // it clips its children, which is what Android does unless told otherwise (rule 9). A
        // scrolling wireframe cuts its children off as it is.
        if (lazy || (axes == 0 && outside && clipped(group))) style(wireframe)["clip"] = true
        // A React Native view group cuts off its children at its box, rounded by its border
        // radius, which its background gave its style (feature spec 010, rule 17): with rounded
        // corners even a child that stays inside the box is cut off at them.
        // With no background color the background draws no box, and says its corners as its outline.
        if (clips &&
            wireframe.style?.containsKey("borderRadius") != true
        ) {
            backgroundRadius(group)?.let { style(wireframe)["borderRadius"] = it }
        }
        if (clips && (outside || wireframe.style?.containsKey("borderRadius") == true)) style(wireframe)["clip"] = true
    }

    /**
     * The radius of the corners a React Native view group's background gives its outline, where
     * the view clips what it holds, though the background draws nothing (feature spec 010, rule 17).
     * Null when its corners are square, or not all the same.
     */
    private fun backgroundRadius(view: View): Float? {
        val background = view.background ?: return null
        outline.setEmpty()
        try {
            background.getOutline(outline)
        } catch (_: Throwable) {
            return null
        }
        if (outline.isEmpty || !outline.getRect(outlineRect)) return null
        val radius = outline.radius
        if (radius <= 0f) return null
        return points(minOf(radius, minOf(outlineRect.width(), outlineRect.height()) / 2f))
    }

    /**
     * Marks where the content of [group], a scroll view of Android's or of AndroidX, ends (rule
     * 31). The replay scrolls a wireframe as far as what it holds reaches, but Android scrolls a
     * scroll view on until the end of its child, its padding and, in AndroidX's scroll view, its
     * child's margins come into view. A view that does not clip to its padding shows its content
     * in the padding, so [holder] is the view itself and the padding at the end lies past the
     * child. When the end is further than what [holder] holds reaches, an empty `view` at the
     * end of the content takes up the rest. [content] is what [holder] holds: the views inside it,
     * and [boxed] says that [holder] is the box of the padding.
     */
    private fun end(
        group: ViewGroup,
        trait: Int,
        holder: Wireframe,
        content: MutableList<Wireframe>?,
        boxed: Boolean,
    ) {
        if (group.childCount != 1) return
        val child = group.getChildAt(0) ?: return
        if (child.visibility == View.GONE) return
        val down = trait and ViewTraits.SCROLLS_DOWN != 0
        // Android's own scroll views leave the child's margins out of how far they scroll.
        val params = if (group is ScrollView || group is HorizontalScrollView) null else child.layoutParams as? ViewGroup.MarginLayoutParams
        val length: Int
        val size: Int
        val padding: Int
        if (down) {
            length = child.height + (params?.let { it.topMargin + it.bottomMargin } ?: 0)
            size = group.height
            padding = group.paddingTop + group.paddingBottom
        } else {
            length = child.width + (params?.let { it.leftMargin + it.rightMargin } ?: 0)
            size = group.width
            padding = group.paddingLeft + group.paddingRight
        }
        if (size <= padding) return
        // How far Android scrolls, and so where the content ends, counted from the holder's start.
        val range = maxOf(0, length - (size - padding))
        val far = points((range + if (boxed) size - padding else size).toFloat())
        var reach = 0f
        content?.forEach { reach = maxOf(reach, if (down) it.y + it.height else it.x + it.width) }
        if (far <= reach + END_EDGE) return
        val spacer =
            if (down) {
                Wireframe(ids.part(group, ViewSlots.SCROLL_END), Wireframe.TYPE_VIEW, 0f, reach, holder.width, round1(far - reach))
            } else {
                Wireframe(ids.part(group, ViewSlots.SCROLL_END), Wireframe.TYPE_VIEW, reach, 0f, round1(far - reach), holder.height)
            }
        if (content == null) holder.add(spacer) else content.add(spacer)
    }

    /**
     * Cuts what a Material view cuts to its shape (rule 9): a `ShapeableImageView` everything it
     * shows, inside its padding, and a carousel's `MaskableFrameLayout` its children, numbered
     * [from] to [to] in [shown], to the mask that moves as the carousel scrolls. The shape is a
     * `view` with `clip` and the radius of each corner, which holds them; a corner that is cut
     * rather than rounded is recorded rounded. The outline a `ShapeableImageView` draws along its
     * shape is a `view` over it, as wide as the outline and centered on the shape's edge.
     */
    private fun shape(
        view: View,
        shown: MutableList<Wireframe>,
        from: Int,
        to: Int,
    ) {
        val box = RectF()
        val image = view is ImageView
        var first = from
        var last = to
        val corners: FloatArray
        try {
            if (image) {
                box
                    .set(
                        view.paddingLeft.toFloat(),
                        view.paddingTop.toFloat(),
                        (view.width - view.paddingRight).toFloat(),
                        (view.height - view.paddingBottom).toFloat(),
                    )
                first = 0
                last = shown.size
            } else if (!MaterialShapes.mask(view, box)) {
                return
            }
            if (box.width() <= 0f || box.height() <= 0f) return
            corners = MaterialShapes.corners(view, box)
        } catch (_: Throwable) {
            // A release of Material without these: the view is recorded as before.
            return
        }
        val limit = minOf(box.width(), box.height()) / 2f
        val radii = corners.map { points(minOf(it, limit)) }
        val holder = reading.part(view, ViewSlots.SHAPE, Wireframe.TYPE_VIEW, box.left, box.top, box.right, box.bottom)
        holder.ownerIdentifier = null
        val style = style(holder)
        style["clip"] = true
        if (radii.any { it > 0f }) style["borderRadius"] = if (radii.all { it == radii[0] }) radii[0] else radii
        for (index in first until last) {
            val child = shown.removeAt(first)
            child.x = round1(child.x - holder.x)
            child.y = round1(child.y - holder.y)
            holder.add(child)
        }
        shown.add(first, holder)
        if (!image) return
        val width =
            try {
                MaterialShapes.strokeWidth(view)
            } catch (_: Throwable) {
                0f
            }
        val color = if (width > 0f) MaterialShapes.strokeColor(view) else 0
        if (width <= 0f || Color.alpha(color) == 0) return
        val half = width / 2f
        val stroke =
            reading
                .part(
                    view,
                    ViewSlots.SHAPE_STROKE,
                    Wireframe.TYPE_VIEW,
                    box.left - half,
                    box.top - half,
                    box.right + half,
                    box.bottom + half,
                )
        stroke.ownerIdentifier = null
        val look = style(stroke)
        look["borderWidth"] = points(width)
        look["borderColor"] = PathData.hex(color)
        val outer = corners.map { points(if (it > 0f) minOf(it, limit) + half else 0f) }
        if (outer.any { it > 0f }) look["borderRadius"] = if (outer.all { it == outer[0] }) outer[0] else outer
        shown.add(first + 1, stroke)
    }

    /** True when what [view] holds is cut off at its bounds: by the view around it, or by the window. */
    private fun clipped(view: View): Boolean {
        val parent = view.parent
        return parent !is ViewGroup || parent.clipChildren
    }

    /**
     * The children of [group] in the order it draws them (rule 4), when that is not the order
     * it holds them in: a drawing order of the view's own, and a child that is raised above the
     * ones after it. Null when the two orders are the same.
     */
    private fun ordered(
        group: ViewGroup,
        count: Int,
    ): ArrayList<View>? =
        try {
            drawingOrder(group, count)
        } catch (_: Throwable) {
            // A view may answer for a drawing order of its own only while it has one turned on, which
            // only the view itself can tell: AndroidX's ViewPager fails without a page transformer.
            // Android then draws the children in the order the view holds them.
            null
        }

    private fun drawingOrder(
        group: ViewGroup,
        count: Int,
    ): ArrayList<View>? {
        // Android says which child it draws at each place from Android 10 on.
        val asks = Build.VERSION.SDK_INT >= 29
        var differs = false
        for (index in 0 until count) {
            val child = group.getChildAt(index) ?: return null
            if (child.z != 0f || (asks && group.getChildDrawingOrder(index) != index)) {
                differs = true
                break
            }
        }
        if (!differs) return null
        // As ViewGroup does it: in drawing order, each child before the ones that are raised higher.
        val list = ArrayList<View>(count)
        for (index in 0 until count) {
            val at = if (asks) group.getChildDrawingOrder(index) else index
            val child = group.getChildAt(if (at in 0 until count) at else index) ?: return null
            val z = child.z
            var insert = list.size
            while (insert > 0 && list[insert - 1].z > z) insert--
            list.add(insert, child)
        }
        return list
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
    ): Boolean =
        when (box) {
            null -> {
                false
            }

            is View -> {
                local(box, x, y) && point[0] >= 0f && point[1] >= 0f && point[0] < box.width && point[1] < box.height
            }

            is ViewPart -> {
                local(box.view, x, y) && point[0] >= box.left && point[1] >= box.top && point[0] < box.right &&
                    point[1] < box.bottom
            }

            else -> {
                compose?.contains(box, x, y) == true
            }
        }

    /** Puts the point of the window into [point], measured in [view]'s own box. False when it cannot be. */
    private fun local(
        view: View,
        x: Float,
        y: Float,
    ): Boolean {
        if (!view.isAttachedToWindow) return false
        // From the view out to the window: each view's own transform, then its place in the view around it.
        matrix.reset()
        var current = view
        while (true) {
            val own = current.matrix
            if (!own.isIdentity) matrix.postConcat(own)
            val parent = current.parent as? View ?: break
            matrix.postTranslate((current.left - parent.scrollX).toFloat(), (current.top - parent.scrollY).toFloat())
            current = parent
        }
        if (!matrix.invert(inverse)) return false
        point[0] = x
        point[1] = y
        inverse.mapPoints(point)
        return true
    }

    /** True when [box], the box of a part, is the rectangle given, in the view's pixels. */
    private fun fills(
        box: Any?,
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
    ): Boolean {
        val part = box as? ViewPart ?: return false
        return Math.abs(part.left - left) <= EDGE && Math.abs(part.top - top) <= EDGE && Math.abs(part.right - right) <= EDGE &&
            Math.abs(part.bottom - bottom) <= EDGE
    }

    private fun style(wireframe: Wireframe): MutableMap<String, Any?> =
        wireframe.style ?: LinkedHashMap<String, Any?>().also { wireframe.style = it }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

    companion object {
        /** How far apart, in pixels, two edges may be and still count as the same. */
        private const val EDGE = 0.75f

        /** How far, in points, the end of the content may lie past what a scroll view holds and still count as reached. */
        private const val END_EDGE = 0.5f
        private const val SCROLLS = ViewTraits.SCROLLS_DOWN or ViewTraits.SCROLLS_ACROSS

        private const val TOOLKIT_VIEWS = "views"
        private const val TOOLKIT_COMPOSE = "compose"
        private const val TOOLKIT_BOTH = "compose+views"

        /** The default of the option `inlineIconSize`, in points. */
        const val DEFAULT_ICON_SIZE = 36
    }
}

/**
 * Leaving out the views that show nothing, for both toolkits (feature spec 007, rule 6;
 * specs/platforms/android.md, "Views that show nothing").
 */
@RRMobileInternalApi
public object Shows {
    /** The style properties that paint something. Clipping, opacity and a transform show nothing when there is nothing to show. */
    public val PAINT: Array<String> = arrayOf("backgroundColor", "backgroundGradient", "borderWidth", "elevation")

    public fun paints(wireframe: Wireframe): Boolean {
        val style = wireframe.style ?: return false
        return PAINT.any { style.containsKey(it) }
    }

    /**
     * Leaves out a view that shows nothing. A screen is built from many views that draw nothing
     * themselves; recording each would make every event several times larger. A view with no
     * identifier and no children that paints nothing is dropped, and a view with no style and a
     * single child is replaced by that child, moved so that it stays where it is.
     */
    public fun simplify(wireframe: Wireframe): Wireframe? {
        if (wireframe.type != Wireframe.TYPE_VIEW || wireframe.identifier != null || wireframe.props != null) return wireframe
        val style = wireframe.style
        val children = wireframe.children
        if (children == null || children.isEmpty()) return if (paints(wireframe)) wireframe else null
        if (style != null || children.size > 1) return wireframe
        val child = children[0]
        child.x = Math.round((child.x + wireframe.x) * 10f) / 10f
        child.y = Math.round((child.y + wireframe.y) * 10f) / 10f
        return child
    }
}
