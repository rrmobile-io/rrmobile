package io.rrmobile.android.compose.internal.controls

import io.rrmobile.android.internal.Control
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.Shows
import io.rrmobile.android.internal.Wireframe

/** Makes the wireframe of a control from what its view shows (feature 002). */
internal class ControlMaker(
    private val ids: IdRegistry,
) {
    /**
     * Makes the control of a view that says it is one. [wireframe] is what the view shows, and
     * [frame] the frame that a progress indicator keeps. Null for a control that shows nothing the
     * recorder can read.
     */
    fun asControl(
        wireframe: Wireframe,
        control: Control,
        ignored: Boolean,
        disabled: Boolean,
        frame: HeldFrame?,
    ): Wireframe? {
        if (!wireframe.hasText()) {
            // The whole view is the control, and holds what it shows.
            return if (shows(wireframe)) becomeControl(wireframe, control, ignored, disabled, frame) else null
        }
        // A row that is the control together with its label, such as a row with a checkbox
        // and a text. The row stays a view, and the part of it that holds no text and shows
        // more than a picture is the control. When there is no such part, the row is.
        val (part, holder) = pick(wireframe, control.type) ?: return becomeControl(wireframe, control, ignored, disabled, frame)
        val list = holder.children!!
        list[list.indexOf(part)] = becomeControl(part, control, ignored, disabled, frame)
        return wireframe
    }

    /**
     * True for the view of a `RangeSlider`: it holds a slider for each thumb and the drawing of its
     * track. Compose does not say that the view is a slider, and a marker on it is meant for all of it.
     */
    fun isRangeSlider(wireframe: Wireframe): Boolean {
        val parts = wireframe.children ?: return false
        return parts.count { it.type == Wireframe.TYPE_SLIDER } == 2 && parts.none { it.type != Wireframe.TYPE_SLIDER && it.hasText() }
    }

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
            Wireframe.TYPE_VIEW -> Shows.paints(wireframe) || wireframe.children?.any(::shows) == true
            Wireframe.TYPE_PLACEHOLDER -> false
            else -> true
        }

    /** True when [wireframe] shows more than a picture: a drawing made in code, a painted box, a placeholder or a control. */
    private fun showsMore(wireframe: Wireframe): Boolean =
        when (wireframe.type) {
            Wireframe.TYPE_IMAGE -> wireframe.drawn
            Wireframe.TYPE_VIEW -> Shows.paints(wireframe) || wireframe.children?.any(::showsMore) == true
            Wireframe.TYPE_TEXT, Wireframe.TYPE_INPUT -> false
            else -> true
        }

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
        frame: HeldFrame?,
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
                        if (it.children.isNullOrEmpty() && Shows.paints(it) && source != null) {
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
}
