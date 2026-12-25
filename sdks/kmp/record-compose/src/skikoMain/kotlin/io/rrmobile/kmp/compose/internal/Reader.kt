package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlendModeColorFilter
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.positionOnScreen
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.platform.InspectableValue
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.TextUnitType
import androidx.compose.ui.unit.toSize
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.compose.ImageAddressSources
import io.rrmobile.kmp.compose.ImageUrlElement
import io.rrmobile.kmp.compose.MarkerElement
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Marker
import io.rrmobile.kmp.internal.NativeRead
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.Wireframe
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.round

/**
 * Reads the Compose trees on screen into wireframes (feature spec 013). It runs on the thread
 * that runs Compose, changes nothing, and makes and reads no pixel.
 */
internal class Reader(
    private val roots: Roots,
    private val source: IdSource = IdSource(),
) {
    /** Wireframe IDs by node and by box of that node. A node keeps its ID for as long as Compose keeps the node. */
    private val ids = HashMap<Long, Int>()
    private var live = HashSet<Long>()

    /** The texts inside inputs that repeated what was typed when they were last read, by the node's key. */
    private val repeated = HashMap<Long, String>()

    /** The native views of the reading that is being made, and the window it is in now. */
    private var natives = ArrayList<NativeRead>()
    private var windowIndex = 0

    private var tree: Tree = FullTree
    private lateinit var privacy: Privacy
    private var scale = 1f

    /** The trees of the last reading. The first is the one the root wireframe stands for. */
    private var tops: List<LayoutInfo> = emptyList()

    /**
     * Where the trees of the last reading are on the screen now, in points, the root wireframe's
     * first. `null` while that one has no place.
     */
    fun frames(): List<Rect>? {
        val frames = ArrayList<Rect>()
        for ((index, top) in tops.withIndex()) {
            val at = (if (top.isAttached) screenPosition(top) else null) ?: if (index == 0) return null else continue
            frames.add(Rect(at.x / scale, at.y / scale, (at.x + top.width) / scale, (at.y + top.height) / scale))
        }
        return frames.takeIf { it.isNotEmpty() }
    }

    /**
     * [ignored] is an ignore marker around the node: it reaches a native view, which the platform's
     * SDK reads. [input] is what was typed in the input around the node, and [insideProgress] is true
     * inside a progress indicator.
     */
    private class Context(
        val masking: Inherited,
        val insideControl: Boolean,
        val ignored: Boolean = false,
        val input: TypedText? = null,
        val insideProgress: Boolean = false,
    )

    /** One box of a node: the place of one layout step of its modifiers. */
    private class Box(
        val coordinates: LayoutCoordinates,
        val index: Int,
    ) {
        val style = LinkedHashMap<String, Any?>()
        var moveX = 0f
        var moveY = 0f
        var layered = false
        var content = false
        val under = ArrayList<Wireframe>()
        val over = ArrayList<Wireframe>()
        var last = index
        var extra: MutableMap<String, Any?>? = null

        /** True when drawing code drew something in this box that is not recorded. */
        var leftOut = false
        val painted: Boolean get() = PAINT_KEYS.any { it in style } || under.isNotEmpty() || over.isNotEmpty()
        val shows: Boolean get() = style.isNotEmpty() || under.isNotEmpty() || over.isNotEmpty()
    }

    /**
     * One reading, or `null` while no tree is on screen. [main] is the top node of the tree the
     * root composable is in, where it is known, and [density] is how many pixels a point is there.
     */
    fun read(
        main: LayoutInfo?,
        density: Float,
        tree: Tree,
        privacy: Privacy,
        screenName: String,
    ): Reading? {
        this.tree = tree
        this.privacy = privacy
        live = HashSet()
        drawnPainters = HashSet()
        drawnImages = HashSet()
        natives = ArrayList()
        capture = null
        walks++
        val tops = roots.tops(main).filter { it.isAttached }
        this.tops = tops
        val first = tops.firstOrNull() ?: return null
        // The density the app's content is laid out with: the top node of a window does not carry it.
        scale = density.takeIf { it > 0f } ?: 1f
        val root = Wireframe(RecordingSession.ROOT_ID, "root")
        root.width = (first.width / scale).toDouble()
        root.height = (first.height / scale).toDouble()
        val origin = screenPosition(first)
        val scrims = HashSet<Int>()
        for ((index, top) in tops.withIndex()) {
            // The scrim Compose draws behind a dialog, over everything under the dialog (feature spec 013, rule 36).
            val scrim = if (index > 0) roots.scrim(top)?.takeIf { it.alpha > 0f } else null
            if (scrim != null) {
                val shade = Wireframe(id(top, SCRIM_PART), "view")
                shade.width = root.width
                shade.height = root.height
                shade.style["backgroundColor"] = hex(scrim)
                scrims.add(shade.id)
                root.children.add(shade)
            }
            windowIndex = root.children.size
            val window = node(top, null, Context(Inherited.None, false), keep = true) ?: continue
            if (index > 0) {
                // A dialog that is a window of its own stands where it is on the screen (rule 24).
                val at = screenPosition(top)
                if (origin != null && at != null) {
                    window.x = ((at.x - origin.x) / scale).toDouble()
                    window.y = ((at.y - origin.y) / scale).toDouble()
                }
            }
            root.children.add(window)
        }
        ids.keys.retainAll(live)
        vectors.keys.retainAll(drawnPainters)
        // A progress indicator that left the screen is read again when it comes back.
        held.values.retainAll { it.seen == walks }
        repeated.keys.retainAll(live)
        return Reading(
            root,
            scale.toDouble(),
            first.layoutDirection == LayoutDirection.Rtl,
            screenName,
            tree.limited,
            ComposeInternals.BUILT_WITH,
            natives,
            scrims,
        )
    }

    private fun screenPosition(info: LayoutInfo): Offset? =
        try {
            info.coordinates.positionOnScreen().takeIf { it.isSpecified }
        } catch (_: Throwable) {
            null
        }

    /**
     * True for a text inside an input that repeats what was typed there, where the input's value is
     * masked. An unmask marker inside the input shows such a text, but never a password's.
     *
     * A text found to repeat the value stays so for as long as it is the same: a digit that was
     * deleted can be on the screen for a moment after the value has let go of it.
     */
    private fun repeats(
        info: LayoutInfo,
        text: String,
        input: TypedText,
        masking: Inherited,
    ): Boolean {
        if (!input.masked || (masking == Inherited.Unmask && !input.password)) return false
        val key = info.semanticsId.toLong() shl 12
        val repeats = repeated[key] == text || input.isRepeatedBy(text)
        if (repeats) repeated[key] = text
        return repeats
    }

    private fun id(
        info: LayoutInfo,
        part: Int,
    ): Int {
        val key = (info.semanticsId.toLong() shl 12) or part.toLong()
        live.add(key)
        capture?.add(key)
        return ids.getOrPut(key) { source.take() }
    }

    /** The wireframe of a node with everything inside it, or `null` when the node is left out. */
    private fun node(
        info: LayoutInfo,
        parent: LayoutCoordinates?,
        context: Context,
        keep: Boolean = false,
    ): Wireframe? {
        if (!info.isAttached || !info.isPlaced) return null
        val modifiers = info.getModifierInfo()
        val semantics = tree.semantics(info)
        val identifier = semantics?.getOrNull(SemanticsProperties.TestTag)
        val markers = HashSet<Marker>()
        var address: String? = null
        for (modifier in modifiers) {
            when (val element = modifier.modifier) {
                is MarkerElement -> markers.add(element.marker)

                // Only an http or https address is recorded. With any other the node is read as if it had no marker.
                is ImageUrlElement -> if (Privacy.isNetworkAddress(element.url)) address = element.url
            }
        }
        val outer = modifiers.firstOrNull()?.coordinates ?: info.coordinates

        // Block wins over everything, and nothing inside a blocked node is read (rule 22).
        if (privacy.isBlocked(markers, identifier)) return placeholder(info, outer, parent, "blocked")
        if (tree.holdsNativeView(info)) {
            // Where the platform's own SDK reads native views, the node is a view that SDK fills, and
            // this SDK's markers around it go with it (feature spec 014, rules 36 and 38).
            val view = tree.nativeView(info) ?: return placeholder(info, outer, parent, "native")
            val wireframe = placeholder(info, outer, parent, null)
            val mask =
                when (privacy.inherit(context.masking, markers, identifier, false)) {
                    Inherited.Mask -> true
                    Inherited.Unmask -> false
                    Inherited.None -> null
                }
            natives.add(NativeRead(wireframe, view, mask, context.ignored || privacy.isIgnored(markers, identifier), windowIndex))
            return wireframe
        }

        val sensitive = semantics?.contains(SemanticsProperties.IsSensitiveData) == true
        val editable = semantics?.getOrNull(SemanticsProperties.EditableText)
        // Inside an input a text is one that was drawn, which has a layout. One with none is only said to
        // a screen reader, and can be what was typed: Material 3 1.5 says it there beside a prefix or a suffix.
        val said = editable == null && context.input != null && semantics?.contains(SemanticsActions.GetTextLayoutResult) != true
        val texts = if (editable == null && !said) semantics?.getOrNull(SemanticsProperties.Text) else null
        val control = if (editable == null && texts == null) controlOf(semantics, info) else null
        // A text shows its letters and an input its value: neither is read from what it draws.
        val plain = editable == null && texts == null
        val childNodes = tree.children(info)
        val leaf = childNodes.isEmpty()

        // A progress indicator that keeps its frame is what it was when it was last read
        // (specs/platforms/android.md, "Controls", rule 4).
        val frame = if (control?.type == "progress") frameOf(info, control) else null
        if (frame != null && frame.still) stillFrame(frame, parent)?.let { return it }
        val captureAround = capture
        if (frame != null) capture = ArrayList()

        val progress = context.insideProgress || control?.type == "progress"
        val nodes = tree.modifierNodes(info)?.takeIf { it.size == modifiers.size }
        // Compose's text fields draw their letters, cursor and selection in code, in a node that has
        // a child, and the input records its value instead: inside an input only a node with no
        // children is recorded with its drawing ("Images and placeholders", rule 6).
        val boxes = boxes(info, modifiers, nodes, shapes = plain, code = plain && (leaf || context.input == null), progress = progress)
        var picture = picture
        // The marker wins over an address that a module found in an image library's own modifier
        // (feature spec 013, rules 61 and 62). Nothing inside a blocked node comes this far.
        if (address == null && plain) {
            val sourced = sourcedAddress(modifiers)
            if (sourced != null) {
                address = sourced.address
                if (picture == null && sourced.scale != null) picture = Picture(null, sourced.scale, null)
            }
        }
        val leftOut = leftOut
        // A node that paints a picture, carries the image URL marker or has the Image role is an image ("Images and placeholders", rule 1).
        val isImage = plain && (picture != null || address != null || semantics?.getOrNull(SemanticsProperties.Role) == Role.Image)
        val kept = keptBoxes(boxes, typed = !plain || isImage, keepLeftOut = plain && leaf && !isImage)

        val inner = kept.last()
        val scroll = scrollOf(semantics, boxes)
        // An input is read before the views inside it: a text among them can repeat what was typed.
        var typed: TypedText? = null
        var value = ""
        var inputType = ""
        var layout: TextLayoutResult? = null
        if (editable != null) {
            val whole = semantics.getOrNull(SemanticsProperties.InputText)?.text ?: editable.text
            // A field that shows one sign for every letter hides what was typed, also when it
            // does not say it is a password: it is one for the recording.
            val shown = editable.text
            val hidden = shown != whole && shown.length == whole.length && shown.isNotEmpty() && shown.all { it == shown[0] }
            val keyboard = keyboardOf(modifiers, nodes)
            // A password keyboard makes a password input, whatever else the field says (specs/platforms/android.md, "Inputs", rule 2).
            val password =
                hidden || semantics.contains(SemanticsProperties.Password) ||
                    keyboard == KeyboardType.Password || keyboard == KeyboardType.NumberPassword
            layout = layoutOf(semantics)
            // The first row that fits, from the top of the table of specs/platforms/android.md, "Inputs".
            val kind =
                when {
                    semantics.getOrNull(SemanticsProperties.Role) == Role.DropdownList -> InputKind.Select
                    keyboard == KeyboardType.Email -> InputKind.Email
                    keyboard == KeyboardType.Number || keyboard == KeyboardType.Decimal -> InputKind.Number
                    keyboard == KeyboardType.Phone -> InputKind.Tel
                    keyboard == KeyboardType.Uri -> InputKind.Url
                    semantics.getOrNull(SemanticsProperties.ImeAction) == ImeAction.Search -> InputKind.Search
                    whole.contains('\n') || (layout?.lineCount ?: 1) > 1 -> InputKind.Textarea
                    else -> InputKind.Text
                }
            val (recorded, isMasked) = privacy.input(whole, kind, password, markers, identifier, sensitive, context.masking)
            value = recorded
            inputType = if (password) "password" else kind.key
            typed = TypedText(whole, shown, isMasked, password)
        }
        val inside =
            Context(
                privacy.inherit(context.masking, markers, identifier, sensitive),
                context.insideControl || control != null,
                context.ignored || privacy.isIgnored(markers, identifier),
                typed ?: context.input,
                progress,
            )
        val children = ArrayList<Wireframe>()
        for (child in childNodes) {
            val wireframe = node(child, inner.coordinates, inside) ?: continue
            if (scroll != null && inner.last < scroll.step) {
                wireframe.x += scroll.x
                wireframe.y += scroll.y
            }
            children.add(wireframe)
        }

        var type = "view"
        var ignored = false
        var focused = false
        var drawnLeaf = false
        val props = LinkedHashMap<String, Any?>()
        val textStyle = LinkedHashMap<String, Any?>()
        if (identifier != null) props["identifier"] = identifier
        if (semantics?.contains(SemanticsProperties.Disabled) == true) props["disabled"] = true
        when {
            editable != null -> {
                type = "input"
                props["inputType"] = inputType
                props["value"] = value
                if (typed?.masked == true) props["masked"] = true
                ignored = privacy.isIgnored(markers, identifier)
                // A change of it is a focus or a blur in the recording (specs/platforms/kmp.md, "How the UI is observed").
                focused = semantics.getOrNull(SemanticsProperties.Focused) == true
                layout?.let { textStyle(it, info, textStyle) }
            }

            texts != null -> {
                type = "text"
                layout = semantics?.let { layoutOf(it) }
                val whole = layout?.layoutInput?.text?.text ?: texts.joinToString("\n") { it.text }
                val read = if (layout != null) readText(layout, whole, info, textStyle) else null
                // What the screen showed: the text the device cut short, with U+FFFC for each inline view.
                val shown = read?.text ?: whole
                val input = context.input
                val repeats = input != null && repeats(info, whole, input, privacy.inherit(context.masking, markers, identifier, sensitive))
                // Not with the app's function: it is written for a whole value, and one that leaves the
                // last sign would leave every box of a code.
                val (text, masked) =
                    if (repeats) {
                        Privacy.defaultTextMask(shown) to true
                    } else {
                        privacy.text(shown, markers, identifier, sensitive, context.masking, whole)
                    }
                props["text"] = text
                if (masked) props["masked"] = true
                // Offsets into the text only mean something while the masked text has the same
                // length (specs/format/wireframes.md, "Masked text").
                if (read != null && text.length == shown.length) {
                    props["lineBreaks"] = read.breaks
                    if (read.spans.isNotEmpty()) props["spans"] = read.spans
                    // Each inline box stands on a U+FFFC character, which the built-in mask leaves in place.
                    val slots = read.slots
                    if (slots.isNotEmpty() &&
                        slots.all { text.getOrNull(it.offset) == InlineText.OBJECT }
                    ) {
                        props["inline"] = inline(slots, children)
                    }
                }
                // Only a view and an input hold other wireframes. What Compose placed among the
                // letters is in the inline boxes, and belongs to the text.
                children.clear()
            }

            isImage && children.isEmpty() && inner.under.isEmpty() && inner.over.isEmpty() -> {
                type = imageInto(picture, address, identifier, info, props)
            }

            plain && leaf && !isImage -> {
                // A node with no children that draws in code in one box is that drawing. One that
                // drew only what cannot be recorded, such as a text or a bitmap, is a placeholder
                // ("Images and placeholders", rule 4; feature 003).
                val drawing = leafDrawing(kept)
                if (drawing != null) {
                    type = "image"
                    props["vector"] = drawing
                    drawnLeaf = true
                } else if (leftOut && kept.none { it.shows }) {
                    type = "placeholder"
                    props["label"] = "drawing"
                }
            }
        }
        if (scroll != null) {
            if (scroll.lazy) {
                inner.style["clip"] = true
            } else {
                val viewport = kept.lastOrNull { it.index < scroll.step } ?: kept.first()
                scroll.into(viewport.props(props, kept))
            }
        }

        // The boxes as wireframes, from the outside in. The node's own ID is the innermost one's.
        fun build(
            position: Int,
            around: Box?,
        ): Wireframe {
            val box = kept[position]
            val isInner = position == kept.lastIndex
            val wireframe = Wireframe(id(info, if (isInner) 0 else 1 + position), if (isInner) type else "view")
            place(wireframe, box, around?.coordinates ?: parent)
            if (scroll != null && around != null && around.last < scroll.step && box.index >= scroll.step) {
                wireframe.x += scroll.x
                wireframe.y += scroll.y
            }
            wireframe.style.putAll(box.style)
            box.extra?.let { wireframe.props.putAll(it) }
            wireframe.children.addAll(box.under)
            if (isInner) {
                wireframe.props.putAll(props)
                wireframe.style.putAll(textStyle)
                wireframe.ignored = ignored
                wireframe.focused = focused
                if (drawnLeaf) drawnImages.add(wireframe)
                if (isImage && type == "view") {
                    // A picture behind the node's children: an image among them, before them.
                    val pictureProps = LinkedHashMap<String, Any?>()
                    val image = Wireframe(id(info, PICTURE_PART), imageInto(picture, address, identifier, info, pictureProps))
                    image.width = wireframe.width
                    image.height = wireframe.height
                    image.props.putAll(pictureProps)
                    wireframe.children.add(image)
                }
                wireframe.children.addAll(children)
            } else {
                wireframe.children.add(build(position + 1, box))
            }
            wireframe.children.addAll(box.over)
            return if (isInner && control != null) asControl(wireframe, control, info) else wireframe
        }
        val result = build(0, null)
        var placedBy = kept[0].coordinates
        var movedX = kept[0].moveX
        var movedY = kept[0].moveY
        if (control != null && result.type == control.type && result.children.isEmpty() && !paints(result) && kept.size == 1 &&
            placedBy !== info.coordinates
        ) {
            // A control that shows nothing the reader can read: the replay draws its own, in the
            // box the control is drawn in, inside any padding around it.
            placedBy = info.coordinates
            movedX = 0f
            movedY = 0f
            val at = if (parent == null) Offset.Zero else tree.offset(placedBy, parent)
            result.x = (at.x / scale).toDouble()
            result.y = (at.y / scale).toDouble()
            result.width = (placedBy.size.width / scale).toDouble()
            result.height = (placedBy.size.height / scale).toDouble()
        }
        if (frame != null) {
            frame.result = result
            frame.box = placedBy
            frame.moveX = movedX
            frame.moveY = movedY
            frame.keys = capture ?: emptyList()
            captureAround?.addAll(frame.keys)
            capture = captureAround
        }

        // Views that show nothing (the Android page's rules for Compose, which this reader keeps).
        if (!keep && !context.insideControl && control == null && result.type == "view" && kept.size == 1 && identifier == null) {
            val box = kept[0]
            if (result.children.isEmpty() && !box.painted && result.props.isEmpty()) return null
            if (result.children.size == 1 && !box.shows && result.props.isEmpty()) {
                val only = result.children[0]
                only.x += result.x
                only.y += result.y
                return only
            }
        }
        return result
    }

    private fun Box.props(
        props: MutableMap<String, Any?>,
        kept: List<Box>,
    ): MutableMap<String, Any?> {
        if (this === kept.last()) return props
        return extra ?: LinkedHashMap<String, Any?>().also { extra = it }
    }

    /** A placeholder with [label], or with none a view with nothing inside it, at the box of the node. */
    private fun placeholder(
        info: LayoutInfo,
        box: LayoutCoordinates,
        parent: LayoutCoordinates?,
        label: String?,
    ): Wireframe {
        val wireframe = Wireframe(id(info, 0), if (label == null) "view" else "placeholder")
        val at = if (parent == null) Offset.Zero else tree.offset(box, parent)
        wireframe.x = (at.x / scale).toDouble()
        wireframe.y = (at.y / scale).toDouble()
        wireframe.width = (box.size.width / scale).toDouble()
        wireframe.height = (box.size.height / scale).toDouble()
        if (label != null) wireframe.props["label"] = label
        return wireframe
    }

    private fun place(
        wireframe: Wireframe,
        box: Box,
        within: LayoutCoordinates?,
    ) {
        val at = if (within == null) Offset.Zero else tree.offset(box.coordinates, within)
        wireframe.x = ((at.x + box.moveX) / scale).toDouble()
        wireframe.y = ((at.y + box.moveY) / scale).toDouble()
        wireframe.width = (box.coordinates.size.width / scale).toDouble()
        wireframe.height = (box.coordinates.size.height / scale).toDouble()
    }

    // ---- The boxes of one node ----

    private class Picture(
        val painter: Painter?,
        val scale: ContentScale?,
        val filter: ColorFilter?,
    )

    /** The paths of the pictures on screen, kept for as long as their painters are drawn: an icon is read once. */
    private val vectors = HashMap<Painter, List<Map<String, Any?>>?>()
    private var drawnPainters = HashSet<Painter>()

    /** What an image wireframe says of its picture: how it fits, and its paths when it is drawn from paths. */
    private fun pictureInto(
        picture: Picture,
        info: LayoutInfo,
        props: MutableMap<String, Any?>,
    ) {
        fitOf(picture.scale)?.let { props["fit"] = it }
        val painter = picture.painter ?: return
        if (tree.limited) return
        val vector = ComposeInternals.vector(painter) ?: return
        drawnPainters.add(painter)
        val paths = vectors.getOrPut(painter) { DrawRecorder.paths(vector, info.density, info.layoutDirection) } ?: return
        val map = LinkedHashMap<String, Any?>()
        map["width"] = number(vector.width)
        map["height"] = number(vector.height)
        // The modifier's tint wins over the picture's own. Only a tint is recorded, no other color filter.
        val tint = (picture.filter ?: vector.tint) as? BlendModeColorFilter
        if (tint != null && tint.blendMode == BlendMode.SrcIn) map["tint"] = hex(tint.color)
        map["children"] =
            if (vector.autoMirror && info.layoutDirection == LayoutDirection.Rtl) {
                listOf(linkedMapOf("type" to "group", "transform" to listOf(-1, 0, 0, 1, number(vector.width), 0), "children" to paths))
            } else {
                paths
            }
        props["vector"] = map
    }

    /**
     * What an image says of its picture, and its type: `image`, or `placeholder` when
     * `transformImageUrlFn` kept its address back (specs/api/privacy.md, "Image URLs"). An image
     * with an address is recorded by it, and not by its paths.
     */
    private fun imageInto(
        picture: Picture?,
        address: String?,
        identifier: String?,
        info: LayoutInfo,
        props: MutableMap<String, Any?>,
    ): String {
        if (address == null) {
            if (picture != null) pictureInto(picture, info, props)
            return "image"
        }
        val url = privacy.imageUrl(address, identifier)
        if (url == null) {
            // The function kept the address back: a placeholder, and nothing about the image.
            props["label"] = "image"
            return "placeholder"
        }
        fitOf(picture?.scale)?.let { props["fit"] = it }
        props["src"] = url
        return "image"
    }

    /** The picture the node paints, found while its modifiers are read. */
    private var picture: Picture? = null

    /** True when drawing code of the node drew something that is not recorded, found while its modifiers are read. */
    private var leftOut = false

    /** The images of this reading that hold a drawing made in code: they show more than a picture does. */
    private var drawnImages = HashSet<Wireframe>()

    /**
     * The boxes of a node, with what its modifiers say and draw. [shapes] is false for a text and
     * an input, whose drawing is not read. [code] is false where drawing code is not run, and
     * [progress] is true in a progress indicator, where a drawing node of a library's own is run
     * like drawing code (specs/platforms/android.md, "Controls", rule 4).
     */
    private fun boxes(
        info: LayoutInfo,
        modifiers: List<androidx.compose.ui.layout.ModifierInfo>,
        nodes: List<Modifier.Node>?,
        shapes: Boolean,
        code: Boolean,
        progress: Boolean,
    ): List<Box> {
        picture = null
        leftOut = false
        val boxes = ArrayList<Box>()
        val drawNodes = ArrayList<DrawModifierNode>()
        var parts = EXTRA_PART
        var drawings = 0
        for ((index, entry) in modifiers.withIndex()) {
            val modifier = entry.modifier
            if (modifier is MarkerElement || modifier is ImageUrlElement) continue
            val box =
                boxes.lastOrNull()?.takeIf { it.coordinates === entry.coordinates }
                    ?: Box(entry.coordinates, boxes.size).also { boxes.add(it) }
            val size = entry.coordinates.size.toSize()
            val described = modifier as? InspectableValue
            val name = described?.nameFallback
            val node = nodes?.get(index)
            when (name) {
                "graphicsLayer" -> {
                    val values = valuesOf(described)
                    layer(
                        box,
                        size,
                        info,
                        alpha = values["alpha"] as? Float ?: 1f,
                        scaleX = values["scaleX"] as? Float ?: 1f,
                        scaleY = values["scaleY"] as? Float ?: 1f,
                        rotation = values["rotationZ"] as? Float ?: 0f,
                        moveX = values["translationX"] as? Float ?: 0f,
                        moveY = values["translationY"] as? Float ?: 0f,
                        elevation = values["shadowElevation"] as? Float ?: 0f,
                        shape = values["shape"] as? Shape,
                        clip = values["clip"] as? Boolean ?: false,
                        origin = values["transformOrigin"] as? TransformOrigin,
                    )
                    continue
                }

                "shadow" -> {
                    val values = valuesOf(described)
                    val elevation = (values["elevation"] as? Dp)?.value ?: 0f
                    if (elevation > 0f) box.style["elevation"] = number(elevation)
                    val shape = values["shape"] as? Shape
                    if (shape != null) radius(box, shape, size, info)
                    if (values["clip"] == true) box.style["clip"] = true
                    continue
                }

                "paint" -> {
                    val values = valuesOf(described)
                    picture =
                        Picture(
                            values["painter"] as? Painter,
                            values["contentScale"] as? ContentScale,
                            values["colorFilter"] as? ColorFilter,
                        )
                    val alpha = values["alpha"] as? Float ?: 1f
                    if (alpha < 1f) box.style["opacity"] = number(alpha)
                    continue
                }

                // A border says its width, its color and its shape, whatever its shape is.
                "border" -> {
                    if (border(box, valuesOf(described), size, info)) continue
                }
            }
            if (node == null) continue
            val layer =
                try {
                    ComposeInternals.layerBlock(node, size, info.density)
                } catch (_: Throwable) {
                    null
                }
            if (layer != null) {
                layer(
                    box,
                    size,
                    info,
                    layer.alpha,
                    layer.scaleX,
                    layer.scaleY,
                    layer.rotationZ,
                    layer.translationX,
                    layer.translationY,
                    layer.shadowElevation,
                    layer.shape,
                    layer.clip,
                    layer.transformOrigin,
                )
                continue
            }
            if (!shapes) continue
            drawNodes.clear()
            ComposeInternals.drawNodes(node, drawNodes)
            // What a node draws with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache` is
            // a drawing made in code (feature spec 013, rule 12; specs/platforms/android.md,
            // "Images and placeholders", rules 4 and 5). Those three modifiers say their names.
            if (name in DRAWING_CODE || (progress && name !in BOX_MODIFIERS)) {
                if (!code) continue
                for (drawNode in drawNodes) {
                    if (drawings >= MAX_DRAWINGS) break
                    val part = DRAWING_PART + 2 * drawings++
                    val drawn = DrawRecorder.drawing(drawNode, size, info.density, info.layoutDirection) ?: continue
                    if (drawn.leftOut) {
                        leftOut = true
                        box.leftOut = true
                    }
                    // What an outer modifier draws before its content comes first, and what it draws after comes last.
                    drawn.behind?.let { box.under.add(drawingImage(info, part, size, it)) }
                    drawn.over?.let { box.over.add(0, drawingImage(info, part + 1, size, it)) }
                }
                continue
            }
            for (drawNode in drawNodes) {
                // A background of a shape that is no rounded rectangle is recorded as a rectangle
                // (specs/platforms/android.md, "What Compose does not give").
                val shapes =
                    DrawRecorder.shapes(drawNode, size, info.density, info.layoutDirection, anyShapeIsItsBox = name in BACKGROUNDS)
                        ?: continue
                for (shape in shapes) {
                    if (parts - EXTRA_PART >= MAX_SHAPES) break
                    if (drawn(box, shape, size, info, parts)) parts++
                }
            }
        }
        if (boxes.isEmpty() || boxes.last().coordinates !== info.coordinates) boxes.add(Box(info.coordinates, boxes.size))
        boxes.last().content = true
        return boxes
    }

    /** An image that holds one drawing made in code, in the box it was drawn in. */
    private fun drawingImage(
        info: LayoutInfo,
        part: Int,
        size: Size,
        drawing: Map<String, Any?>,
    ): Wireframe {
        val image = Wireframe(id(info, part), "image")
        image.width = (size.width / scale).toDouble()
        image.height = (size.height / scale).toDouble()
        image.props["vector"] = drawing
        drawnImages.add(image)
        return image
    }

    /**
     * All that a node with no children drew in code, as one drawing: when it drew in one box,
     * and nothing else is drawn there. The images that held the parts are taken out of the box.
     */
    private fun leafDrawing(kept: List<Box>): Map<String, Any?>? {
        val inner = kept.last()
        val all = inner.under + inner.over
        if (all.isEmpty() || all.any { it !in drawnImages }) return null
        for (index in 0 until kept.lastIndex) {
            if (kept[index].under.any { it in drawnImages } || kept[index].over.any { it in drawnImages }) return null
        }
        val children = ArrayList<Any?>()
        for (image in all) children.addAll(((image.props["vector"] as? Map<*, *>)?.get("children") as? List<*>) ?: return null)
        val first = all[0].props["vector"] as? Map<*, *> ?: return null
        inner.under.clear()
        inner.over.clear()
        return linkedMapOf("width" to first["width"], "height" to first["height"], "children" to children)
    }

    /**
     * A border, from what the modifier says about itself: its width, its color and its shape.
     * False when it does not say, and the border is then read from what its node draws.
     */
    private fun border(
        box: Box,
        values: Map<String, Any?>,
        size: Size,
        info: LayoutInfo,
    ): Boolean {
        val width = values["width"] as? Dp ?: return false
        val brush = values["brush"] as? Brush ?: (values["color"] as? Color)?.let { SolidColor(it) } ?: return false
        val color = colorOf(brush, 1f) ?: return false
        // Compose draws a border in whole pixels, a hairline one pixel wide, and never wider than half the box.
        val pixels = if (width == Dp.Hairline) 1f else ceil(width.value * info.density.density)
        val stroke = minOf(pixels, ceil(minOf(size.width, size.height) / 2))
        if (!(stroke > 0f)) return true
        box.style["borderWidth"] = number(stroke / scale)
        box.style["borderColor"] = color
        (values["shape"] as? Shape)?.let { radius(box, it, size, info) }
        return true
    }

    private class Sourced(
        val address: String,
        val scale: ContentScale?,
    )

    /**
     * The address that a module of the SDK's finds in what one of the node's modifiers says about
     * itself, such as the request of an image library's own modifier (feature spec 013, rules 59,
     * 60 and 64). Only a modifier whose name a source asked for is read, so a node costs nothing
     * where no module was installed.
     */
    private fun sourcedAddress(modifiers: List<androidx.compose.ui.layout.ModifierInfo>): Sourced? {
        val sources = ImageAddressSources.all
        if (sources.isEmpty()) return null
        for (entry in modifiers) {
            val described = entry.modifier as? InspectableValue ?: continue
            val name =
                try {
                    described.nameFallback
                } catch (_: Throwable) {
                    null
                } ?: continue
            var values: Map<String, Any?>? = null
            for (source in sources) {
                if (name !in source.modifierNames) continue
                val read = values ?: valuesOf(described).also { values = it }
                val found =
                    try {
                        source.addressOf(name, read)
                    } catch (_: Throwable) {
                        // A library's release that says something else gives no address (rule 65).
                        null
                    }
                if (found != null && Privacy.isNetworkAddress(found)) return Sourced(found, read["contentScale"] as? ContentScale)
            }
        }
        return null
    }

    private fun valuesOf(described: InspectableValue): Map<String, Any?> {
        val values = HashMap<String, Any?>()
        try {
            for (element in described.inspectableElements) values[element.name] = element.value
        } catch (_: Throwable) {
            // A modifier that cannot say what it is: its values are left out.
        }
        return values
    }

    private fun layer(
        box: Box,
        size: Size,
        info: LayoutInfo,
        alpha: Float,
        scaleX: Float,
        scaleY: Float,
        rotation: Float,
        moveX: Float,
        moveY: Float,
        elevation: Float,
        shape: Shape?,
        clip: Boolean,
        origin: TransformOrigin?,
    ) {
        if (alpha < 1f) {
            box.style["opacity"] = number(alpha * ((box.style["opacity"] as? Double)?.toFloat() ?: 1f))
            box.layered = true
        }
        if (clip) {
            box.style["clip"] = true
            if (shape != null) radius(box, shape, size, info)
        }
        if (elevation > 0f) {
            box.style["elevation"] = number(elevation / scale)
            if (shape != null) radius(box, shape, size, info)
        }
        if (rotation != 0f || scaleX != 1f || scaleY != 1f) {
            val transform = LinkedHashMap<String, Any?>()
            if (rotation != 0f) transform["rotation"] = number(rotation)
            if (scaleX != 1f) transform["scaleX"] = number(scaleX)
            if (scaleY != 1f) transform["scaleY"] = number(scaleY)
            if (origin != null && (origin.pivotFractionX != 0.5f || origin.pivotFractionY != 0.5f)) {
                transform["originX"] = number(origin.pivotFractionX)
                transform["originY"] = number(origin.pivotFractionY)
            }
            box.style["transform"] = transform
            box.layered = true
        }
        // A move is recorded in x and y, not as a transform.
        box.moveX += moveX
        box.moveY += moveY
    }

    private fun radius(
        box: Box,
        shape: Shape,
        size: Size,
        info: LayoutInfo,
    ) {
        if ("borderRadius" in box.style) return
        val outline =
            try {
                shape.createOutline(size, info.layoutDirection, info.density)
            } catch (_: Throwable) {
                return
            }
        // An outline that is a path counts as a rounded rectangle when the path is one that
        // fills the box. Any other shape is a rectangle (specs/platforms/android.md, "Boxes of
        // one view", rule 13).
        val corners =
            when (outline) {
                is Outline.Rounded -> {
                    val rect = outline.roundRect
                    listOf(
                        rect.topLeftCornerRadius.x,
                        rect.topRightCornerRadius.x,
                        rect.bottomRightCornerRadius.x,
                        rect.bottomLeftCornerRadius.x,
                    )
                }

                is Outline.Generic -> {
                    val rounded =
                        try {
                            DrawRecorder.roundedRect(outline.path)
                        } catch (_: Throwable) {
                            null
                        } ?: return
                    val bounds = rounded.first
                    if (abs(bounds.left) > NEAR || abs(bounds.top) > NEAR || abs(bounds.right - size.width) > NEAR ||
                        abs(bounds.bottom - size.height) > NEAR
                    ) {
                        return
                    }
                    rounded.second.toList()
                }

                else -> {
                    return
                }
            }
        if (corners.all { it <= 0f }) return
        box.style["borderRadius"] = if (corners.all { it == corners[0] }) number(corners[0] / scale) else corners.map { number(it / scale) }
    }

    /** Puts one drawn shape on its box. True when it became a wireframe of its own. */
    private fun drawn(
        box: Box,
        shape: FilledShape,
        size: Size,
        info: LayoutInfo,
        part: Int,
    ): Boolean {
        val half = (shape.stroke ?: 0f) / 2
        val bounds = Rect(shape.bounds.left - half, shape.bounds.top - half, shape.bounds.right + half, shape.bounds.bottom + half)
        if (bounds.width <= 0f || bounds.height <= 0f) return false
        val whole =
            abs(bounds.left) < NEAR && abs(bounds.top) < NEAR && abs(bounds.right - size.width) < NEAR &&
                abs(bounds.bottom - size.height) < NEAR
        val radius = shape.radius?.let { if (it > 0f) it + half else 0f }
        val style: MutableMap<String, Any?>
        var made = false
        if (whole && (shape.stroke != null || !shape.afterContent)) {
            style = box.style
        } else {
            val wireframe = Wireframe(id(info, part), "view")
            wireframe.x = (bounds.left / scale).toDouble()
            wireframe.y = (bounds.top / scale).toDouble()
            wireframe.width = (bounds.width / scale).toDouble()
            wireframe.height = (bounds.height / scale).toDouble()
            (if (shape.afterContent) box.over else box.under).add(wireframe)
            style = wireframe.style
            made = true
        }
        val radii = shape.radii
        if (radii != null) {
            // A shape whose corners differ: top left, top right, bottom right, bottom left.
            if ("borderRadius" !in style) style["borderRadius"] = radii.map { number((if (it > 0f) it + half else 0f) / scale) }
        } else if (radius != null && radius > 0f && "borderRadius" !in style) {
            style["borderRadius"] = number(radius / scale)
        }
        if (shape.stroke != null) {
            style["borderWidth"] = number(shape.stroke / scale)
            colorOf(shape.brush, shape.alpha)?.let { style["borderColor"] = it }
            return made
        }
        val brush = shape.brush
        if (brush is SolidColor) {
            val color = brush.value.copy(alpha = brush.value.alpha * shape.alpha)
            val under = style[BACKGROUND] as? Color
            val mixed = if (under == null) color else over(color, under)
            // Kept only on a box, which takes it out again: a wireframe of the shape's own is recorded as it is.
            if (!made) style[BACKGROUND] = mixed
            style["backgroundColor"] = hex(mixed)
        } else {
            val gradient = ComposeInternals.gradient(brush)
            if (gradient != null) {
                gradientOf(gradient, bounds.size, shape.alpha)?.let { style["backgroundGradient"] = it }
            } else {
                colorOf(brush, shape.alpha)?.let { style["backgroundColor"] = it }
            }
        }
        return made
    }

    /**
     * The boxes that become wireframes. Boxes that lie on each other are one where that looks
     * the same; a box that shows nothing is left out, but for the one the content is in.
     */
    private fun keptBoxes(
        boxes: List<Box>,
        typed: Boolean,
        keepLeftOut: Boolean,
    ): List<Box> {
        val merged = ArrayList<Box>()
        for (box in boxes) {
            val before = merged.lastOrNull()
            if (before != null && sameBox(before, box)) {
                for ((key, value) in box.style) if (key !in before.style) before.style[key] = value
                before.under.addAll(box.under)
                // What the inner box draws over the content is under what the outer one draws over it.
                before.over.addAll(0, box.over)
                before.leftOut = before.leftOut || box.leftOut
                before.layered = before.layered || box.layered
                before.content = before.content || box.content
                before.last = box.index
            } else {
                merged.add(box)
            }
        }
        for (box in merged) box.style.remove(BACKGROUND)
        val kept = merged.filter { it.shows || (typed && it.content) || (keepLeftOut && it.leftOut) }
        return kept.ifEmpty { listOf(merged.first()) }
    }

    private fun sameBox(
        outer: Box,
        inner: Box,
    ): Boolean {
        if (outer.coordinates.size != inner.coordinates.size) return false
        if (inner.moveX != 0f || inner.moveY != 0f) return false
        // An opacity or a turn holds for what is inside it only: not for a background around it.
        if (inner.layered && outer.painted) return false
        for ((key, value) in inner.style) {
            val other = outer.style[key]
            if (key != BACKGROUND && other != null && other != value) return false
        }
        if (BACKGROUND in inner.style && ("backgroundColor" in outer.style || "backgroundGradient" in outer.style)) return false
        if ("backgroundGradient" in inner.style && "backgroundColor" in outer.style) return false
        val at = tree.offset(inner.coordinates, outer.coordinates)
        return abs(at.x) < NEAR && abs(at.y) < NEAR
    }

    // ---- What a node says for accessibility ----

    private class Scroll(
        val x: Double,
        val y: Double,
        val contentWidth: Double?,
        val contentHeight: Double?,
        val lazy: Boolean,
        val step: Int,
        val horizontal: Boolean,
        val vertical: Boolean,
    ) {
        fun into(props: MutableMap<String, Any?>) {
            if (horizontal) props["scrollX"] = Wireframe.point(x)
            if (vertical) props["scrollY"] = Wireframe.point(y)
            if (contentWidth != null) props["contentWidth"] = Wireframe.point(contentWidth)
            if (contentHeight != null) props["contentHeight"] = Wireframe.point(contentHeight)
        }
    }

    private fun scrollOf(
        semantics: SemanticsConfiguration?,
        boxes: List<Box>,
    ): Scroll? {
        if (semantics == null) return null
        val vertical = semantics.getOrNull(SemanticsProperties.VerticalScrollAxisRange)
        val horizontal = semantics.getOrNull(SemanticsProperties.HorizontalScrollAxisRange)
        if (vertical == null && horizontal == null) return null
        // A lazy layout can be asked for an item by its index; a scrolling column cannot.
        val lazy = semantics.contains(SemanticsActions.ScrollToIndex) || semantics.contains(SemanticsProperties.IndexForKey)
        val x = horizontal?.value?.invoke() ?: 0f
        val y = vertical?.value?.invoke() ?: 0f
        val reachX = horizontal?.maxValue?.invoke() ?: 0f
        val reachY = vertical?.maxValue?.invoke() ?: 0f
        // The content is the first box that is larger than the box around it by how far it can move.
        var step = boxes.size
        for (index in 1 until boxes.size) {
            val outer = boxes[index - 1].coordinates.size
            val inner = boxes[index].coordinates.size
            val grewX = reachX > 0f && reachX.isFinite() && abs(inner.width - outer.width - reachX) < 1.5f
            val grewY = reachY > 0f && reachY.isFinite() && abs(inner.height - outer.height - reachY) < 1.5f
            if (grewX || grewY) {
                step = index
                break
            }
        }
        val viewport = boxes[(step - 1).coerceIn(0, boxes.lastIndex)].coordinates.size
        return Scroll(
            (x / scale).toDouble(),
            (y / scale).toDouble(),
            if (horizontal != null && reachX.isFinite()) ((viewport.width + reachX) / scale).toDouble() else null,
            if (vertical != null && reachY.isFinite()) ((viewport.height + reachY) / scale).toDouble() else null,
            lazy,
            step,
            horizontal != null,
            vertical != null,
        )
    }

    private class Control(
        val type: String,
        val props: Map<String, Any?>,
    )

    private fun controlOf(
        semantics: SemanticsConfiguration?,
        info: LayoutInfo,
    ): Control? {
        if (semantics == null) return null
        val range = semantics.getOrNull(SemanticsProperties.ProgressBarRangeInfo)
        if (range != null) {
            val start = range.range.start
            val end = range.range.endInclusive
            if (semantics.contains(SemanticsActions.SetProgress)) {
                return Control("slider", linkedMapOf("value" to number(range.current), "min" to number(start), "max" to number(end)))
            }
            val props = LinkedHashMap<String, Any?>()
            if (range != ProgressBarRangeInfo.Indeterminate &&
                end > start
            ) {
                props["value"] = number(((range.current - start) / (end - start)).coerceIn(0f, 1f))
            }
            val wide = maxOf(info.width, info.height).toFloat()
            val narrow = minOf(info.width, info.height).toFloat()
            props["shape"] = if (narrow > 0f && wide / narrow < 1.5f) "circular" else "linear"
            return Control("progress", props)
        }
        val toggle = semantics.getOrNull(SemanticsProperties.ToggleableState)
        val selected = semantics.getOrNull(SemanticsProperties.Selected)
        return when (semantics.getOrNull(SemanticsProperties.Role)) {
            Role.Checkbox -> toggle?.let { Control("checkbox", mapOf("checked" to (it == ToggleableState.On))) }
            Role.Switch -> toggle?.let { Control("switch", mapOf("checked" to (it == ToggleableState.On))) }
            Role.RadioButton -> Control("radio", mapOf("checked" to (selected == true)))
            else -> null
        }
    }

    /**
     * Makes the control of a node that says it is one (specs/platforms/android.md, "Controls",
     * rules 1 and 2). A control with no text inside it is one wireframe that holds what it shows.
     * A row that is a control together with its label stays a view, and the part of it that holds
     * no text and shows more than a picture becomes the control: the last such part for a switch,
     * the first for anything else. When no part does, the whole row is the control.
     */
    private fun asControl(
        look: Wireframe,
        control: Control,
        info: LayoutInfo,
    ): Wireframe {
        if (holdsText(look)) {
            val picked = pick(look, control.type)
            if (picked != null) {
                val (part, holder) = picked
                holder.children[holder.children.indexOf(part)] = becomeControl(part, control, info)
                return look
            }
        }
        return becomeControl(look, control, info)
    }

    /** The part of a labelled control that is the control itself, with the wireframe that holds it. `null` when there is none. */
    private fun pick(
        row: Wireframe,
        type: String,
    ): Pair<Wireframe, Wireframe>? {
        val parts = ArrayList<Pair<Wireframe, Wireframe>>()

        fun collect(wireframe: Wireframe) {
            for (child in wireframe.children) {
                if (holdsText(child)) {
                    collect(child)
                } else if (child.width > 0.0 && child.height > 0.0 && showsMore(child)) {
                    parts.add(child to wireframe)
                }
            }
        }
        collect(row)
        // A switch usually comes after its label, a checkbox and a radio button before it.
        return if (type == "switch") parts.lastOrNull() else parts.firstOrNull()
    }

    private fun holdsText(wireframe: Wireframe): Boolean =
        wireframe.type == "text" || wireframe.type == "input" || wireframe.children.any { holdsText(it) }

    /** True when [wireframe] shows more than a picture: a drawing made in code, a painted box, a placeholder or a control. */
    private fun showsMore(wireframe: Wireframe): Boolean =
        when (wireframe.type) {
            "image" -> wireframe in drawnImages
            "view" -> paints(wireframe) || wireframe.children.any { showsMore(it) }
            "text", "input" -> false
            else -> true
        }

    private fun paints(wireframe: Wireframe): Boolean = PAINT_KEYS.any { it in wireframe.style }

    /**
     * Makes [look] the control: a view becomes it and keeps what it holds, a picture or a drawing
     * is held by a control in its place, and a placeholder gives way to a control that holds
     * nothing. A control that shows something always holds it as children, because the replay
     * draws its own control for one with no children. [info] is the node that says it is the control.
     */
    private fun becomeControl(
        look: Wireframe,
        control: Control,
        info: LayoutInfo,
    ): Wireframe {
        val result = Wireframe(look.id, control.type)
        result.x = look.x
        result.y = look.y
        result.width = look.width
        result.height = look.height
        result.ignored = look.ignored
        result.focused = look.focused
        when (look.type) {
            "image" -> {
                look.props["identifier"]?.let { result.props["identifier"] = it }
                look.props["disabled"]?.let { result.props["disabled"] = it }
                val held = Wireframe(id(info, LOOK_PART), "image")
                held.width = look.width
                held.height = look.height
                held.props.putAll(look.props)
                held.props.remove("identifier")
                held.props.remove("disabled")
                held.style.putAll(look.style)
                if (look in drawnImages) drawnImages.add(held)
                result.children.add(held)
            }

            "placeholder" -> {
                look.props["identifier"]?.let { result.props["identifier"] = it }
                look.props["disabled"]?.let { result.props["disabled"] = it }
            }

            else -> {
                result.props.putAll(look.props)
                if (look.children.isEmpty() && paints(look)) {
                    // Only its own box shows it, such as a colour swatch. That box becomes what the
                    // control holds, so the replay draws it and not a control of its own.
                    val shown = Wireframe(id(info, LOOK_PART), "view")
                    shown.width = look.width
                    shown.height = look.height
                    shown.style.putAll(look.style)
                    result.children.add(shown)
                } else {
                    result.style.putAll(look.style)
                    result.children.addAll(look.children)
                }
            }
        }
        result.props.putAll(control.props)
        return result
    }

    /**
     * The frame of a progress indicator, whose drawing can change on every frame while its value
     * stays the same (specs/platforms/android.md, "Controls", rule 4). [since] is when its value
     * or size last changed, [renewed] whether it has been read again a second after that, and
     * [still] whether this reading keeps the frame: the indicator is then [result], what the last
     * reading of it made, placed again by [box].
     */
    private class Held(
        val value: Any?,
        val size: IntSize,
        val since: Long,
    ) {
        var seen = 0
        var renewed = false
        var still = false
        var result: Wireframe? = null
        var box: LayoutCoordinates? = null
        var moveX = 0f
        var moveY = 0f

        /** The IDs the indicator and what it holds were given, which stay theirs while the frame is kept. */
        var keys: List<Long> = emptyList()
    }

    /** By the node's own number. A reading drops the ones it did not reach. */
    private val held = HashMap<Int, Held>()

    /** How many readings this reader has made. */
    private var walks = 0

    /** The IDs asked for while a progress indicator is read, or `null` outside one. */
    private var capture: ArrayList<Long>? = null

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     */
    private fun frameOf(
        info: LayoutInfo,
        control: Control,
    ): Held {
        val now = ReaderClock.now()
        val value = control.props["value"]
        val size = info.coordinates.size
        val last = held[info.semanticsId]
        if (last == null || last.value != value || last.size != size) {
            return Held(value, size, now).also {
                it.seen = walks
                held[info.semanticsId] = it
            }
        }
        last.seen = walks
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    /** The indicator as it was last read, where it is now. `null` when it has to be read again. */
    private fun stillFrame(
        frame: Held,
        parent: LayoutCoordinates?,
    ): Wireframe? {
        val last = frame.result ?: return null
        val box = frame.box?.takeIf { it.isAttached } ?: return null
        // A reading is not changed once it was handed over: the indicator is a new wireframe that holds the same.
        val copy = Wireframe(last.id, last.type)
        val at = if (parent == null) Offset.Zero else tree.offset(box, parent)
        copy.x = ((at.x + frame.moveX) / scale).toDouble()
        copy.y = ((at.y + frame.moveY) / scale).toDouble()
        copy.width = last.width
        copy.height = last.height
        copy.props.putAll(last.props)
        copy.style.putAll(last.style)
        copy.children.addAll(last.children)
        copy.ignored = last.ignored
        live.addAll(frame.keys)
        capture?.addAll(frame.keys)
        frame.result = copy
        return copy
    }

    /** False once a Compose release without the text fields' keyboard was met: it is then not asked again. */
    private var keyboardReadable = true

    /** The keyboard a text field asks for, or `null` where it asks for none or does not say. */
    private fun keyboardOf(
        modifiers: List<androidx.compose.ui.layout.ModifierInfo>,
        nodes: List<Modifier.Node>?,
    ): KeyboardType? {
        if (!keyboardReadable || tree.limited) return null
        return try {
            var keyboard: KeyboardType? = null
            for ((index, modifier) in modifiers.withIndex()) {
                ComposeInternals.keyboard(modifier.modifier, nodes?.get(index))?.let { keyboard = it }
            }
            keyboard
        } catch (_: Throwable) {
            keyboardReadable = false
            null
        }
    }

    private fun fitOf(scale: ContentScale?): String? =
        when (scale) {
            ContentScale.Crop, ContentScale.FillWidth, ContentScale.FillHeight -> "cover"
            ContentScale.FillBounds -> "fill"
            else -> null
        }

    // ---- Text ----

    private fun layoutOf(semantics: SemanticsConfiguration): TextLayoutResult? {
        val action = semantics.getOrNull(SemanticsActions.GetTextLayoutResult)?.action ?: return null
        val results = ArrayList<TextLayoutResult>()
        return try {
            if (action(results)) results.firstOrNull() else null
        } catch (_: Throwable) {
            null
        }
    }

    /** What a text's layout says of the text as the screen showed it. Offsets are into [text]. */
    private class TextRead(
        val text: String,
        val breaks: List<Int>,
        val spans: List<Map<String, Any?>>,
        val slots: List<InlineSlot>,
    )

    /**
     * Reads a text's style into [style], and the text as the screen showed it: cut short where
     * the device cut it, with its line breaks, its spans and the places it left for inline views
     * (specs/platforms/android.md, "Boxes of one view", rules 4, 7 and 12).
     */
    private fun readText(
        layout: TextLayoutResult,
        whole: String,
        info: LayoutInfo,
        style: MutableMap<String, Any?>,
    ): TextRead {
        val input = layout.layoutInput
        val fontSize = textStyle(layout, info, style)
        val overflow = input.overflow
        if (layout.hasVisualOverflow && overflow == TextOverflow.Clip) style["clip"] = true
        val ellipsis =
            overflow == TextOverflow.Ellipsis || overflow == TextOverflow.StartEllipsis || overflow == TextOverflow.MiddleEllipsis
        val cut =
            try {
                shownText(layout, whole, ellipsis)
            } catch (_: Throwable) {
                null
            }?.let { TextCut.between(whole, it) }
        // A text that does not wrap and ends in an ellipsis is one line on the screen. The layout
        // Compose hands out for it wrapped: where the screen cut it cannot be read, so the text
        // is recorded in full and cut at the edge of its box.
        if (cut == null && !input.softWrap && ellipsis && layout.lineCount > 1) style["clip"] = true
        var text = cut?.shown ?: whole

        // Inline content: Compose keeps a text in place of each view it places among the letters,
        // and draws the view there. The text is not shown, so one U+FFFC stands for it.
        val places = ArrayList<InlineSlot>(0)
        val ranges = ArrayList<Pair<Int, Int>>(0)
        val rects = if (input.placeholders.isEmpty()) emptyList() else layout.placeholderRects
        for ((index, placeholder) in input.placeholders.withIndex()) {
            // A place the device did not show has no rectangle.
            val rect = rects.getOrNull(index) ?: continue
            val start = cut?.start(placeholder.start) ?: placeholder.start
            val end = cut?.end(placeholder.end) ?: placeholder.end
            if (end <= start || end > text.length || (ranges.isNotEmpty() && start < ranges.last().second)) continue
            ranges.add(start to end)
            places.add(
                InlineSlot(
                    start,
                    (rect.left / scale).toDouble(),
                    (rect.top / scale).toDouble(),
                    (rect.width / scale).toDouble(),
                    (rect.height / scale).toDouble(),
                    verticalAlign(placeholder.item.placeholderVerticalAlign),
                ),
            )
        }
        val objects = if (ranges.isEmpty()) null else InlineText(ranges)
        var slots: List<InlineSlot> = places
        if (objects != null) {
            text = objects.text(text)
            slots =
                places.mapIndexed { index, slot ->
                    InlineSlot(objects.start(ranges[index].first), slot.x, slot.y, slot.width, slot.height, slot.verticalAlign)
                }
        }

        var breaks: List<Int> =
            if (input.softWrap) {
                (1 until layout.lineCount).map { layout.getLineStart(it) }
            } else {
                // A text that does not wrap has a new line only after a newline character. The layout
                // Compose hands out for a plain one is made again at the width of the box, and wraps there.
                newlineBreaks(whole, if (ellipsis) 1 else input.maxLines)
            }
        if (cut != null) breaks = breaks.filter { it <= cut.from }
        if (objects != null) breaks = breaks.map { objects.start(it) }.distinct()

        fun start(offset: Int): Int = (cut?.start(offset) ?: offset).let { objects?.start(it) ?: it }

        fun end(offset: Int): Int = (cut?.end(offset) ?: offset).let { objects?.end(it) ?: it }
        val annotated = input.text
        val spans = ArrayList<MutableMap<String, Any?>>()
        try {
            for (range in annotated.getLinkAnnotations(0, annotated.length)) {
                val from = start(range.start)
                val to = end(range.end)
                // A span that lies in what was left out is dropped.
                if (to <= from) continue
                val span = linkedMapOf<String, Any?>("start" to from, "end" to to)
                range.item.styles
                    ?.style
                    ?.let { spanStyle(it, input.density, fontSize) }
                    ?.takeIf { it.isNotEmpty() }
                    ?.let { span["style"] = it }
                span["link"] = true
                spans.add(span)
            }
        } catch (_: Throwable) {
            // A text whose links cannot be read keeps its other spans.
        }
        val links = spans.size
        for (range in annotated.spanStyles) {
            val look = spanStyle(range.item, input.density, fontSize)
            val from = start(range.start)
            val to = end(range.end)
            if (look.isEmpty() || to <= from) continue
            // Compose lays a link out with its style as an ordinary span over the same range.
            // That span and the link are one span here.
            val link = (0 until links).map { spans[it] }.firstOrNull { it["start"] == from && it["end"] == to }
            if (link != null && (link["style"] == null || link["style"] == look)) {
                link.remove("link")
                link["style"] = look
                link["link"] = true
                continue
            }
            spans.add(linkedMapOf("start" to from, "end" to to, "style" to look))
        }
        return TextRead(text, breaks, spans.sortedBy { it["start"] as Int }, slots)
    }

    /**
     * The text as the screen showed it, or `null` when that is the whole text or cannot be read.
     * With an ellipsis, it is the letters before the ellipsis and the ellipsis: where Compose
     * draws with Skia the ellipsis is at the end, also when the app asked for one at the start
     * or in the middle. A text that may have only so many lines stops at the end of its last line.
     */
    private fun shownText(
        layout: TextLayoutResult,
        whole: String,
        ellipsis: Boolean,
    ): String? {
        val input = layout.layoutInput
        if (!input.softWrap) {
            if (!ellipsis) {
                // Its lines are what its newline characters make.
                if (input.maxLines == Int.MAX_VALUE) return null
                var lines = 1
                var at = whole.indexOf('\n')
                while (at >= 0 && lines < input.maxLines) {
                    lines++
                    at = whole.indexOf('\n', at + 1)
                }
                return if (at >= 0) whole.substring(0, at) else null
            }
            // One line on the screen. A layout of more lines is not the screen's.
            if (layout.lineCount != 1) return null
        }
        val lines = layout.lineCount
        if (lines <= 0 || !layout.multiParagraph.didExceedMaxLines) return null
        val end = layout.getLineEnd(lines - 1).coerceIn(0, whole.length)
        return if (ellipsis && layout.isLineEllipsized(lines - 1)) whole.substring(0, end) + ELLIPSIS else whole.substring(0, end)
    }

    /** Where each line after the first begins in a text that breaks only at newline characters. */
    private fun newlineBreaks(
        text: String,
        maxLines: Int,
    ): List<Int> {
        val breaks = ArrayList<Int>()
        var from = text.indexOf('\n')
        while (from >= 0 && from + 1 < text.length && breaks.size + 1 < maxLines) {
            breaks.add(from + 1)
            from = text.indexOf('\n', from + 1)
        }
        return breaks
    }

    private fun verticalAlign(align: PlaceholderVerticalAlign): String? =
        when (align) {
            PlaceholderVerticalAlign.Top -> "top"

            PlaceholderVerticalAlign.Bottom -> "bottom"

            PlaceholderVerticalAlign.Center -> "center"

            PlaceholderVerticalAlign.TextTop -> "textTop"

            PlaceholderVerticalAlign.TextBottom -> "textBottom"

            PlaceholderVerticalAlign.TextCenter -> "textCenter"

            // `AboveBaseline` is the format's `baseline`, which is left out.
            else -> null
        }

    /**
     * The inline boxes of a text: each of its [slots], with the views Compose placed in it. The
     * views are laid out over the text, in the place the text left for them, and are positioned
     * in their box (specs/format/wireframes.md, "Inline content").
     */
    private fun inline(
        slots: List<InlineSlot>,
        children: List<Wireframe>,
    ): List<Map<String, Any?>> {
        val held = List(slots.size) { ArrayList<Wireframe>(1) }
        for (child in children) {
            val x = child.x + child.width / 2
            val y = child.y + child.height / 2
            val index =
                slots.indexOfFirst { x >= it.x - 0.5 && x <= it.x + it.width + 0.5 && y >= it.y - 0.5 && y <= it.y + it.height + 0.5 }
            if (index < 0) continue
            child.x -= slots[index].x
            child.y -= slots[index].y
            held[index].add(child)
        }
        return slots.mapIndexed { index, slot ->
            val box =
                linkedMapOf<String, Any?>(
                    "offset" to slot.offset,
                    "width" to Wireframe.point(slot.width),
                    "height" to Wireframe.point(slot.height),
                )
            slot.verticalAlign?.let { box["verticalAlign"] = it }
            if (held[index].isNotEmpty()) box["children"] = held[index].map { it.toMap() }
            box
        }
    }

    /** What a span says that the format records. A span says what differs, so each value it has is written. */
    private fun spanStyle(
        span: SpanStyle,
        density: Density,
        baseFontSize: Float,
    ): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        if (span.color.isSpecified) {
            map["color"] = hex(span.color)
        } else {
            // A span filled with a gradient has the gradient's first color.
            span.brush?.let { brush -> colorOf(brush, span.alpha.takeUnless { it.isNaN() } ?: 1f)?.let { map["color"] = it } }
        }
        val fontSize = points(span.fontSize, density, baseFontSize)
        if (fontSize != null) map["fontSize"] = number(fontSize)
        // An em of letter spacing is an em of the span's own font size.
        points(span.letterSpacing, density, fontSize ?: baseFontSize)?.let { map["letterSpacing"] = number(it) }
        span.fontWeight?.let { map["fontWeight"] = it.weight }
        if (span.fontStyle == FontStyle.Italic) map["fontStyle"] = "italic"
        (span.fontFamily as? GenericFontFamily)?.let { map["fontFamily"] = it.name }
        decorationOf(span.textDecoration)?.let { map["textDecoration"] = it }
        if (span.background.isSpecified) map["backgroundColor"] = hex(span.background)
        shadowOf(span.shadow)?.let { map["textShadow"] = it }
        return map
    }

    private fun decorationOf(decoration: TextDecoration?): String? {
        if (decoration == null) return null
        val parts = ArrayList<String>()
        if (TextDecoration.Underline in decoration) parts.add("underline")
        if (TextDecoration.LineThrough in decoration) parts.add("line-through")
        return parts.takeIf { it.isNotEmpty() }?.joinToString(" ")
    }

    /**
     * A shadow behind the letters, in points. `null` for none, and for one that cannot be seen.
     * Compose gives its offset and blur radius in pixels. Where Compose draws with Skia the blur
     * radius is the standard deviation of the blur, and the format's `blur` is twice the
     * standard deviation, as CSS has it.
     */
    private fun shadowOf(shadow: Shadow?): Map<String, Any?>? {
        if (shadow == null || shadow == Shadow.None || !shadow.color.isSpecified || shadow.color.alpha <= 0f) return null
        val map = linkedMapOf<String, Any?>("color" to hex(shadow.color))
        if (shadow.offset.isSpecified) {
            number(shadow.offset.x / scale).takeIf { it != 0.0 }?.let { map["offsetX"] = it }
            number(shadow.offset.y / scale).takeIf { it != 0.0 }?.let { map["offsetY"] = it }
        }
        map["blur"] = number(2f * maxOf(shadow.blurRadius, 0f) / scale)
        return map
    }

    /** False once a Compose release without the laid out font size was met: it is then not asked again. */
    private var fittedReadable = true

    /** The size a text was laid out at where that is not the size in its style, as for a text sized to fit its box (`autoSize`). */
    private fun laidOutFontSize(layout: TextLayoutResult): TextUnit? {
        if (!fittedReadable || tree.limited) return null
        return try {
            ComposeInternals.laidOutFontSize(layout)
        } catch (_: Throwable) {
            fittedReadable = false
            null
        }
    }

    /** Writes the style of a text, and returns its font size in points. */
    private fun textStyle(
        layout: TextLayoutResult,
        info: LayoutInfo,
        style: MutableMap<String, Any?>,
    ): Float {
        val input = layout.layoutInput
        val text = input.style
        val density = input.density
        if (text.color.isSpecified) {
            style["color"] = hex(text.color)
        } else {
            text.brush?.let { brush -> colorOf(brush, 1f)?.let { style["color"] = it } }
        }
        // The style says the size the app wrote. A text that is sized to fit its box was drawn at
        // another (specs/platforms/android.md, "Boxes of one view", rule 5).
        val drawnSize = laidOutFontSize(layout)?.takeIf { it.type == TextUnitType.Sp } ?: text.fontSize
        val fontSize = points(drawnSize, density, 0f)
        if (fontSize != null) style["fontSize"] = number(fontSize)
        text.fontWeight?.let { style["fontWeight"] = it.weight }
        if (text.fontStyle == FontStyle.Italic) style["fontStyle"] = "italic"
        (text.fontFamily as? GenericFontFamily)?.let { style["fontFamily"] = it.name }
        val rightToLeft = info.layoutDirection == LayoutDirection.Rtl
        when (text.textAlign) {
            TextAlign.Center -> style["textAlign"] = "center"
            TextAlign.Justify -> style["textAlign"] = "justify"
            TextAlign.Right -> style["textAlign"] = "right"
            TextAlign.Left -> if (rightToLeft) style["textAlign"] = "left"
            TextAlign.End -> if (!rightToLeft) style["textAlign"] = "right"
            else -> if (rightToLeft) style["textAlign"] = "right"
        }
        val lines = layout.lineCount
        if (lines > 0) {
            // The distance from one line to the next, as the screen shows it.
            val height = (layout.getLineBottom(lines - 1) - layout.getLineTop(0)) / lines
            if (height > 0f) style["lineHeight"] = number(height / scale)
        }
        points(text.letterSpacing, density, fontSize ?: 14f)?.let { if (it != 0f) style["letterSpacing"] = number(it) }
        decorationOf(text.textDecoration)?.let { style["textDecoration"] = it }
        shadowOf(text.shadow)?.let { style["textShadow"] = it }
        return fontSize ?: DEFAULT_FONT_SIZE
    }

    /** A text size in points: `sp` times the user's font scale, `em` times the font size. */
    private fun points(
        unit: TextUnit,
        density: Density,
        fontSize: Float,
    ): Float? =
        when (unit.type) {
            TextUnitType.Sp -> unit.value * density.fontScale
            TextUnitType.Em -> unit.value * fontSize
            else -> null
        }

    // ---- Colors and numbers ----

    private fun colorOf(
        brush: Brush,
        alpha: Float,
    ): String? {
        val color = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush) ?: return null
        return hex(color.copy(alpha = color.alpha * alpha))
    }

    private fun gradientOf(
        gradient: ComposeInternals.Gradient,
        size: Size,
        alpha: Float,
    ): Map<String, Any?>? {
        val colors = gradient.colors
        if (colors.size < 2 || size.width <= 0f || size.height <= 0f) return null
        val stops = ArrayList<Map<String, Any?>>()
        for ((index, color) in colors.withIndex()) {
            val offset = gradient.stops?.getOrNull(index) ?: (index.toFloat() / (colors.size - 1))
            stops.add(linkedMapOf("offset" to number(offset), "color" to hex(color.copy(alpha = color.alpha * alpha))))
        }

        fun fraction(
            value: Float,
            extent: Float,
            whenEndless: Float,
        ): Double = if (value.isInfinite() || value.isNaN()) whenEndless.toDouble() else number(value / extent)
        val map = LinkedHashMap<String, Any?>()
        if (gradient.linear) {
            map["type"] = "linear"
            map["stops"] = stops
            map["from"] = listOf(fraction(gradient.from.x, size.width, 1f), fraction(gradient.from.y, size.height, 1f))
            map["to"] = listOf(fraction(gradient.to.x, size.width, 1f), fraction(gradient.to.y, size.height, 1f))
        } else {
            map["type"] = "radial"
            map["stops"] = stops
            val centered = gradient.from.isSpecified
            map["center"] =
                listOf(
                    if (centered) fraction(gradient.from.x, size.width, 0.5f) else 0.5,
                    if (centered) fraction(gradient.from.y, size.height, 0.5f) else 0.5,
                )
            val radius =
                if (gradient.radius.isInfinite() ||
                    gradient.radius.isNaN()
                ) {
                    minOf(size.width, size.height) / 2
                } else {
                    gradient.radius
                }
            map["radius"] = number(radius / scale)
        }
        return map
    }

    private fun over(
        top: Color,
        under: Color,
    ): Color {
        val alpha = top.alpha + under.alpha * (1 - top.alpha)
        if (alpha <= 0f) return Color.Transparent

        fun mix(
            a: Float,
            b: Float,
        ) = (a * top.alpha + b * under.alpha * (1 - top.alpha)) / alpha
        return Color(mix(top.red, under.red), mix(top.green, under.green), mix(top.blue, under.blue), alpha)
    }

    private companion object {
        /** Kept in a box's style while its boxes are read, and taken out before it is recorded. */
        const val BACKGROUND = "\u0000background"
        val PAINT_KEYS = listOf("backgroundColor", "backgroundGradient", "borderWidth", "elevation", "shadow")
        const val NEAR = 0.75f
        const val PICTURE_PART = 900
        const val SCRIM_PART = 901
        const val LOOK_PART = 902
        const val DEFAULT_FONT_SIZE = 14f
        const val ELLIPSIS = "\u2026"
        const val EXTRA_PART = 1000
        const val MAX_SHAPES = 200
        const val DRAWING_PART = 2000
        const val MAX_DRAWINGS = 100

        /** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
        const val RENEW_AFTER = 1000L

        /** The modifiers whose drawing code is recorded as a drawing, by the names they say. */
        val DRAWING_CODE = setOf("drawBehind", "drawWithContent", "drawWithCache")

        /** A background by the name it says: its class's with Compose's switch for its tools off, its own with it on. */
        val BACKGROUNDS = setOf("BackgroundElement", "background")

        /** The modifiers that are read as the style of a box, also inside a progress indicator. */
        val BOX_MODIFIERS = BACKGROUNDS + "border"

        fun number(value: Float): Double = round(value.toDouble() * 100) / 100

        /** `#rrggbb`, or `#rrggbbaa` for a color that is partly transparent, in lower case. */
        fun hex(color: Color): String {
            val argb = color.toArgb()
            val rgb = (argb and 0xffffff).toString(16).padStart(6, '0')
            val alpha = (argb ushr 24) and 0xff
            return if (alpha == 0xff) "#$rgb" else "#" + rgb + alpha.toString(16).padStart(2, '0')
        }
    }
}
