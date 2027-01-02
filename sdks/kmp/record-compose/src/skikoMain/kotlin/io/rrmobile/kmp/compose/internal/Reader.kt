package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.unit.LayoutDirection
import io.rrmobile.kmp.compose.ImageUrlElement
import io.rrmobile.kmp.compose.MarkerElement
import io.rrmobile.kmp.compose.internal.boxes.Box
import io.rrmobile.kmp.compose.internal.boxes.BoxReader
import io.rrmobile.kmp.compose.internal.boxes.Picture
import io.rrmobile.kmp.compose.internal.boxes.PictureReader
import io.rrmobile.kmp.compose.internal.boxes.paints
import io.rrmobile.kmp.compose.internal.boxes.props
import io.rrmobile.kmp.compose.internal.boxes.sourcedAddress
import io.rrmobile.kmp.compose.internal.controls.ControlReader
import io.rrmobile.kmp.compose.internal.controls.ProgressFrames
import io.rrmobile.kmp.compose.internal.controls.controlOf
import io.rrmobile.kmp.compose.internal.controls.isRangeSlider
import io.rrmobile.kmp.compose.internal.controls.scrollOf
import io.rrmobile.kmp.compose.internal.text.InputReader
import io.rrmobile.kmp.compose.internal.text.TextReader
import io.rrmobile.kmp.compose.internal.text.TextStyles
import io.rrmobile.kmp.compose.internal.text.fieldOf
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Marker
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.Wireframe

/**
 * Reads the Compose trees on screen into wireframes (feature spec 013). It runs on the thread
 * that runs Compose, changes nothing, and makes and reads no pixel.
 */
