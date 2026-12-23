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
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.TextUnitType
import androidx.compose.ui.unit.toSize
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.compose.MarkerElement
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Marker
import io.rrmobile.kmp.internal.NativeRead
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.Wireframe
import kotlin.math.abs
import kotlin.math.round

/**
 * Reads the Compose trees on screen into wireframes (feature spec 013). It runs on the thread
 * that runs Compose, changes nothing, and makes and reads no pixel.
 */
internal class Reader(private val roots: Roots, private val source: IdSource = IdSource()) {
    /** Wireframe IDs by node and by box of that node. A node keeps its ID for as long as Compose keeps the node. */
    private val ids = HashMap<Long, Int>()
    private var live = HashSet<Long>()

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

    /** [ignored] is an ignore marker around the node: it reaches a native view, which the platform's SDK reads. */
    private class Context(val masking: Inherited, val insideControl: Boolean, val ignored: Boolean = false)

    /** One box of a node: the place of one layout step of its modifiers. */
    private class Box(val coordinates: LayoutCoordinates, val index: Int) {
        val style = LinkedHashMap<String, Any?>()
        var moveX = 0f
        var moveY = 0f
        var layered = false
        var content = false
        val under = ArrayList<Wireframe>()
        val over = ArrayList<Wireframe>()
        var last = index
        var extra: MutableMap<String, Any?>? = null
        val painted: Boolean get() = PAINT_KEYS.any { it in style } || under.isNotEmpty() || over.isNotEmpty()
        val shows: Boolean get() = style.isNotEmpty() || under.isNotEmpty() || over.isNotEmpty()
    }

