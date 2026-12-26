package io.rrmobile.android.internal.views

import io.rrmobile.android.internal.IdRegistry

/**
 * The parts one Android view can be recorded as, beside its own wireframe. Each part has a slot,
 * and [IdRegistry.part] gives a slot of a view the same ID at every reading. A part that can be
 * several wireframes, such as a background of layers, owns the slots from its number up to the
 * next part's.
 */
internal object ViewSlots {
    /** The layers of the background, from the back. */
    const val BACKGROUND = 0

    /** The layers of the foreground. */
    const val FOREGROUND = 16

    /** The text of a view that shows more than its text. */
    const val TEXT = 32

    /** The hint an input shows while it is empty. */
    const val HINT = 33

    /** What an image view shows, when the view shows more than that. */
    const val IMAGE = 34

    /** The drawables at the left, top, right and bottom of a text: [PER_SIDE] slots each. */
    const val COMPOUND = 42
    const val PER_SIDE = 4

    /** The box of the padding, around children that are cut off at it (feature spec 007, rule 9). */
    const val PADDING_BOX = 58

    /** What the spans of a text show in place of letters, counted through the text: [MOST_INLINE] slots. */
    const val INLINE = 64
    const val MOST_INLINE = 64

    /** The control of a view that shows a control beside its text (feature spec 007, rule 25). */
    const val CONTROL = 128

    /** What a control shows: its track or button first, then its thumb, [PER_LOOK] slots for each drawable. */
    const val LOOK = 129
    const val PER_LOOK = 6
    const val MOST_LOOKS = 4

    /** The label of Material's text field, and the title and subtitle of its collapsing toolbar (rule 30). */
    const val LABEL = 153
    const val SUBTITLE = 154

    /** The line under a filled text field: the one at rest, then the one that shows while it is focused. */
    const val UNDERLINE = 155
    const val MOST_UNDERLINE = 2

    /** The scrim of a collapsing toolbar. */
    const val SCRIM = 159
    const val MOST_SCRIM = 4

    /** The check mark of a `CheckedTextView` (feature spec 007, rule 24). */
    const val CHECK_MARK = 163
    const val MOST_CHECK_MARK = 4

    /** The empty view that marks where the content of a scroll view ends (feature spec 007, rule 31). */
    const val SCROLL_END = 167

    /** The shape a Material view cuts what it shows to, and the outline it draws along it (feature spec 007, rule 9). */
    const val SHAPE = 168
    const val SHAPE_STROKE = 169

    /** The box a view's clip bounds leave of it (feature spec 007, rule 9). */
    const val CLIP_BOUNDS = 170

    /** The first slot that is free for a part these do not cover. */
    const val FREE = 171

    /** How many wireframes a background, a foreground or an image may be. More are left out. */
    const val MOST_LAYERS = 16
    const val MOST_IMAGE = 8
}
