package io.rrmobile.android.internal

import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.AbsSeekBar
import android.widget.CompoundButton
import android.widget.ProgressBar
import android.widget.RadioButton
import android.widget.RatingBar
import android.widget.Switch

/**
 * A check box, radio button, switch, slider or progress indicator (feature spec 007, rules 24 to
 * 26). The class of a view says which control it is, and the control holds what it shows
 * (feature spec 002): the drawables it is drawn with, read without pixels, or what its own
 * drawing code draws.
 *
 * The control is a part of the view, in the box of its drawables, so a view that shows nothing
 * else is recorded as the control itself, and a view that also has a text or a background stays
 * a `view` that holds the control beside them. The wireframe is written with the same fields as
 * a control of Compose ([Control]), so the replay treats both alike.
 *
 * A control whose drawables cannot all be read, such as a thumb that is a vector drawable in two
 * colors, holds nothing: the replay then draws a control of its own (rule 25). A small vector
 * drawable in one color is read, as an image with its PNG (feature spec 005, rule 16).
 */
internal class ControlWidget : Widget {
    /**
     * The frame of a progress indicator, whose drawing can change on every frame while its value
     * stays the same (decision 0018). [since] is when its value or size last changed, [renewed]
     * whether it has been read again a second after that, and [still] whether this reading keeps
     * the frame: then the indicator holds [children], what it held when it was last read.
     */
    private class Frame(
        val value: Float?,
        val width: Int,
        val height: Int,
        val since: Long,
        var seen: Int,
    ) {
        var renewed = false
        var still = false
        var children: MutableList<Wireframe>? = null
    }

    /**
     * The frame of every progress indicator of the last reading. A frame holds wireframes, which
     * know their view, so the frames of views that are gone are dropped after every reading
     * ([forget]): nothing here keeps a view alive.
     */
    private val frames = HashMap<View, Frame>()
    private val looks = ArrayList<Drawable?>(ViewSlots.MOST_LOOKS)

    /** The tint the view gives each of [looks], where it says, in the same order: a new tint makes a new PNG (feature spec 005, rule 17). */
    private val tints = ArrayList<Any?>(ViewSlots.MOST_LOOKS)
    private val box = Rect()
    private val range = FloatArray(3)

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? =
        when {
            view is CompoundButton -> {
                button(view, wireframe, reading)
            }

            // A bar the user can set is a slider, and a rating bar that only shows a rating is an indicator.
            view is AbsSeekBar -> {
                if (view is RatingBar &&
                    view.isIndicator
                ) {
                    bar(view, amount(view), reading)
                } else {
                    bar(
                        view,
                        Control(
                            Wireframe.TYPE_SLIDER,
                            value = view.progress.toFloat(),
                            min = min(view).toFloat(),
                            max = view.max.toFloat(),
                        ),
                        reading,
                    )
                }
            }

            view is ProgressBar -> {
                bar(view, amount(view), reading)
            }

            reading.trait and ViewTraits.SLIDER != 0 -> {
                slider(view, reading)
            }

            else -> {
                null
            }
        }

    /** Drops what is kept of the indicators that the reading numbered [walk] did not meet. */
    fun forget(walk: Int) {
        if (frames.isEmpty()) return
        val each = frames.values.iterator()
        while (each.hasNext()) if (each.next().seen != walk) each.remove()
    }