    /**
     * One reading, or `null` while no tree is on screen. [main] is the top node of the tree the
     * root composable is in, where it is known, and [density] is how many pixels a point is there.
     */
    fun read(main: LayoutInfo?, density: Float, tree: Tree, privacy: Privacy, screenName: String): Reading? {
        this.tree = tree
        this.privacy = privacy
        live = HashSet()
        drawnPainters = HashSet()
        natives = ArrayList()
        val tops = roots.tops(main).filter { it.isAttached }
        this.tops = tops
        val first = tops.firstOrNull() ?: return null
        // The density the app's content is laid out with: the top node of a window does not carry it.
        scale = density.takeIf { it > 0f } ?: 1f
        val root = Wireframe(RecordingSession.ROOT_ID, "root")
        root.width = (first.width / scale).toDouble()
        root.height = (first.height / scale).toDouble()
        val origin = screenPosition(first)
        for ((index, top) in tops.withIndex()) {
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
        return Reading(
            root, scale.toDouble(), first.layoutDirection == LayoutDirection.Rtl, screenName, tree.limited, ComposeInternals.BUILT_WITH, natives,
        )
    }

    private fun screenPosition(info: LayoutInfo): Offset? = try {
        info.coordinates.positionOnScreen().takeIf { it.isSpecified }
    } catch (_: Throwable) {
        null
    }

    private fun id(info: LayoutInfo, part: Int): Int {
        val key = (info.semanticsId.toLong() shl 12) or part.toLong()
        live.add(key)
        return ids.getOrPut(key) { source.take() }
    }

    /** The wireframe of a node with everything inside it, or `null` when the node is left out. */
    private fun node(info: LayoutInfo, parent: LayoutCoordinates?, context: Context, keep: Boolean = false): Wireframe? {
        if (!info.isAttached || !info.isPlaced) return null
        val modifiers = info.getModifierInfo()
        val semantics = tree.semantics(info)
        val identifier = semantics?.getOrNull(SemanticsProperties.TestTag)
        val markers = HashSet<Marker>()
        for (modifier in modifiers) (modifier.modifier as? MarkerElement)?.let { markers.add(it.marker) }
        val outer = modifiers.firstOrNull()?.coordinates ?: info.coordinates

        // Block wins over everything, and nothing inside a blocked node is read (rule 22).
        if (privacy.isBlocked(markers, identifier)) return placeholder(info, outer, parent, "blocked")
        if (tree.holdsNativeView(info)) {
            // Where the platform's own SDK reads native views, the node is a view that SDK fills, and
            // this SDK's markers around it go with it (feature spec 014, rules 36 and 38).
            val view = tree.nativeView(info) ?: return placeholder(info, outer, parent, "native")
            val wireframe = placeholder(info, outer, parent, null)
            val mask = when (privacy.inherit(context.masking, markers, identifier, false)) {
                Inherited.Mask -> true
                Inherited.Unmask -> false
                Inherited.None -> null
            }
            natives.add(NativeRead(wireframe, view, mask, context.ignored || privacy.isIgnored(markers, identifier), windowIndex))
            return wireframe
        }

        val sensitive = semantics?.contains(SemanticsProperties.IsSensitiveData) == true
        val editable = semantics?.getOrNull(SemanticsProperties.EditableText)
        val texts = if (editable == null) semantics?.getOrNull(SemanticsProperties.Text) else null
        val control = if (editable == null && texts == null) controlOf(semantics, info) else null

        val boxes = boxes(info, modifiers, runDrawing = editable == null && texts == null)
        val picture = picture
        val kept = keptBoxes(boxes, typed = editable != null || texts != null || picture != null)

        val inner = kept.last()
        val scroll = scrollOf(semantics, boxes)
        val inside = Context(
            privacy.inherit(context.masking, markers, identifier, sensitive),
            context.insideControl || control != null,
            context.ignored || privacy.isIgnored(markers, identifier),
        )
        val children = ArrayList<Wireframe>()
        for (child in tree.children(info)) {
            val wireframe = node(child, inner.coordinates, inside) ?: continue
            if (scroll != null && inner.last < scroll.step) {
                wireframe.x += scroll.x
                wireframe.y += scroll.y
            }
            children.add(wireframe)
        }

        var type = "view"
        var ignored = false
        val props = LinkedHashMap<String, Any?>()
        val textStyle = LinkedHashMap<String, Any?>()
        if (identifier != null) props["identifier"] = identifier
        if (semantics?.contains(SemanticsProperties.Disabled) == true) props["disabled"] = true
        when {
            editable != null -> {
                type = "input"
                val typed = semantics.getOrNull(SemanticsProperties.InputText)?.text ?: editable.text
                // A field that shows one sign for every letter hides what was typed, also when it
                // does not say it is a password: it is one for the recording.
                val shown = editable.text
                val hidden = shown != typed && shown.length == typed.length && shown.isNotEmpty() && shown.all { it == shown[0] }
                val password = hidden || semantics.contains(SemanticsProperties.Password)
                val layout = layoutOf(semantics)
                val kind = when {
                    semantics.getOrNull(SemanticsProperties.ImeAction) == ImeAction.Search -> InputKind.Search
                    typed.contains('\n') || (layout != null && layout.lineCount > 1) -> InputKind.Textarea
                    else -> InputKind.Text
                }
                val (value, masked) = privacy.input(typed, kind, password, markers, identifier, sensitive, context.masking)
                props["inputType"] = if (password) "password" else kind.key
                props["value"] = value
                if (masked) props["masked"] = true
                ignored = privacy.isIgnored(markers, identifier)
                if (layout != null) textStyle(layout, info, textStyle)
            }
            texts != null -> {
                type = "text"
                val layout = semantics?.let { layoutOf(it) }
                val shown = layout?.layoutInput?.text?.text ?: texts.joinToString("\n") { it.text }
                val (text, masked) = privacy.text(shown, markers, identifier, sensitive, context.masking)
                props["text"] = text
                if (masked) props["masked"] = true
                if (layout != null) {
                    val breaks = ArrayList<Int>()
                    for (line in 1 until layout.lineCount) breaks.add(layout.getLineStart(line))
                    props["lineBreaks"] = breaks
                    textStyle(layout, info, textStyle)
                    if (layout.hasVisualOverflow && layout.layoutInput.overflow == TextOverflow.Clip) textStyle["clip"] = true
                }
            }
            picture != null && children.isEmpty() -> {
                type = "image"
                pictureInto(picture, info, props)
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
        fun build(position: Int, around: Box?): Wireframe {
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
                if (picture != null && type != "image") {
                    val image = Wireframe(id(info, PICTURE_PART), "image")
                    image.width = wireframe.width
                    image.height = wireframe.height
                    pictureInto(picture, info, image.props)
                    wireframe.children.add(image)
                }
                wireframe.children.addAll(children)
            } else {
                wireframe.children.add(build(position + 1, box))
            }
            wireframe.children.addAll(box.over)
            return if (isInner && control != null) withControl(wireframe, control) else wireframe
        }
        val result = build(0, null)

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

    private fun Box.props(props: MutableMap<String, Any?>, kept: List<Box>): MutableMap<String, Any?> {
        if (this === kept.last()) return props
        return extra ?: LinkedHashMap<String, Any?>().also { extra = it }
    }

    /** A placeholder with [label], or with none a view with nothing inside it, at the box of the node. */
    private fun placeholder(info: LayoutInfo, box: LayoutCoordinates, parent: LayoutCoordinates?, label: String?): Wireframe {
        val wireframe = Wireframe(id(info, 0), if (label == null) "view" else "placeholder")
        val at = if (parent == null) Offset.Zero else tree.offset(box, parent)
        wireframe.x = (at.x / scale).toDouble()
        wireframe.y = (at.y / scale).toDouble()
        wireframe.width = (box.size.width / scale).toDouble()
        wireframe.height = (box.size.height / scale).toDouble()
        if (label != null) wireframe.props["label"] = label
        return wireframe
    }

    private fun place(wireframe: Wireframe, box: Box, within: LayoutCoordinates?) {
        val at = if (within == null) Offset.Zero else tree.offset(box.coordinates, within)
        wireframe.x = ((at.x + box.moveX) / scale).toDouble()
        wireframe.y = ((at.y + box.moveY) / scale).toDouble()
        wireframe.width = (box.coordinates.size.width / scale).toDouble()
        wireframe.height = (box.coordinates.size.height / scale).toDouble()
    }

    // ---- The boxes of one node ----

    private class Picture(val painter: Painter?, val scale: ContentScale?, val filter: ColorFilter?)

    /** The paths of the pictures on screen, kept for as long as their painters are drawn: an icon is read once. */
    private val vectors = HashMap<Painter, List<Map<String, Any?>>?>()
    private var drawnPainters = HashSet<Painter>()

    /** What an image wireframe says of its picture: how it fits, and its paths when it is drawn from paths. */
    private fun pictureInto(picture: Picture, info: LayoutInfo, props: MutableMap<String, Any?>) {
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
        map["children"] = if (vector.autoMirror && info.layoutDirection == LayoutDirection.Rtl) {
            listOf(linkedMapOf("type" to "group", "transform" to listOf(-1, 0, 0, 1, number(vector.width), 0), "children" to paths))
        } else {
            paths
        }
        props["vector"] = map
    }

    /** The picture the node paints, found while its modifiers are read. */
    private var picture: Picture? = null

    private fun boxes(info: LayoutInfo, modifiers: List<androidx.compose.ui.layout.ModifierInfo>, runDrawing: Boolean): List<Box> {
        picture = null
        val boxes = ArrayList<Box>()
        val nodes = tree.modifierNodes(info)?.takeIf { it.size == modifiers.size }
        val drawNodes = ArrayList<DrawModifierNode>()
        var parts = EXTRA_PART
        for ((index, entry) in modifiers.withIndex()) {
            val modifier = entry.modifier
            if (modifier is MarkerElement) continue
            val box = boxes.lastOrNull()?.takeIf { it.coordinates === entry.coordinates }
                ?: Box(entry.coordinates, boxes.size).also { boxes.add(it) }
            val size = entry.coordinates.size.toSize()
            val described = modifier as? InspectableValue
            val name = described?.nameFallback
            val node = nodes?.get(index)
            when (name) {
                "graphicsLayer" -> {
                    val values = valuesOf(described)
                    layer(
                        box, size, info,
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
                    picture = Picture(values["painter"] as? Painter, values["contentScale"] as? ContentScale, values["colorFilter"] as? ColorFilter)
                    val alpha = values["alpha"] as? Float ?: 1f
                    if (alpha < 1f) box.style["opacity"] = number(alpha)
                    continue
                }
            }
            if (node == null) continue
            val layer = try {
                ComposeInternals.layerBlock(node, size, info.density)
            } catch (_: Throwable) {
                null
            }
            if (layer != null) {
                layer(
                    box, size, info, layer.alpha, layer.scaleX, layer.scaleY, layer.rotationZ, layer.translationX,
                    layer.translationY, layer.shadowElevation, layer.shape, layer.clip, layer.transformOrigin,
                )
                continue
            }
            if (!runDrawing) continue
            drawNodes.clear()
            ComposeInternals.drawNodes(node, drawNodes)
            for (drawNode in drawNodes) {
                val shapes = DrawRecorder.shapes(drawNode, size, info.density, info.layoutDirection) ?: continue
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
        box: Box, size: Size, info: LayoutInfo, alpha: Float, scaleX: Float, scaleY: Float, rotation: Float,
        moveX: Float, moveY: Float, elevation: Float, shape: Shape?, clip: Boolean, origin: TransformOrigin?,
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

    private fun radius(box: Box, shape: Shape, size: Size, info: LayoutInfo) {
        if ("borderRadius" in box.style) return
        val outline = try {
            shape.createOutline(size, info.layoutDirection, info.density)
        } catch (_: Throwable) {
            return
        }
        if (outline !is Outline.Rounded) return
        val rect = outline.roundRect
        val corners = listOf(rect.topLeftCornerRadius.x, rect.topRightCornerRadius.x, rect.bottomRightCornerRadius.x, rect.bottomLeftCornerRadius.x)
        if (corners.all { it <= 0f }) return
        box.style["borderRadius"] = if (corners.all { it == corners[0] }) number(corners[0] / scale) else corners.map { number(it / scale) }
    }

    /** Puts one drawn shape on its box. True when it became a wireframe of its own. */
    private fun drawn(box: Box, shape: FilledShape, size: Size, info: LayoutInfo, part: Int): Boolean {
        val half = (shape.stroke ?: 0f) / 2
        val bounds = Rect(shape.bounds.left - half, shape.bounds.top - half, shape.bounds.right + half, shape.bounds.bottom + half)
        if (bounds.width <= 0f || bounds.height <= 0f) return false
        val whole = abs(bounds.left) < NEAR && abs(bounds.top) < NEAR && abs(bounds.right - size.width) < NEAR && abs(bounds.bottom - size.height) < NEAR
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
        if (radius != null && radius > 0f && "borderRadius" !in style) style["borderRadius"] = number(radius / scale)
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
            style[BACKGROUND] = mixed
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
    private fun keptBoxes(boxes: List<Box>, typed: Boolean): List<Box> {
        val merged = ArrayList<Box>()
        for (box in boxes) {
            val before = merged.lastOrNull()
            if (before != null && sameBox(before, box)) {
                for ((key, value) in box.style) if (key !in before.style) before.style[key] = value
                before.under.addAll(box.under)
                before.over.addAll(box.over)
                before.layered = before.layered || box.layered
                before.content = before.content || box.content
                before.last = box.index
            } else {
                merged.add(box)
            }
        }
        for (box in merged) box.style.remove(BACKGROUND)
        val kept = merged.filter { it.shows || (typed && it.content) }
        return kept.ifEmpty { listOf(merged.first()) }
    }

    private fun sameBox(outer: Box, inner: Box): Boolean {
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

    private class Scroll(val x: Double, val y: Double, val contentWidth: Double?, val contentHeight: Double?, val lazy: Boolean, val step: Int, val horizontal: Boolean, val vertical: Boolean) {
        fun into(props: MutableMap<String, Any?>) {
            if (horizontal) props["scrollX"] = Wireframe.point(x)
            if (vertical) props["scrollY"] = Wireframe.point(y)
            if (contentWidth != null) props["contentWidth"] = Wireframe.point(contentWidth)
            if (contentHeight != null) props["contentHeight"] = Wireframe.point(contentHeight)
        }
    }

    private fun scrollOf(semantics: SemanticsConfiguration?, boxes: List<Box>): Scroll? {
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
            (x / scale).toDouble(), (y / scale).toDouble(),
            if (horizontal != null && reachX.isFinite()) ((viewport.width + reachX) / scale).toDouble() else null,
            if (vertical != null && reachY.isFinite()) ((viewport.height + reachY) / scale).toDouble() else null,
            lazy, step, horizontal != null, vertical != null,
        )
    }

    private class Control(val type: String, val props: Map<String, Any?>)

    private fun controlOf(semantics: SemanticsConfiguration?, info: LayoutInfo): Control? {
        if (semantics == null) return null
        val range = semantics.getOrNull(SemanticsProperties.ProgressBarRangeInfo)
        if (range != null) {
            val start = range.range.start
            val end = range.range.endInclusive
            if (semantics.contains(SemanticsActions.SetProgress)) {
                return Control("slider", linkedMapOf("value" to number(range.current), "min" to number(start), "max" to number(end)))
            }
            val props = LinkedHashMap<String, Any?>()
            if (range != ProgressBarRangeInfo.Indeterminate && end > start) props["value"] = number(((range.current - start) / (end - start)).coerceIn(0f, 1f))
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
     * Makes the control of a node that says it is one. A row that is a control together with its
     * label stays a view, and the part of it that holds no text becomes the control: the last
     * such part for a switch, the first for anything else.
     */
    private fun withControl(result: Wireframe, control: Control): Wireframe {
        if (!holdsText(result)) return retyped(result, control)
        val parts = result.children.withIndex().filter { (_, part) ->
            !holdsText(part) && (part.style.isNotEmpty() || part.children.isNotEmpty() || part.type != "view")
        }
        val part = (if (control.type == "switch") parts.lastOrNull() else parts.firstOrNull()) ?: return retyped(result, control)
        result.children[part.index] = retyped(part.value, control)
        return result
    }

    private fun holdsText(wireframe: Wireframe): Boolean =
        wireframe.type == "text" || wireframe.type == "input" || wireframe.children.any { holdsText(it) }

    private fun retyped(wireframe: Wireframe, control: Control): Wireframe {
        val copy = Wireframe(wireframe.id, control.type)
        copy.x = wireframe.x
        copy.y = wireframe.y
        copy.width = wireframe.width
        copy.height = wireframe.height
        copy.props.putAll(wireframe.props)
        copy.props.remove("fit")
        copy.props.remove("vector")
        copy.props.putAll(control.props)
        copy.style.putAll(wireframe.style)
        copy.children.addAll(wireframe.children)
        copy.ignored = wireframe.ignored
        return copy
    }

    private fun fitOf(scale: ContentScale?): String? = when (scale) {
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

    private fun textStyle(layout: TextLayoutResult, info: LayoutInfo, style: MutableMap<String, Any?>) {
        val input = layout.layoutInput
        val text = input.style
        val density = input.density
        if (text.color.isSpecified) {
            style["color"] = hex(text.color)
        } else {
            text.brush?.let { brush -> colorOf(brush, 1f)?.let { style["color"] = it } }
        }
        val fontSize = points(text.fontSize, density, 0f)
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
        val decoration = text.textDecoration
        if (decoration != null) {
            val parts = ArrayList<String>()
            if (TextDecoration.Underline in decoration) parts.add("underline")
            if (TextDecoration.LineThrough in decoration) parts.add("line-through")
            if (parts.isNotEmpty()) style["textDecoration"] = parts.joinToString(" ")
        }
    }

    /** A text size in points: `sp` times the user's font scale, `em` times the font size. */
    private fun points(unit: TextUnit, density: Density, fontSize: Float): Float? = when (unit.type) {
        TextUnitType.Sp -> unit.value * density.fontScale
        TextUnitType.Em -> unit.value * fontSize
        else -> null
    }

    // ---- Colors and numbers ----

    private fun colorOf(brush: Brush, alpha: Float): String? {
        val color = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush) ?: return null
        return hex(color.copy(alpha = color.alpha * alpha))
    }

    private fun gradientOf(gradient: ComposeInternals.Gradient, size: Size, alpha: Float): Map<String, Any?>? {
        val colors = gradient.colors
        if (colors.size < 2 || size.width <= 0f || size.height <= 0f) return null
        val stops = ArrayList<Map<String, Any?>>()
        for ((index, color) in colors.withIndex()) {
            val offset = gradient.stops?.getOrNull(index) ?: (index.toFloat() / (colors.size - 1))
            stops.add(linkedMapOf("offset" to number(offset), "color" to hex(color.copy(alpha = color.alpha * alpha))))
        }
        fun fraction(value: Float, extent: Float, whenEndless: Float): Double =
            if (value.isInfinite() || value.isNaN()) whenEndless.toDouble() else number(value / extent)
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
            map["center"] = listOf(
                if (centered) fraction(gradient.from.x, size.width, 0.5f) else 0.5,
                if (centered) fraction(gradient.from.y, size.height, 0.5f) else 0.5,
            )
            val radius = if (gradient.radius.isInfinite() || gradient.radius.isNaN()) minOf(size.width, size.height) / 2 else gradient.radius
            map["radius"] = number(radius / scale)
        }
        return map
    }

    private fun over(top: Color, under: Color): Color {
        val alpha = top.alpha + under.alpha * (1 - top.alpha)
        if (alpha <= 0f) return Color.Transparent
        fun mix(a: Float, b: Float) = (a * top.alpha + b * under.alpha * (1 - top.alpha)) / alpha
        return Color(mix(top.red, under.red), mix(top.green, under.green), mix(top.blue, under.blue), alpha)
    }

    private companion object {
        /** Kept in a box's style while its boxes are read, and taken out before it is recorded. */
        const val BACKGROUND = "\u0000background"
        val PAINT_KEYS = listOf("backgroundColor", "backgroundGradient", "borderWidth", "elevation", "shadow")
        const val NEAR = 0.75f
        const val PICTURE_PART = 900
        const val EXTRA_PART = 1000
        const val MAX_SHAPES = 200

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
