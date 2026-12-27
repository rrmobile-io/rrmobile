package io.rrmobile.android.compose.internal

import android.webkit.WebView
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import io.rrmobile.android.compose.MarkerElement
import io.rrmobile.android.compose.internal.boxes.Layer
import io.rrmobile.android.compose.internal.boxes.LayerReader
import io.rrmobile.android.compose.internal.boxes.Placing
import io.rrmobile.android.compose.internal.boxes.inside
import io.rrmobile.android.compose.internal.boxes.outermost
import io.rrmobile.android.compose.internal.boxes.sameBox
import io.rrmobile.android.compose.internal.controls.ControlMaker
import io.rrmobile.android.compose.internal.controls.ProgressFrames
import io.rrmobile.android.compose.internal.drawing.DrawingReader
import io.rrmobile.android.compose.internal.drawing.NodeDrawings
import io.rrmobile.android.compose.internal.drawing.PictureReader
import io.rrmobile.android.compose.internal.drawing.VectorReader
import io.rrmobile.android.compose.internal.style.BrushReader
import io.rrmobile.android.compose.internal.style.StyleReader
import io.rrmobile.android.compose.internal.text.Field
import io.rrmobile.android.compose.internal.text.InputReader
import io.rrmobile.android.compose.internal.text.RepeatedTexts
import io.rrmobile.android.compose.internal.text.TextReader
import io.rrmobile.android.compose.internal.text.TypedText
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
 * Reads one node of a Compose tree, with everything inside it, into wireframes. [views] records an
 * Android view that a composable shows, and [webViews] is where the recorded web views of a
 * reading are noted, with whether each one is blocked.
 */