    /** A `CompoundButton`: a switch, a radio button, or else a check box (rule 24). */
    private fun button(
        view: CompoundButton,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        val trait = reading.trait
        val type =
            when {
                view is Switch || trait and ViewTraits.SWITCH != 0 -> Wireframe.TYPE_SWITCH

                view is RadioButton -> Wireframe.TYPE_RADIO

                // A chip is a control only when it can be checked. Any other chip is the text it is.
                trait and ViewTraits.CHIP != 0 && !checkable(view) -> return null

                else -> Wireframe.TYPE_CHECKBOX
            }
        val control = Control(type, checked = view.isChecked)
        // Its text, and the drawables beside the text, are a text view's.
        val parts = TextWidget.read(view, wireframe, reading) ?: ViewParts()

        // The drawables that are the control, from back to front. Each has the place the view
        // gave it when it last drew, in the view's own box.
        looks.clear()
        tints.clear()
        var dx = 0f
        var read = true
        try {
            if (type == Wireframe.TYPE_SWITCH) {
                if (view is Switch) {
                    looks.add(view.trackDrawable)
                    tints.add(view.trackTintList)
                    looks.add(view.thumbDrawable)
                    tints.add(view.thumbTintList)
                    // A word drawn on the thumb is a text drawn in code, which is not read.
                    if (view.showText) read = false
                } else {
                    val material = trait and ViewTraits.MATERIAL_SWITCH != 0
                    if (CompatSwitches.showsText(view)) read = false
                    looks.add(CompatSwitches.track(view))
                    if (material) looks.add(MaterialSwitches.decoration(view))
                    looks.add(CompatSwitches.thumb(view))
                    if (material) looks.add(MaterialSwitches.icon(view))
                }
            } else {
                val button = view.buttonDrawable
                looks.add(button)
                tints.add(view.buttonTintList)
                if (trait and ViewTraits.MATERIAL_CHECK != 0) {
                    looks.add(MaterialChecks.icon(view))
                    // Material draws a check box with no text in the middle of the view.
                    if (button != null && view.text.isNullOrEmpty() && MaterialChecks.centered(view)) {
                        dx =
                            (
                                (view.width - button.intrinsicWidth) / 2 * (
                                    if (view.layoutDirection ==
                                        View.LAYOUT_DIRECTION_RTL
                                    ) {
                                        -1
                                    } else {
                                        1
                                    }
                                )
                            ).toFloat()
                    }
                }
            }
        } catch (_: Throwable) {
            // A release of the library that lacks one of these: the control fills the view and holds nothing.
            read = false
            looks.clear()
        }
        box.setEmpty()
        for (drawable in looks) if (drawable != null && !drawable.bounds.isEmpty) box.union(drawable.bounds)
        if (!read && box.isEmpty) box.set(0, 0, view.width, view.height)

        if (box.isEmpty) {
            // No part of the view is the control, as in a toggle button and a chip: the whole
            // view is, and holds its background and its text (feature spec 002, rule 5).
            wireframe.type = type
            control.writeTo(wireframe)
            wireframe.ignored = reading.ignored
            return parts
        }
        val part = reading.part(view, ViewSlots.CONTROL, type, box.left + dx, box.top.toFloat(), box.right + dx, box.bottom.toFloat())
        control.writeTo(part)
        part.ignored = reading.ignored
        if (!view.isEnabled) part.put("disabled", true)
        if (read) {
            val shown = ArrayList<Wireframe>(looks.size)
            var all = true
            for ((index, drawable) in looks.withIndex()) {
                if (drawable == null) continue
                if (!reading
                        .look(
                            view,
                            drawable,
                            ViewSlots.LOOK + index * ViewSlots.PER_LOOK,
                            ViewSlots.PER_LOOK,
                            dx,
                            0f,
                            shown,
                            tints.getOrNull(index),
                        )
                ) {
                    all = false
                    break
                }
            }
            if (all) hold(part, shown, reading)
        }
        // The text is drawn first, and the control beside it.
        parts.main?.let(parts::behind)
        parts.main = part
        return parts
    }

    private fun checkable(view: View): Boolean =
        try {
            MaterialChips.checkable(view)
        } catch (_: Throwable) {
            false
        }

    /**
     * A `ProgressBar`: an indicator, or the slider a `SeekBar` is. The control is the whole view,
     * and holds its track and its thumb.
     */
    private fun bar(
        view: ProgressBar,
        control: Control,
        reading: ViewReading,
    ): ViewParts {
        val parts = ViewParts()
        // The control holds what the view draws, so the walk does not record that again.
        parts.ownsDrawing = true
        val part = whole(view, control, reading)
        // A progress indicator keeps a still frame (rule 26).
        val frame = if (control.type == Wireframe.TYPE_PROGRESS) frameOf(view, control.value, reading) else null
        if (frame != null && frame.still) {
            part.children = frame.children
        } else {
            look(view, part, reading)
            frame?.children = part.children
        }
        parts.main = part
        return parts
    }

    /** Material's `Slider`: it draws its track and its thumb in code. */
    private fun slider(
        view: View,
        reading: ViewReading,
    ): ViewParts? {
        try {
            MaterialSliders.read(view, range)
        } catch (_: Throwable) {
            // Not a slider this recorder can read: the view is recorded as what it draws.
            return null
        }
        val parts = ViewParts()
        parts.ownsDrawing = true
        val part =
            whole(view, Control(Wireframe.TYPE_SLIDER, value = round3(range[0]), min = round3(range[1]), max = round3(range[2])), reading)
        drawing(view, part, reading)
        parts.main = part
        return parts
    }

    /** The control as a part that fills [view]. */
    private fun whole(
        view: View,
        control: Control,
        reading: ViewReading,
    ): Wireframe {
        val part = reading.part(view, ViewSlots.CONTROL, control.type, 0f, 0f, view.width.toFloat(), view.height.toFloat())
        control.writeTo(part)
        part.ignored = reading.ignored
        if (!view.isEnabled) part.put("disabled", true)
        return part
    }

