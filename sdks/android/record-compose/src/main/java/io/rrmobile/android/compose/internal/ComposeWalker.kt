package io.rrmobile.android.compose.internal

import android.os.SystemClock
import android.view.View
import android.webkit.WebView
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.compose.MarkerElement
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.Control
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.InlineBox
import io.rrmobile.android.internal.InlineSlot
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.Reflection
import io.rrmobile.android.internal.Shows
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.isRecordingAnyWebView
import io.rrmobile.android.internal.isWebViewRecorded

/**
 * Reads a Compose tree into wireframes. This is everything behind the [ComposeDoor]: the only
 * class the walk of Android views makes that names a Compose type, and it is made only in an app
 * that has Compose (feature spec 007, rule 40). Runs on the main thread, because Compose may only
 * be read there, and returns plain objects that any thread can use.
 *
 * [views] records an Android view that a composable shows, and [webViews] is where the recorded
 * web views of a reading are noted, with whether each one is blocked.
 */
internal class ComposeWalker(
    private val ids: IdRegistry,
    private val density: Float,
    private val rules: PrivacyRules,
    private val views: ViewWalk,
    private val webViews: MutableMap<WebView, Boolean>,
) : ComposeDoor {
    private val reflection = Reflection()
    private val styles = StyleReader(density, reflection)
    private val texts = TextReader(styles, reflection)
    private val contents = ContentReader(reflection)
    private val vectors = VectorReader(styles, reflection)
    private val drawings = DrawingReader(reflection)

    /**
     * One box of a view that draws something, with the style it draws. [frame] is the
     * coordinates that the contents of the box's wireframe are measured in.
     */
    private class Layer(
        val box: LayoutCoordinates,
        val style: LayerStyle,
        var frame: LayoutCoordinates,
        var scrollBox: LayoutCoordinates?,
    )

    override fun begin() {
        walks++
        still = false
    }

    override fun end() {
        // Frames kept for views this reading did not reach are let go: such a view is read again
        // when it comes back, and what is kept does not hold on to views that are gone.
        held.values.removeAll { it.seen != walks }
        drawnBefore.values.removeAll { it.seen != walks }
        repeated.values.removeAll { it.seen != walks }
    }

    override fun isRoot(view: View): Boolean = ComposeInternals.isComposeRoot(view)

    override var ignoreInside = false

    override fun root(
        root: View,
        x: Float,
        y: Float,
        inherited: Int,
    ): Wireframe? = node(ComposeInternals.rootOf(root), null, null, x, y, inherited, false, null, false)

    override fun blockWebViews(root: View) = blockWebViews(ComposeInternals.rootOf(root))

    override fun contains(
        box: Any,
        x: Float,
        y: Float,
    ): Boolean {
        val coordinates = box as? LayoutCoordinates ?: return false
        if (!coordinates.isAttached) return false
        val local = coordinates.windowToLocal(Offset(x, y))
        return local.x >= 0f && local.y >= 0f && local.x < coordinates.size.width && local.y < coordinates.size.height
    }

    /** Notes every recorded web view inside a blocked node as blocked. */
    private fun blockWebViews(node: LayoutInfo) {
        val view = ComposeInternals.interopViewOf(node)
        if (view != null) {
            // An Android view inside Compose, and whatever it holds.
            views.blockWebViews(view)
            return
        }
        val children = ArrayList<LayoutInfo>()
        ComposeInternals.childrenOf(node, children)
        for (child in children) blockWebViews(child)
    }

    /**
     * Records one layout node and everything inside it.
     *
     * One layout node has several boxes: every layout modifier, such as `padding`, starts a new
     * one further in, and each drawing modifier draws in the box it sits in. A box that draws
     * something becomes a wireframe, so `background(a).padding(4.dp).background(b)` is two nested
     * wireframes. Boxes of the same size are recorded as one where that looks the same.
     *
     * [rootX] and [rootY] place a tree's root node. Every other node is placed in [parentFrame],
     * the coordinates that the contents of its parent's wireframe are measured in. [inherited]
     * is what the nearest view around this one says about masking. [inControl] is true inside a
     * view that is a control, where a view that shows nothing may be the control itself. [input]
     * is what was typed in the input around this view, and [inProgress] is true inside a progress
     * indicator.
     */
    private fun node(
        node: LayoutInfo,
        parent: LayoutInfo?,
        parentFrame: LayoutCoordinates?,
        rootX: Float,
        rootY: Float,
        inherited: Int,
        inControl: Boolean,
        input: TypedText?,
        inProgress: Boolean,
    ): Wireframe? {
        if (!node.isAttached || !node.isPlaced || node.isDeactivated) return null
        val semantics = ComposeInternals.semanticsOf(node)
        val modifiers = node.getModifierInfo()
        val identifier = semantics?.getOrNull(SemanticsProperties.TestTag)

        var marker = 0
        var imageUrl: String? = null
        var painter: ModifierInfo? = null
        var drawingCode: ArrayList<Code>? = null
        for ((index, info) in modifiers.withIndex()) {
            val modifier = info.modifier
            if (modifier is MarkerElement) {
                marker = marker or modifier.control
                if (modifier.url != null) imageUrl = modifier.url
            } else {
                if (modifier.javaClass.name == PAINTER) {
                    if (painter == null) painter = info
                } else if (drawings.isDrawing(modifier)) {
                    (drawingCode ?: ArrayList<Code>().also { drawingCode = it }).add(Code(index, modifier, info.coordinates))
                }
            }
        }
        val flags = rules.flags(identifier)

        // Block wins over everything: a placeholder of the same size, and nothing else about the view.
        if (marker and MarkerElement.BLOCK != 0 || flags and PrivacyRules.BLOCK != 0) {
            val blocked = place(ids.of(node), Wireframe.TYPE_PLACEHOLDER, parentFrame, outermost(node, parent), rootX, rootY)
            blocked.put("label", "blocked")
            // The pages of recorded web views in here are not recorded either.
            if (isRecordingAnyWebView()) blockWebViews(node)
            return blocked
        }
        // A web view whose page is recorded (feature 004).
        val androidView = ComposeInternals.interopViewOf(node)
        if (androidView is WebView && isWebViewRecorded(androidView)) {
            webViews[androidView] = false
            // The page is drawn where the WebView is: the node's innermost box, inside any padding.
            val web = place(ids.of(androidView), Wireframe.TYPE_WEB, parentFrame, node.coordinates, rootX, rootY)
            web.identifier = identifier
            return web
        }
        // Any other Android view inside Compose is recorded in its place, by the rules for views
        // (feature spec 007, rule 2). The node draws it by drawing code of Compose's own, which
        // is not run: the view is read, not drawn.
        if (androidView != null) drawingCode = null

        // What this view says about masking, and what holds for it and for the views inside it.
        val own =
            when {
                marker and MarkerElement.MASK != 0 -> Wireframe.MASK_ALWAYS
                marker and MarkerElement.UNMASK != 0 -> Wireframe.MASK_NEVER
                flags and PrivacyRules.MASK != 0 || (semantics != null && contents.sensitive(semantics)) -> Wireframe.MASK_ALWAYS
                else -> Wireframe.MASK_DEFAULT
            }
        val scope = if (own != Wireframe.MASK_DEFAULT) own else inherited

        // What kind of view this is.
        val editable = semantics?.getOrNull(SemanticsProperties.EditableText)
        // Inside an input a text is one that was drawn, which has a layout. One with none is only said to
        // a screen reader, and can be what was typed: Material 3 1.5 says it there beside a prefix or a suffix.
        val said = editable == null && input != null && semantics?.contains(SemanticsActions.GetTextLayoutResult) != true
        val text = if (editable != null || said) null else semantics?.getOrNull(SemanticsProperties.Text)?.joinToString("\n") { it.text }
        val control = if (semantics == null || editable != null || text != null) null else contents.controlOf(semantics)
        // A control is first recorded as what it shows, and then becomes the control (feature 002).
        val plain = editable == null && text == null
        val children = ArrayList<LayoutInfo>()
        ComposeInternals.childrenOf(node, children)
        val leaf = children.isEmpty()
        val isImage = plain && (painter != null || imageUrl != null || semantics?.getOrNull(SemanticsProperties.Role) == Role.Image)

        // What the view draws in code (feature 003). A text shows its letters and nothing else. A
        // text field draws its letters, cursor and selection in a view with a child, and the
        // input records its value instead, so inside an input only views with no children draw.
        val progress = inProgress || control?.type == Wireframe.TYPE_PROGRESS
        // A progress indicator that keeps its frame (decision 0018): what it and the views inside
        // it draw is what they drew when it was last read.
        val stillFrame = if (control?.type == Wireframe.TYPE_PROGRESS && plain) frameOf(node, control) else null
        val keeps = stillFrame?.still ?: still
        val before = if (keeps) drawnBefore[node]?.takeIf { it.drawings?.attached() != false } else null
        val drawn =
            when {
                !plain || !(leaf || input == null) -> {
                    null
                }

                before != null -> {
                    before.seen = walks
                    before.drawings
                }

                else -> {
                    // Inside a progress indicator a library's own drawing node is drawing code too: Material
                    // draws its wavy indicators that way. Compose keeps one node for each modifier, in order.
                    if (progress) {
                        val chain = nodesOf(node)
                        if (chain.size == modifiers.size) {
                            for ((index, info) in modifiers.withIndex()) {
                                val code = drawings.libraryDrawing(info.modifier, chain[index]) ?: continue
                                (drawingCode ?: ArrayList<Code>().also { drawingCode = it }).add(Code(index, code, info.coordinates))
                            }
                            drawingCode?.sortBy { it.index }
                        }
                    }
                    val read = drawingCode?.let { readDrawings(it, node) }
                    if (progress) drawnBefore[node] = Before(read, walks)
                    read
                }
            }
        val leafDrawing = if (leaf && !isImage && drawn != null) drawn.asLeaf() else null
        val isDrawing = leafDrawing != null
        val layers = layersOf(node, modifiers)
        val unrecordable = leaf && !isImage && drawn != null && drawn.isEmpty && drawn.leftOut && layers.isEmpty()
        val type =
            when {
                text != null -> Wireframe.TYPE_TEXT
                editable != null -> Wireframe.TYPE_INPUT
                isImage && leaf -> Wireframe.TYPE_IMAGE
                isDrawing -> Wireframe.TYPE_IMAGE
                unrecordable -> Wireframe.TYPE_PLACEHOLDER
                else -> Wireframe.TYPE_VIEW
            }

        // The wireframe that stands for the node itself. A text, an image and a drawing are
        // recorded with the box they are drawn in. A view is recorded with the innermost box
        // that draws something, or with its outermost box, padding included, when it draws nothing.
        val contentBox =
            when (type) {
                Wireframe.TYPE_TEXT -> node.coordinates
                Wireframe.TYPE_IMAGE -> if (isDrawing) drawn!!.box else painter?.coordinates ?: node.coordinates
                Wireframe.TYPE_PLACEHOLDER -> drawn?.box ?: node.coordinates
                else -> null
            }
        val box: LayoutCoordinates
        var ownLayer: Layer? = null
        if (contentBox != null) {
            box = contentBox
            // A clip that leaves only part of the box stays a view around a text or an image,
            // which keep their own size.
            val last = layers.lastOrNull()
            if (last != null && last.style.clipPart == null &&
                sameBox(last.frame, last.box, box)
            ) {
                ownLayer = layers.removeAt(layers.size - 1)
            }
        } else if (layers.isNotEmpty()) {
            ownLayer = layers.removeAt(layers.size - 1)
            box = ownLayer.box
        } else {
            box = outermost(node, parent)
        }

        // The boxes around it, from the outside in.
        var frame = parentFrame
        var top: Wireframe? = null
        var innermost: Wireframe? = null
        for ((index, layer) in layers.withIndex()) {
            val wrapper = place(ids.layer(node, index), Wireframe.TYPE_VIEW, frame, layer.box, rootX, rootY)
            wrapper.style = LinkedHashMap<String, Any?>().also(layer.style::writeTo)
            scroll(layer, node, wrapper)
            if (top == null) top = wrapper else innermost?.add(wrapper)
            innermost = wrapper
            frame = layer.frame
        }

        val wireframe = place(ids.of(node), type, frame, box, rootX, rootY)
        wireframe.identifier = identifier
        wireframe.source = node
        val style = LinkedHashMap<String, Any?>()
        if (ownLayer != null) {
            ownLayer.style.writeTo(style)
            scroll(ownLayer, node, wireframe)
        }
        val ignored = ignoreInside || marker and MarkerElement.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0
        val disabled = semantics?.contains(SemanticsProperties.Disabled) == true
        // What was typed, when this view is an input: the texts inside it are compared with it.
        var typed: TypedText? = null
        when (type) {
            Wireframe.TYPE_TEXT -> {
                wireframe.text = text
                if (semantics != null) texts.read(node, semantics, modifiers, wireframe, style)
                // Views placed among the letters, such as an icon in a sentence: each in its place.
                val slots = wireframe.slots
                if (!leaf && slots != null) wireframe.inline = inline(node, box, slots, children, scope, inControl, input, progress)
                wireframe.mask =
                    when {
                        scope != Wireframe.MASK_DEFAULT -> scope
                        flags and PrivacyRules.KEYWORD != 0 -> Wireframe.MASK_ALWAYS
                        else -> Wireframe.MASK_DEFAULT
                    }
                if (input != null && repeats(node, text.orEmpty(), input, scope)) {
                    wireframe.mask = Wireframe.MASK_ALWAYS
                    wireframe.typed = true
                }
            }

            Wireframe.TYPE_INPUT -> {
                if (semantics != null) {
                    contents.input(semantics, modifiers, wireframe)
                    texts.read(node, semantics, modifiers, wireframe, style, withLayout = false)
                    wireframe.mask =
                        when {
                            // Only an unmask marker on the password input itself unmasks it.
                            wireframe.password -> {
                                if (marker and (MarkerElement.MASK or MarkerElement.UNMASK) ==
                                    MarkerElement.UNMASK
                                ) {
                                    Wireframe.MASK_NEVER
                                } else {
                                    Wireframe.MASK_ALWAYS
                                }
                            }

                            scope != Wireframe.MASK_DEFAULT -> {
                                scope
                            }

                            rules.masksInput(wireframe.inputKind) -> {
                                Wireframe.MASK_ALWAYS
                            }

                            else -> {
                                Wireframe.MASK_NEVER
                            }
                        }
                    typed =
                        TypedText(
                            wireframe.value.orEmpty(),
                            editable?.text.orEmpty(),
                            wireframe.mask == Wireframe.MASK_ALWAYS,
                            wireframe.password,
                        )
                    wireframe.ignored = ignored
                    wireframe.focused = semantics.getOrNull(SemanticsProperties.Focused) == true
                }
            }

            Wireframe.TYPE_IMAGE -> {
                if (leafDrawing != null) {
                    wireframe.put("vector", leafDrawing)
                    wireframe.drawn = true
                } else {
                    wireframe.src = imageUrl
                    painter?.let { contents.fit(it.modifier) }?.let { wireframe.put("fit", it) }
                    if (imageUrl ==
                        null
                    ) {
                        painter?.let { vectors.read(it.modifier, node.layoutDirection) }?.let { wireframe.put("vector", it) }
                    }
                }
            }

            Wireframe.TYPE_PLACEHOLDER -> {
                wireframe.put("label", "drawing")
            }
        }
        if (disabled) wireframe.put("disabled", true)
        if (style.isNotEmpty()) wireframe.style = style

        // Only a view and an input have children.
        if (type == Wireframe.TYPE_VIEW || type == Wireframe.TYPE_INPUT) {
            val childFrame = ownLayer?.frame ?: box
            if (isImage) {
                // A picture painted behind the view's children: an image wireframe as its first child.
                val picture = place(ids.image(node), Wireframe.TYPE_IMAGE, childFrame, painter?.coordinates ?: node.coordinates, 0f, 0f)
                picture.src = imageUrl
                painter?.let { contents.fit(it.modifier) }?.let { picture.put("fit", it) }
                if (imageUrl == null) painter?.let { vectors.read(it.modifier, node.layoutDirection) }?.let { picture.put("vector", it) }
                wireframe.add(picture)
            }
            // What it draws in code: behind its children first, over them last.
            if (drawn != null) for ((index, drawing) in drawn.behind) wireframe.add(drawingImage(node, index, childFrame, drawing))
            val outer = still
            still = keeps
            for (child in children) {
                node(child, node, childFrame, 0f, 0f, scope, inControl || control != null, typed ?: input, progress)
                    ?.let(wireframe::add)
            }
            still = outer
            if (androidView != null) {
                // The Android view fills the node's innermost box. What the composables around it
                // say about masking holds inside it (rule 3), and a view with no identifier of
                // its own has the composable's.
                val at = childFrame.localPositionOf(node.coordinates, Offset.Zero)
                val inside =
                    try {
                        views.view(androidView, at.x, at.y, scope, identifier)
                    } catch (_: Throwable) {
                        null
                    }
                if (inside != null) {
                    wireframe.add(inside)
                    if (inside.identifier == identifier) wireframe.identifier = null
                }
            }
            if (drawn != null) for ((index, drawing) in drawn.over) wireframe.add(drawingImage(node, index, childFrame, drawing))
        }

        ownLayer?.style?.clipPart?.let { cutTo(wireframe, it) }

        var result = wireframe
        if (control != null) {
            if (!wireframe.hasText()) {
                if (!shows(wireframe)) {
                    // A control that shows nothing the recorder can read: the replay draws its own,
                    // in the box the control is drawn in.
                    val whole = place(ids.of(node), control.type, parentFrame, node.coordinates, rootX, rootY)
                    whole.identifier = identifier
                    whole.source = node
                    control.writeTo(whole)
                    whole.ignored = ignored
                    if (disabled) whole.put("disabled", true)
                    return whole
                }
                // The whole view is the control, and holds what it shows.
                result = becomeControl(wireframe, control, ignored, disabled, stillFrame)
            } else {
                // A row that is the control together with its label, such as a row with a checkbox
                // and a text. The row stays a view, and the part of it that holds no text and shows
                // more than a picture is the control. When there is no such part, the row is.
                val picked = pick(wireframe, control.type)
                if (picked == null) {
                    result = becomeControl(wireframe, control, ignored, disabled, stillFrame)
                } else {
                    val (part, holder) = picked
                    val list = holder.children!!
                    list[list.indexOf(part)] = becomeControl(part, control, ignored, disabled, stillFrame)
                }
            }
        }
        // The root of a Compose tree is a view like any other: the root of the window is the Android view around it.
        val kept = if (inControl || result !== wireframe) result else Shows.simplify(wireframe)
        if (innermost == null) return kept
        if (kept != null) innermost.add(kept)
        var wrapper = top
        for (layer in layers) {
            val current = wrapper ?: break
            layer.style.clipPart?.let { cutTo(current, it) }
            wrapper = current.children?.firstOrNull()
        }
        return top
    }

    /**
     * Moves [wireframe] in to [part] of its box, in pixels: the part its clip leaves, such as the
     * part of a Material carousel item that shows. What it holds stays where it is on the screen.
     */
    private fun cutTo(
        wireframe: Wireframe,
        part: Rect,
    ) {
        val dx = part.left / density
        val dy = part.top / density
        wireframe.x = round1(wireframe.x + dx)
        wireframe.y = round1(wireframe.y + dy)
        wireframe.width = points(part.width)
        wireframe.height = points(part.height)
        for (child in wireframe.children ?: return) {
            child.x = round1(child.x - dx)
            child.y = round1(child.y - dy)
        }
    }

    /**
     * The inline boxes of a text: each of its [slots], with the views Compose placed in it. The
     * views are laid out over the text, in the place the text left for them.
     */
    private fun inline(
        node: LayoutInfo,
        box: LayoutCoordinates,
        slots: List<InlineSlot>,
        children: List<LayoutInfo>,
        scope: Int,
        inControl: Boolean,
        input: TypedText?,
        inProgress: Boolean,
    ): List<InlineBox> {
        val held = Array(slots.size) { ArrayList<Wireframe>(1) }
        for (child in children) {
            val wireframe = node(child, node, box, 0f, 0f, scope, inControl, input, inProgress) ?: continue
            val x = wireframe.x + wireframe.width / 2f
            val y = wireframe.y + wireframe.height / 2f
            val index =
                slots.indexOfFirst { x >= it.x - 0.5f && x <= it.x + it.width + 0.5f && y >= it.y - 0.5f && y <= it.y + it.height + 0.5f }
            if (index < 0) continue
            wireframe.x = Math.round((wireframe.x - slots[index].x) * 10f) / 10f
            wireframe.y = Math.round((wireframe.y - slots[index].y) * 10f) / 10f
            held[index] += wireframe
        }
        return slots.mapIndexed { index, slot -> InlineBox(slot.offset, slot.width, slot.height, slot.verticalAlign, held[index]) }
    }

    /**
     * True for a text inside an input that repeats what was typed there, where the input's value is
     * masked. An unmask marker inside the input shows such a text, but never a password's.
     *
     * A text found to repeat the value stays so for as long as it is the same: a digit that was
     * deleted can be on the screen for a moment after the value has let go of it.
     */
    private fun repeats(
        node: LayoutInfo,
        text: String,
        input: TypedText,
        scope: Int,
    ): Boolean {
        if (!input.masked || (scope == Wireframe.MASK_NEVER && !input.password)) return false
        val repeats = repeated[node]?.text == text || input.isRepeatedBy(text)
        if (repeats) repeated[node] = Repeated(text, walks)
        return repeats
    }

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    /**
     * The part of a labelled control that is the control itself, with the wireframe that holds it:
     * a part with no text in it that shows more than a picture. Null when there is none.
     */
    private fun pick(
        row: Wireframe,
        type: String,
    ): Pair<Wireframe, Wireframe>? {
        val parts = ArrayList<Pair<Wireframe, Wireframe>>()

        fun collect(wireframe: Wireframe) {
            for (child in wireframe.children ?: return) {
                if (child.hasText()) {
                    collect(child)
                } else if (child.width > 0f && child.height > 0f && showsMore(child)) {
                    parts.add(child to wireframe)
                }
            }
        }
        collect(row)
        // A switch usually comes after its label, a checkbox and a radio button before it.
        return if (type == Wireframe.TYPE_SWITCH) parts.lastOrNull() else parts.firstOrNull()
    }

    /** True when [wireframe] shows something, or holds something that does. */
    private fun shows(wireframe: Wireframe): Boolean =
        when (wireframe.type) {
            Wireframe.TYPE_VIEW -> paints(wireframe) || wireframe.children?.any(::shows) == true
            Wireframe.TYPE_PLACEHOLDER -> false
            else -> true
        }

    /** True when [wireframe] shows more than a picture: a drawing made in code, a painted box, a placeholder or a control. */
    private fun showsMore(wireframe: Wireframe): Boolean =
        when (wireframe.type) {
            Wireframe.TYPE_IMAGE -> wireframe.drawn
            Wireframe.TYPE_VIEW -> paints(wireframe) || wireframe.children?.any(::showsMore) == true
            Wireframe.TYPE_TEXT, Wireframe.TYPE_INPUT -> false
            else -> true
        }

    private fun paints(wireframe: Wireframe): Boolean = Shows.paints(wireframe)

    /**
     * Makes [look] the control: a view becomes it and keeps what it holds, a picture or a drawing
     * is held by a control in its place, and a placeholder gives way to a control that holds nothing.
     * A control that shows something always holds it as children, because a control with no
     * children is drawn by the replay itself.
     */
    private fun becomeControl(
        look: Wireframe,
        control: Control,
        ignored: Boolean,
        disabled: Boolean,
        frame: Held?,
    ): Wireframe {
        val result =
            when (look.type) {
                Wireframe.TYPE_IMAGE -> {
                    val holder = Wireframe(look.id, control.type, look.x, look.y, look.width, look.height)
                    holder.box = look.box
                    holder.source = look.source
                    holder.identifier = look.identifier
                    look.identifier = null
                    look.props?.remove("disabled")
                    look.source?.let { look.id = ids.look(it) }
                    look.x = 0f
                    look.y = 0f
                    holder.add(look)
                    holder
                }

                Wireframe.TYPE_PLACEHOLDER -> {
                    Wireframe(look.id, control.type, look.x, look.y, look.width, look.height).also {
                        it.box = look.box
                        it.source = look.source
                        it.identifier = look.identifier
                    }
                }

                else -> {
                    look.also {
                        it.type = control.type
                        val source = it.source
                        if (it.children.isNullOrEmpty() && paints(it) && source != null) {
                            // Only its own box shows it, such as a colour swatch. That box becomes what the
                            // control holds, so the replay draws it and not a control of its own.
                            val shown = Wireframe(ids.look(source), Wireframe.TYPE_VIEW, 0f, 0f, it.width, it.height)
                            shown.box = it.box
                            shown.style = it.style
                            it.style = null
                            it.add(shown)
                        }
                    }
                }
            }
        control.writeTo(result)
        result.ignored = ignored
        if (disabled) result.put("disabled", true)
        if (frame != null) {
            if (frame.still) frame.children?.let { result.children = it } else frame.children = result.children
        }
        return result
    }

    /**
     * The frame of a progress indicator, whose drawing can change on every frame while its value
     * stays the same (decision 0018). [since] is when its value or size last changed, [renewed]
     * whether it has been read again a second after that, and [still] whether this reading keeps
     * the frame: then the indicator holds [children], what it held when it was last read.
     */
    private class Held(
        val value: Float?,
        val size: IntSize,
        val since: Long,
        var seen: Int,
    ) {
        var renewed = false
        var still = false
        var children: MutableList<Wireframe>? = null
    }

    /** What a view inside a progress indicator drew when it was last read, kept for its still frames. */
    private class Before(
        val drawings: Drawings?,
        var seen: Int,
    )

    /** A text that repeated what was typed when it was last read. */
    private class Repeated(
        val text: String,
        val seen: Int,
    )

    // All three are emptied of the views a reading did not reach, in end(). [seen] is the last reading that reached one.
    private val held = HashMap<Any, Held>()
    private val drawnBefore = HashMap<Any, Before>()

    /** The texts inside inputs that repeated what was typed when they were last read, by their view. */
    private val repeated = HashMap<LayoutInfo, Repeated>()

    /** How many readings this walker has made. */
    private var walks = 0

    /** True while reading the views inside a progress indicator that keeps its frame. */
    private var still = false

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     */
    private fun frameOf(
        node: LayoutInfo,
        control: Control,
    ): Held {
        val now = SystemClock.uptimeMillis()
        val size = node.coordinates.size
        val last = held[node]
        if (last == null || last.value != control.value ||
            last.size != size
        ) {
            return Held(control.value, size, now, walks).also { held[node] = it }
        }
        last.seen = walks
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    /** The modifier nodes of [node], from the outside in: one for each of its modifiers, in the same order. */
    private fun nodesOf(node: LayoutInfo): List<Any> {
        val chain = reflection.get(node, "nodes") ?: return emptyList()
        val tail = reflection.get(chain, "tail") ?: return emptyList()
        val list = ArrayList<Any>()
        var current = reflection.get(chain, "head")
        while (current != null && current !== tail) {
            list.add(current)
            current = reflection.get(current, "child")
        }
        return list
    }

    /** One piece of drawing code: a drawing modifier, or a library's drawing node, and the box it draws in. */
    private class Code(
        val index: Int,
        val code: Any,
        val coordinates: LayoutCoordinates,
    )

    /** What the drawing modifiers of one view drew, in the order they draw. */
    private class Drawings(
        val box: LayoutCoordinates,
        val behind: List<Pair<Int, Placed>>,
        val over: List<Pair<Int, Placed>>,
        val leftOut: Boolean,
    ) {
        val isEmpty get() = behind.isEmpty() && over.isEmpty()

        /** True while the boxes it was drawn in are still on the screen, so it can be placed again. */
        fun attached(): Boolean = box.isAttached && behind.all { it.second.box.isAttached } && over.all { it.second.box.isAttached }

        /** All of it as one drawing, for a view with no children that draws in one box. Null when it cannot be. */
        fun asLeaf(): Map<String, Any?>? {
            if (isEmpty) return null
            val all = behind + over
            if (all.any { it.second.box !== box }) return null
            val children = ArrayList<Any?>()
            for ((_, placed) in all) children.addAll(placed.drawing["children"] as List<*>)
            return linkedMapOf(
                "width" to all[0].second.drawing["width"],
                "height" to all[0].second.drawing["height"],
                "children" to children,
            )
        }
    }

    private class Placed(
        val box: LayoutCoordinates,
        val drawing: Map<String, Any?>,
    )

    /**
     * Runs the drawing code of [code] on [node]. What an outer modifier draws before its content
     * comes first and what it draws after comes last, so the inner ones draw in between.
     */
    private fun readDrawings(
        code: List<Code>,
        node: LayoutInfo,
    ): Drawings {
        val behind = ArrayList<Pair<Int, Placed>>()
        val over = ArrayList<Pair<Int, Placed>>()
        var leftOut = false
        for ((index, info) in code.withIndex()) {
            val drawn = drawings.read(info.code, info.coordinates.size, node.density, node.layoutDirection) ?: continue
            if (drawn.leftOut) leftOut = true
            drawn.behind?.let { behind.add(index * 2 to Placed(info.coordinates, it)) }
            drawn.over?.let { over.add(0, index * 2 + 1 to Placed(info.coordinates, it)) }
        }
        return Drawings(code[0].coordinates, behind, over, leftOut)
    }

    /** An image that holds one drawing made in code, placed in the box it was drawn in. */
    private fun drawingImage(
        node: LayoutInfo,
        index: Int,
        frame: LayoutCoordinates,
        placed: Placed,
    ): Wireframe {
        val image = place(ids.drawing(node, index), Wireframe.TYPE_IMAGE, frame, placed.box, 0f, 0f)
        image.put("vector", placed.drawing)
        image.drawn = true
        return image
    }

    private fun place(
        id: Int,
        type: String,
        frame: LayoutCoordinates?,
        box: LayoutCoordinates,
        rootX: Float,
        rootY: Float,
    ): Wireframe {
        val x: Float
        val y: Float
        if (frame == null) {
            x = rootX
            y = rootY
        } else {
            val position = frame.localPositionOf(box, Offset.Zero)
            x = position.x
            y = position.y
        }
        val wireframe = Wireframe(id, type, points(x), points(y), points(box.size.width), points(box.size.height))
        wireframe.box = box
        return wireframe
    }

    /** Writes how far a scrolling box has moved its content. */
    private fun scroll(
        layer: Layer,
        node: LayoutInfo,
        wireframe: Wireframe,
    ) {
        val scrollBox = layer.scrollBox ?: return
        // The content is the next box in, and the scrolling box places it up and to the left.
        val offset = scrollBox.localPositionOf(inside(scrollBox, node), Offset.Zero)
        if (layer.style.scrollVertical) wireframe.put("scrollY", points(-offset.y)) else wireframe.put("scrollX", points(-offset.x))
    }

    /**
     * The boxes of [node] that draw something, from the outside in. Modifiers that share a box
     * come one after another, and the last of them is the layout modifier the box belongs to. It
     * may place the next box in in a graphics layer: a layout modifier the style reader does not
     * know is asked for that layer (Material's carousel parallax clips its items that way).
     */
    private fun layersOf(
        node: LayoutInfo,
        modifiers: List<ModifierInfo>,
    ): ArrayList<Layer> {
        val layers = ArrayList<Layer>()
        var box: LayoutCoordinates? = null
        var style: LayerStyle? = null
        var previous: ModifierInfo? = null

        fun finish() {
            val finishedBox = box ?: return
            val finished = style ?: return
            if (finished.isEmpty) return
            // A graphics layer's transform and a scrolling box's offset sit between the box and
            // the next box in, so what is inside is measured from that next box.
            val shifts = finished.hasLayer || finished.scroll
            val outer = layers.lastOrNull()
            if (outer != null && outer.style.canMerge(finished) && sameBox(outer.frame, outer.box, finishedBox)) {
                outer.style.merge(finished)
                if (shifts) outer.frame = inside(finishedBox, node)
                if (finished.scroll) outer.scrollBox = finishedBox
            } else {
                layers
                    .add(
                        Layer(
                            finishedBox,
                            finished,
                            if (shifts) inside(finishedBox, node) else finishedBox,
                            if (finished.scroll) finishedBox else null,
                        ),
                    )
            }
        }
        for (info in modifiers) {
            val modifier = info.modifier
            // Modifiers that share coordinates draw in the same box. A graphics layer is the
            // exception: what comes before it is drawn outside the layer, so it starts a new one.
            val startsLayer = styles.isLayer(modifier) && style?.isEmpty == false
            if (info.coordinates !== box || startsLayer) {
                val placed = info.coordinates !== box && previous != null && !styles.isLayer(previous.modifier)
                finish()
                box = info.coordinates
                style = LayerStyle().also { if (placed) styles.placedLayer(info.coordinates, node, it) }
            }
            style?.let { styles.read(modifier, info.coordinates.size, node, it) }
            previous = info
        }
        // The last modifier is a layout modifier: it places the node's own box, where none draws.
        val last = previous
        if (last != null && box !== node.coordinates && !styles.isLayer(last.modifier)) {
            finish()
            box = node.coordinates
            style = LayerStyle().also { styles.placedLayer(node.coordinates, node, it) }
        }
        finish()
        return layers
    }

    /** The box directly inside [box], or [box] itself when it is the node's innermost one. */
    private fun inside(
        box: LayoutCoordinates,
        node: LayoutInfo,
    ): LayoutCoordinates {
        var current = node.coordinates
        if (current === box) return box
        while (true) {
            val up = current.parentCoordinates ?: return box
            if (up === box) return current
            current = up
        }
    }

    /** True when [inner] has the size of [outer] and sits exactly on it. */
    private fun sameBox(
        outerFrame: LayoutCoordinates,
        outer: LayoutCoordinates,
        inner: LayoutCoordinates,
    ): Boolean {
        if (outer === inner) return true
        if (outer.size != inner.size) return false
        val offset = outerFrame.localPositionOf(inner, Offset.Zero)
        return Math.abs(offset.x) < 0.5f && Math.abs(offset.y) < 0.5f
    }

    /**
     * The coordinates of a node's outermost modifier. `node.coordinates` is the innermost box;
     * each step up is one layout modifier further out, until the parent node's own box.
     */
    private fun outermost(
        node: LayoutInfo,
        parent: LayoutInfo?,
    ): LayoutCoordinates {
        val parentInner = parent?.coordinates
        var current = node.coordinates
        while (true) {
            val up = current.parentCoordinates ?: return current
            if (up === parentInner) return current
            current = up
        }
    }

    private fun points(pixels: Int): Float = points(pixels.toFloat())

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    private companion object {
        const val PAINTER = "androidx.compose.ui.draw.PainterElement"

        /** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
        const val RENEW_AFTER = 1000L
    }
}
