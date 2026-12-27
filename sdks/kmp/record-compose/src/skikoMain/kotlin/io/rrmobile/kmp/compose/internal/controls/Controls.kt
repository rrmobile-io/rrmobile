package io.rrmobile.kmp.compose.internal.controls

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.state.ToggleableState
import io.rrmobile.kmp.compose.internal.LOOK_PART
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.boxes.paints
import io.rrmobile.kmp.compose.internal.number
import io.rrmobile.kmp.internal.Wireframe

internal class Control(
    val type: String,
    val props: Map<String, Any?>,
)

internal fun controlOf(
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
 * True for what a `RangeSlider` holds: a slider for each thumb, and the drawing of its track. Compose
 * does not say that the view around them is a slider, and a marker on it is meant for all of it.
 */
internal fun isRangeSlider(children: List<Wireframe>): Boolean =
    children.count { it.type == "slider" } == 2 && children.none { it.type != "slider" && holdsText(it) }

/** Makes the wireframe of a control from what its node shows. */
internal class ControlReader(
    private val state: ReadState,
) {
    /**
     * Makes the control of a node that says it is one (specs/platforms/android.md, "Controls",
     * rules 1 and 2). A control with no text inside it is one wireframe that holds what it shows.
     * A row that is a control together with its label stays a view, and the part of it that holds
     * no text and shows more than a picture becomes the control: the last such part for a switch,
     * the first for anything else. When no part does, the whole row is the control.
     */
    fun asControl(
        look: Wireframe,
        control: Control,
        info: LayoutInfo,
        ignored: Boolean,
    ): Wireframe {
        if (holdsText(look)) {
            val picked = pick(look, control.type)
            if (picked != null) {
                val (part, holder) = picked
                holder.children[holder.children.indexOf(part)] = becomeControl(part, control, info, ignored)
                return look
            }
        }
        return becomeControl(look, control, info, ignored)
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

    /** True when [wireframe] shows more than a picture: a drawing made in code, a painted box, a placeholder or a control. */
    private fun showsMore(wireframe: Wireframe): Boolean =
        when (wireframe.type) {
            "image" -> wireframe in state.drawnImages
            "view" -> paints(wireframe) || wireframe.children.any { showsMore(it) }
            "text", "input" -> false
            else -> true
        }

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
        ignored: Boolean,
    ): Wireframe {
        val result = Wireframe(look.id, control.type)
        result.x = look.x
        result.y = look.y
        result.width = look.width
        result.height = look.height
        // A progress indicator is no input: ignore has no effect on it.
        result.ignored = ignored && control.type != "progress"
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
                if (look in state.drawnImages) state.drawnImages.add(held)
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

    private fun id(
        info: LayoutInfo,
        part: Int,
    ): Int = state.id(info, part)
}

private fun holdsText(wireframe: Wireframe): Boolean =
    wireframe.type == "text" || wireframe.type == "input" || wireframe.children.any { holdsText(it) }