internal class Reader(
    private val roots: Roots,
    source: IdSource = IdSource(),
) {
    private val state = ReadState(source)
    private val boxReader = BoxReader(state)
    private val pictures = PictureReader(state)
    private val controls = ControlReader(state)
    private val progressFrames = ProgressFrames(state)
    private val inputs = InputReader(state)
    private val natives = NativeViews(state)
    private val textStyles = TextStyles(state)
    private val textReader = TextReader(state, textStyles, inputs)
    private val scale get() = state.scale
    private val tree get() = state.tree
    private val privacy get() = state.privacy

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

    /** The option `maxDrawingLength` of the recording that is read for next. What was read with another one is forgotten. */
    fun longestDrawing(characters: Int) {
        if (characters == state.longestDrawing) return
        state.longestDrawing = characters
        pictures.forget()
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
        state.begin(tree, privacy)
        pictures.begin()
        progressFrames.begin()
        natives.begin()
        val tops = roots.tops(main).filter { it.isAttached }
        this.tops = tops
        val first = tops.firstOrNull() ?: return null
        // The density the app's content is laid out with: the top node of a window does not carry it.
        state.scale = density.takeIf { it > 0f } ?: 1f
        val root = Wireframe(RecordingSession.ROOT_ID, "root")
        root.width = (first.width / scale).toDouble()
        root.height = (first.height / scale).toDouble()
        val origin = screenPosition(first)
        val scrims = HashSet<Int>()
        for ((index, top) in tops.withIndex()) {
            // The scrim Compose draws behind a dialog, over everything under the dialog (feature spec 013, rule 36).
            val scrim = if (index > 0) roots.scrim(top)?.takeIf { it.alpha > 0f } else null
            if (scrim != null) {
                val shade = Wireframe(state.id(top, SCRIM_PART), "view")
                shade.width = root.width
                shade.height = root.height
                shade.style["backgroundColor"] = hex(scrim)
                scrims.add(shade.id)
                root.children.add(shade)
            }
            natives.window = root.children.size
            val window = node(top, null, ReadContext(Inherited.None, false), keep = true) ?: continue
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
        state.end()
        pictures.end()
        progressFrames.end()
        inputs.end()
        return Reading(
            root,
            scale.toDouble(),
            first.layoutDirection == LayoutDirection.Rtl,
            screenName,
            tree.limited,
            ComposeInternals.BUILT_WITH,
            natives.found,
            scrims,
        )
    }

    /** The wireframe of a node with everything inside it, or `null` when the node is left out. */
    private fun node(
        info: LayoutInfo,
        parent: LayoutCoordinates?,
        context: ReadContext,
        keep: Boolean = false,
    ): Wireframe? {
        if (!info.isAttached || !info.isPlaced) return null
        // The node that shows the letters of a text field is where its input is.
        context.field?.takeIf { it.letters === info }?.let { return it.place(state, parent) }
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
        if (privacy.isBlocked(markers, identifier)) return state.placeholder(info, outer, parent, "blocked")
        val sensitive = semantics?.contains(SemanticsProperties.IsSensitiveData) == true
        val nodePrivacy = NodePrivacy(markers, identifier, sensitive, context.masking)
        val ignoredHere = context.ignored || privacy.isIgnored(markers, identifier)
        if (tree.holdsNativeView(info)) return natives.read(info, outer, parent, nodePrivacy, ignoredHere)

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
        val frame = if (control?.type == "progress") progressFrames.frameOf(info, control) else null
        if (frame != null && frame.still) progressFrames.stillFrame(frame, parent)?.let { return it }
        val captureAround = state.capture
        if (frame != null) state.capture = ArrayList()

        val progress = context.insideProgress || control?.type == "progress"
        val nodes = tree.modifierNodes(info)?.takeIf { it.size == modifiers.size }
        // Compose's text fields draw their letters, cursor and selection in code, in a node that has
        // a child, and the input records its value instead: inside an input only a node with no
        // children is recorded with its drawing ("Images and placeholders", rule 6).
        val boxes =
            boxReader.boxes(info, modifiers, nodes, shapes = plain, code = plain && (leaf || context.input == null), progress = progress)
        var picture = boxReader.picture
        // The marker wins over an address that a module found in an image library's own modifier
        // (feature spec 013, rules 61 and 62). Nothing inside a blocked node comes this far.
        if (address == null && plain) {
            val sourced = sourcedAddress(modifiers)
            if (sourced != null) {
                address = sourced.address
                if (picture == null && sourced.scale != null) picture = Picture(null, sourced.scale, null)
            }
        }
        val leftOut = boxReader.leftOut
        // A node that paints a picture, carries the image URL marker or has the Image role is an image ("Images and placeholders", rule 1).
        val isImage = plain && (picture != null || address != null || semantics?.getOrNull(SemanticsProperties.Role) == Role.Image)
        val kept = boxReader.keptBoxes(boxes, typed = !plain || isImage, keepLeftOut = plain && leaf && !isImage)

        val inner = kept.last()
        val scroll = scrollOf(semantics, boxes, scale)
        // An input is read before the views inside it: a text among them can repeat what was typed.
        val input = if (editable != null) inputs.read(semantics, editable, modifiers, nodes, nodePrivacy) else null
        // A text field is an input in the box of its letters, in a view with everything else in it. Where
        // nothing in it shows them as Compose does, the field itself is the input.
        val field = input?.let { fieldOf(info, it, Wireframe(state.id(info, 0), "input"), tree) }
        val inside =
            ReadContext(
                privacy.inherit(context.masking, markers, identifier, sensitive),
                context.insideControl || control != null,
                ignoredHere,
                input?.typed ?: context.input,
                progress,
                field ?: context.field,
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
        // An ignored field or control keeps everything it was recorded with, inside it included.
        val marked = privacy.isIgnored(markers, identifier)
        var ignored = marked && isRangeSlider(children)
        var focused = false
        var drawnLeaf = false
        val props = LinkedHashMap<String, Any?>()
        val textStyle = LinkedHashMap<String, Any?>()
        if (identifier != null) props["identifier"] = identifier
        if (semantics?.contains(SemanticsProperties.Disabled) == true) props["disabled"] = true
        when {
            input != null -> {
                ignored = marked
                // A change of it is a focus or a blur in the recording (specs/platforms/kmp.md, "How the UI is observed").
                focused = semantics?.getOrNull(SemanticsProperties.Focused) == true
                input.into(field?.input?.props ?: props)
                input.layout?.let { textStyles.textStyle(it, info, field?.input?.style ?: textStyle) }
                if (field == null) {
                    type = "input"
                } else {
                    props.remove("disabled")?.let { field.input.props["disabled"] = it }
                    field.input.ignored = ignored
                    field.input.focused = focused
                    focused = false
                }
            }

            texts != null -> {
                type = "text"
                textReader.into(semantics, texts, info, nodePrivacy, context.input, children, props, textStyle)
            }

            isImage && children.isEmpty() && inner.under.isEmpty() && inner.over.isEmpty() -> {
                type = pictures.imageInto(picture, address, identifier, info, props)
            }

            plain && leaf && !isImage -> {
                // A node with no children that draws in code in one box is that drawing. One that
                // drew only what cannot be recorded, such as a text or a bitmap, is a placeholder
                // ("Images and placeholders", rule 4; feature 003).
                val drawing = boxReader.leafDrawing(kept)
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
            val part =
                if (!isInner) {
                    1 + position
                } else if (field != null) {
                    FIELD_PART
                } else {
                    0
                }
            val wireframe = Wireframe(state.id(info, part), if (isInner) type else "view")
            state.place(wireframe, box, around?.coordinates ?: parent)
            if (scroll != null && around != null && scroll.isBetween(around, box)) {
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
                if (drawnLeaf) state.drawnImages.add(wireframe)
                if (isImage && type == "view") {
                    // A picture behind the node's children: an image among them, before them.
                    val pictureProps = LinkedHashMap<String, Any?>()
                    val image =
                        Wireframe(state.id(info, PICTURE_PART), pictures.imageInto(picture, address, identifier, info, pictureProps))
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
            box.part?.let { state.cutTo(wireframe, it) }
            if (isInner && field != null) return field.within(wireframe)
            return if (isInner && control != null) controls.asControl(wireframe, control, info, marked) else wireframe
        }
        val result = build(0, null)
        var placedBy = kept[0].coordinates
        var movedX = kept[0].moveX + (kept[0].part?.left ?: 0f)
        var movedY = kept[0].moveY + (kept[0].part?.top ?: 0f)
        val isBareControl = result.type == control?.type && result.children.isEmpty() && !paints(result)
        if (isBareControl && kept.size == 1 && placedBy !== info.coordinates) {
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
            frame.keys = state.capture ?: emptyList()
            captureAround?.addAll(frame.keys)
            state.capture = captureAround
        }

        // Views that show nothing (the Android page's rules for Compose, which this reader keeps).
        val isPlain = control == null && result.type == "view" && kept.size == 1 && identifier == null
        if (!keep && !context.insideControl && isPlain) {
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
}