    /** Gives [part] what a progress bar or a seek bar shows, when all of it can be read. */
    private fun look(
        view: ProgressBar,
        part: Wireframe,
        reading: ViewReading,
    ) {
        // Material's indicators draw themselves in code, and nothing else.
        val trait = reading.trait
        if (trait and ViewTraits.INDICATOR != 0) {
            drawing(view, part, reading)
            return
        }
        // Any other bar with drawing code of its own may draw anything beside what Android's
        // draws, or in place of it: what it shows cannot be told, and it holds nothing.
        if (trait and ViewTraits.DRAWS != 0 && trait and ViewTraits.DRAWS_AS_ANDROID == 0) return
        // Android may draw the track mirrored in a right-to-left layout, and does not say whether
        // it does. Such a bar holds nothing, so that it is not recorded the wrong way round.
        if (view.layoutDirection == View.LAYOUT_DIRECTION_RTL) return
        val shown = ArrayList<Wireframe>(2)
        // Android draws both inside the view's padding.
        val left = view.paddingLeft.toFloat()
        val top = view.paddingTop.toFloat()
        val track = view.currentDrawable
        if (track != null && !reading.look(view, track, ViewSlots.LOOK, ViewSlots.PER_LOOK, left, top, shown, view.progressTintList)) return
        if (view is AbsSeekBar) {
            // The marks of a bar with steps are one drawable drawn many times: not read.
            if (view.tickMark != null) return
            val thumb = view.thumb
            if (thumb != null &&
                !reading
                    .look(
                        view,
                        thumb,
                        ViewSlots.LOOK + ViewSlots.PER_LOOK,
                        ViewSlots.PER_LOOK,
                        left - view.thumbOffset,
                        top,
                        shown,
                        view.thumbTintList,
                    )
            ) {
                return
            }
        }
        hold(part, shown, reading)
    }

    /**
     * Gives [part], which fills [view], what the view's own drawing code draws (rule 29), when
     * all of it is recorded.
     */
    private fun drawing(
        view: View,
        part: Wireframe,
        reading: ViewReading,
    ) {
        val vector = reading.drawings.read(view) ?: return
        if (reading.drawings.incomplete) return
        val image = Wireframe(reading.ids.drawing(view, 0), Wireframe.TYPE_IMAGE, 0f, 0f, part.width, part.height)
        image.box = part.box
        image.ownerIdentifier = reading.identifier
        image.put("vector", vector)
        image.drawn = true
        part.add(image)
    }

    /** Makes [shown], which are placed in the view, the children of [part], placed in its box. */
    private fun hold(
        part: Wireframe,
        shown: List<Wireframe>,
        reading: ViewReading,
    ) {
        for (child in shown) {
            child.x = reading.round1(child.x - part.x)
            child.y = reading.round1(child.y - part.y)
            part.add(child)
        }
    }

    /** How far along an indicator is, from 0 to 1. One that shows no amount has no value. */
    private fun amount(view: ProgressBar): Control {
        if (view.isIndeterminate) return Control(Wireframe.TYPE_PROGRESS)
        val min = min(view)
        val range = view.max - min
        if (range <= 0) return Control(Wireframe.TYPE_PROGRESS)
        return Control(Wireframe.TYPE_PROGRESS, value = round3(((view.progress - min).toFloat() / range).coerceIn(0f, 1f)))
    }

    private fun min(view: ProgressBar): Int = if (Build.VERSION.SDK_INT >= 26) view.min else 0

    /**
     * Whether a progress indicator keeps its frame. It is read when it appears, once more a second
     * later, and whenever its value or size changes, and keeps its frame in between. The second
     * reading keeps an animation from being held at its first frame, which can be nearly empty.
     * One that was not on the screen at the last reading is read anew: its frame is gone.
     */
    private fun frameOf(
        view: View,
        value: Float?,
        reading: ViewReading,
    ): Frame {
        val now = SystemClock.uptimeMillis()
        val last = frames[view]
        if (last == null || last.value != value || last.width != view.width || last.height != view.height) {
            return Frame(value, view.width, view.height, now, reading.walk).also { frames[view] = it }
        }
        last.seen = reading.walk
        last.still = last.renewed || now - last.since < RENEW_AFTER
        if (!last.still) last.renewed = true
        return last
    }

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

    private companion object {
        /** How long after a progress indicator appears, or changes, it is read once more, in milliseconds. */
        const val RENEW_AFTER = 1000L
    }
}