internal class NodeReader(
    private val ids: IdRegistry,
    density: Float,
    private val rules: PrivacyRules,
    private val views: ViewWalk,
    private val webViews: MutableMap<WebView, Boolean>,
) {
    private val reflection = Reflection()
    private val placing = Placing(density)
    private val brushes = BrushReader(density, reflection)
    private val layerReader = LayerReader(ids, StyleReader(density, brushes, reflection), placing)
    private val texts = TextReader(brushes, reflection)
    private val repeated = RepeatedTexts()
    private val contents = ContentReader(reflection)
    private val masking = Masking(rules, contents)
    private val inputs = InputReader(contents, texts, masking, placing)
    private val pictures = PictureReader(contents, VectorReader(brushes, reflection, views.maxDrawingLength))
    private val drawings = DrawingReader(reflection, views.maxDrawingLength)
    private val nodeDrawings = NodeDrawings(ids, placing, drawings, reflection)
    private val controls = ControlMaker(ids)
    private val frames = ProgressFrames()
    private val androidViews = AndroidViews(views)

    /** The text field the reading is inside. */
    private var field: Field? = null

    /** True while reading what is inside a view that is ignored. */
    var ignoreInside = false

    /** True while reading the views inside a progress indicator that keeps its frame. */
    private var still = false

    fun begin() {
        frames.begin()
        nodeDrawings.begin()
        repeated.begin()
        still = false
        field = null
    }

    fun end() {
        // Frames kept for views this reading did not reach are let go: such a view is read again
        // when it comes back, and what is kept does not hold on to views that are gone.
        frames.end()
        nodeDrawings.end()
        repeated.end()
    }

    fun blockWebViews(node: LayoutInfo) = androidViews.blockWebViews(node)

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
    fun read(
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
        // The view that shows the letters of a text field is where its input is.
        val around = field
        val letters = around?.letters
        if (letters != null && letters.node === node) return inputs.place(around, letters, parent, parentFrame)
        val semantics = ComposeInternals.semanticsOf(node)
        val modifiers = node.getModifierInfo()
        val identifier = semantics?.getOrNull(SemanticsProperties.TestTag)

        val found = NodeModifiers.of(modifiers, drawings)
        val marker = found.marker
        val imageUrl = found.imageUrl
        val painter = found.painter
        val flags = rules.flags(identifier)

        // Block wins over everything: a placeholder of the same size, and nothing else about the view.
        if (marker and MarkerElement.BLOCK != 0 || flags and PrivacyRules.BLOCK != 0) {
            val blocked = placing.place(ids.of(node), Wireframe.TYPE_PLACEHOLDER, parentFrame, outermost(node, parent), rootX, rootY)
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
            val web = placing.place(ids.of(androidView), Wireframe.TYPE_WEB, parentFrame, node.coordinates, rootX, rootY)
            web.identifier = identifier
            return web
        }
        // Any other Android view inside Compose is recorded in its place, by the rules for views
        // (feature spec 007, rule 2). The node draws it by drawing code of Compose's own, which
        // is not run: the view is read, not drawn.
        val drawingCode = if (androidView == null) found.drawingCode else null

        // What this view says about masking, and what holds for it and for the views inside it.
        val own = masking.own(marker, flags, semantics)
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
        val stillFrame = if (control?.type == Wireframe.TYPE_PROGRESS && plain) frames.frameOf(node, control) else null
        val keeps = stillFrame?.still ?: still
        val drawn =
            if (!plain || !(leaf || input == null)) null else nodeDrawings.of(node, modifiers, drawingCode, progress, keeps)
        val leafDrawing = if (leaf && !isImage && drawn != null) drawn.asLeaf() else null
        val isDrawing = leafDrawing != null
        val layers = layerReader.layersOf(node, modifiers)
        val unrecordable = leaf && !isImage && drawn != null && drawn.isEmpty && drawn.leftOut && layers.isEmpty()
        // A text field is an input in the box of its letters, in a view with everything else in it, as an
        // Android view is. Where nothing in it shows them as Compose does, the field itself is the input.
        val typing =
            if (editable != null) inputs.read(ids.of(node), node, semantics, modifiers, marker, scope, identifier) else null
        val holdsInput = typing?.letters != null
        val type =
            when {
                text != null -> Wireframe.TYPE_TEXT
                holdsInput -> Wireframe.TYPE_VIEW
                typing != null -> Wireframe.TYPE_INPUT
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
        val wrappers = layerReader.wrap(node, layers, parentFrame, rootX, rootY)
        val frame = wrappers?.frame ?: parentFrame

        val id = if (holdsInput) ids.part(node, 0) else ids.of(node)
        val wireframe = typing?.input?.takeUnless { holdsInput } ?: Wireframe(id, type, 0f, 0f, 0f, 0f)
        placing.put(wireframe, frame, box, rootX, rootY)
        wireframe.identifier = identifier
        wireframe.source = node
        val style = LinkedHashMap<String, Any?>()
        if (ownLayer != null) {
            ownLayer.style.writeTo(style)
            layerReader.scroll(ownLayer, node, wireframe)
        }
        val ignored = ignoreInside || marker and MarkerElement.IGNORE != 0 || flags and PrivacyRules.IGNORE != 0
        val disabled = semantics?.contains(SemanticsProperties.Disabled) == true
        if (typing != null) {
            // An ignored field keeps everything it was recorded with, inside it included.
            wireframe.ignored = ignored
            typing.input.ignored = ignored
        }
        when (type) {
            Wireframe.TYPE_TEXT -> {
                wireframe.text = text
                if (semantics != null) texts.read(node, semantics, modifiers, wireframe, style)
                // Views placed among the letters, such as an icon in a sentence: each in its place.
                val slots = wireframe.slots
                if (!leaf && slots != null) wireframe.inline = inline(node, box, slots, children, scope, inControl, input, progress)
                wireframe.mask = masking.ofText(flags, scope)
                if (input != null && repeated.repeats(node, text.orEmpty(), input, scope)) {
                    wireframe.mask = Wireframe.MASK_ALWAYS
                    wireframe.typed = true
                }
            }

            Wireframe.TYPE_INPUT -> {
                style.putAll(typing!!.style)
            }

            Wireframe.TYPE_IMAGE -> {
                if (leafDrawing != null) {
                    wireframe.put("vector", leafDrawing)
                    wireframe.drawn = true
                } else {
                    pictures.read(node, painter, imageUrl, wireframe)
                }
            }

            Wireframe.TYPE_PLACEHOLDER -> {
                wireframe.put("label", "drawing")
            }
        }
        if (disabled && typing == null) wireframe.put("disabled", true)
        if (style.isNotEmpty()) wireframe.style = style

        // Only a view and an input have children.
        if (type == Wireframe.TYPE_VIEW || type == Wireframe.TYPE_INPUT) {
            val childFrame = ownLayer?.frame ?: box
            if (isImage) {
                // A picture painted behind the view's children: an image wireframe as its first child.
                val picture =
                    placing.place(ids.image(node), Wireframe.TYPE_IMAGE, childFrame, painter?.coordinates ?: node.coordinates, 0f, 0f)
                pictures.read(node, painter, imageUrl, picture)
                wireframe.add(picture)
            }
            // What it draws in code: behind its children first, over them last.
            if (drawn !=
                null
            ) {
                for ((index, drawing) in drawn.behind) wireframe.add(nodeDrawings.drawingImage(node, index, childFrame, drawing))
            }
            val outer = still
            still = keeps
            field = typing ?: around
            for (child in children) {
                read(child, node, childFrame, 0f, 0f, scope, inControl || control != null, typing?.typed ?: input, progress)
                    ?.let(wireframe::add)
            }
            still = outer
            field = around
            if (androidView != null) {
                androidViews.add(androidView, wireframe, childFrame.localPositionOf(node.coordinates, Offset.Zero), scope, identifier)
            }
            if (drawn !=
                null
            ) {
                for ((index, drawing) in drawn.over) wireframe.add(nodeDrawings.drawingImage(node, index, childFrame, drawing))
            }
        }

        ownLayer?.style?.clipPart?.let { placing.cutTo(wireframe, it) }

        val recorded = if (holdsInput) typing.within(wireframe) else wireframe
        var result = recorded
        if (ignored && control == null && controls.isRangeSlider(recorded)) recorded.ignored = true
        if (control != null) {
            val made = controls.asControl(wireframe, control, ignored, disabled, stillFrame)
            if (made == null) {
                // A control that shows nothing the recorder can read: the replay draws its own,
                // in the box the control is drawn in.
                val whole = placing.place(ids.of(node), control.type, parentFrame, node.coordinates, rootX, rootY)
                whole.identifier = identifier
                whole.source = node
                control.writeTo(whole)
                whole.ignored = ignored
                if (disabled) whole.put("disabled", true)
                return whole
            }
            result = made
        }
        // The root of a Compose tree is a view like any other: the root of the window is the Android view around it.
        val kept = if (inControl || result !== recorded) result else Shows.simplify(recorded)
        return if (wrappers == null) kept else wrappers.around(kept, placing)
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
            val wireframe = read(child, node, box, 0f, 0f, scope, inControl, input, inProgress) ?: continue
            val x = wireframe.x + wireframe.width / 2f
            val y = wireframe.y + wireframe.height / 2f
            val index =
                slots.indexOfFirst { x >= it.x - 0.5f && x <= it.x + it.width + 0.5f && y >= it.y - 0.5f && y <= it.y + it.height + 0.5f }
            if (index < 0) continue
            wireframe.x = round1(wireframe.x - slots[index].x)
            wireframe.y = round1(wireframe.y - slots[index].y)
            held[index] += wireframe
        }
        return slots.mapIndexed { index, slot -> InlineBox(slot.offset, slot.width, slot.height, slot.verticalAlign, held[index]) }
    }
}
