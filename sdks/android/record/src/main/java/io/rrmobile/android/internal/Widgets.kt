package io.rrmobile.android.internal

import android.graphics.RectF
import android.text.InputType
import android.text.method.PasswordTransformationMethod
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.webkit.WebView
import android.widget.CheckedTextView
import android.widget.EditText
import android.widget.ImageView
import android.widget.Spinner
import android.widget.TextView
import io.rrmobile.android.InputKind
import java.util.WeakHashMap

// The widgets the walk knows, in the order it asks them (TreeWalker.widgets). Two more have
// files of their own: ControlWidget, which stands before TextWidget because a CheckBox is a
// TextView, and MaterialLayoutWidget.

/** Content with no structure: a placeholder, or the `web` wireframe of a recorded web view (feature spec 007, rule 33). */
internal object UnstructuredWidget : Widget {
    private val whole = ViewParts().also { it.whole = true }

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        val traits = reading.trait
        if (traits and ANY == 0) return null
        if (view is WebView && WebViewRegistry.isRecorded(view)) {
            // Its page is recorded (feature spec 004): the wireframe is the box the page is drawn in.
            reading.webViews[view] = false
            wireframe.type = Wireframe.TYPE_WEB
            return whole
        }
        wireframe.type = Wireframe.TYPE_PLACEHOLDER
        wireframe.put(
            "label",
            when {
                traits and ViewTraits.WEB != 0 -> "web"
                traits and ViewTraits.CAMERA != 0 -> "camera"
                traits and ViewTraits.MAP != 0 -> "map"
                else -> "video"
            },
        )
        return whole
    }

    private const val ANY = ViewTraits.WEB or ViewTraits.CAMERA or ViewTraits.MAP or ViewTraits.VIDEO
}

/** A `Spinner`: an input of kind `select` that shows one chosen item (feature spec 007, rule 23). */
internal object SpinnerWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is Spinner) return null
        val parts = ViewParts()
        // The views of the item it shows are not recorded: the input's value says what they show.
        parts.leaf = true
        var left = view.paddingLeft.toFloat()
        var top = view.paddingTop.toFloat()
        var right = (view.width - view.paddingRight).toFloat()
        var bottom = (view.height - view.paddingBottom).toFloat()
        if (right <= left || bottom <= top) {
            left = 0f
            top = 0f
            right = view.width.toFloat()
            bottom = view.height.toFloat()
        }
        val input = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_INPUT, left, top, right, bottom)
        val label = textIn(view.selectedView, 0)
        // An item that is no text has no value the recorder can read.
        input.value = label?.text?.toString() ?: (view.selectedItem as? CharSequence)?.toString().orEmpty()
        input.inputKind = InputKind.Select
        input.put("inputType", InputKind.Select.key)
        input.mask = reading.inputMask(InputKind.Select, false)
        input.ignored = reading.ignored
        input.focused = view.isFocused
        if (label != null) {
            val style = LinkedHashMap<String, Any?>()
            reading.texts.style(label, label.currentTextColor, null, 0, style)
            // The value sits on the side the item's text does, such as the right in a right-to-left layout (feature spec 007, rule 23).
            val layout = label.layout
            if (layout != null && !style.containsKey("textAlign")) {
                hintSide(label, layout, label.text)?.takeIf { it.isNotEmpty() }?.let { style["textAlign"] = it }
            }
            if (style.isNotEmpty()) input.style = style
        }
        parts.main = input
        return parts
    }

    /** The first text inside the item a spinner shows. */
    private fun textIn(
        view: View?,
        depth: Int,
    ): TextView? {
        if (view is TextView) return view
        if (view !is ViewGroup || depth > 4) return null
        for (index in 0 until view.childCount) textIn(view.getChildAt(index), depth + 1)?.let { return it }
        return null
    }
}

/** A text editor: an input with its kind and its value (feature spec 007, rules 21 and 22). */
internal class EditorWidget : Widget {
    /** The editors that were a password input once. Each stays one, also while the app shows what was typed. */
    private val passwords = WeakHashMap<View, Boolean>()

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is EditText) return null
        val parts = ViewParts()
        val type = view.inputType
        val kind = kind(view, type, reading.trait)

        // The input is the box the letters are typed in, inside the padding and the drawables
        // beside the text: the replay draws the value in that box. One line is as high as its
        // letters, where the view's gravity puts it, and several lines fill the room there is.
        var left = view.totalPaddingLeft.toFloat()
        var right = (view.width - view.totalPaddingRight).toFloat()
        var top = view.totalPaddingTop.toFloat()
        val layout = view.layout
        var bottom =
            if (kind != InputKind.Textarea &&
                layout != null
            ) {
                top + layout.height
            } else {
                (view.height - view.extendedPaddingBottom).toFloat()
            }
        if (right <= left || bottom <= top) {
            left = 0f
            top = 0f
            right = view.width.toFloat()
            bottom = view.height.toFloat()
        }
        val input = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_INPUT, left, top, right, bottom)
        // What was typed, not the dots a password field shows.
        input.value = view.text?.toString().orEmpty()
        val password = password(view, type)
        input.password = password
        input.inputKind = kind
        input.put("inputType", if (password) "password" else kind.key)
        input.mask = reading.inputMask(kind, password)
        input.ignored = reading.ignored
        input.focused = view.isFocused
        val style = LinkedHashMap<String, Any?>()
        reading.texts.style(view, view.currentTextColor, null, 0, style)
        // The side the value sits on in the box, as the view's gravity and alignment put it.
        if (layout != null) textSide(view, layout, 0)?.let { style["textAlign"] = it }
        if (style.isNotEmpty()) input.style = style

        // The hint and the drawables beside the text are the input's children, placed in its box.
        // Material's text field draws the hint itself, as its label, and the editor draws none
        // while still saying it has one: the label is recorded with the field (rule 30).
        if (view.text.isNullOrEmpty() && !view.hint.isNullOrEmpty() && reading.labelled !== view) {
            val hint = reading.part(view, ViewSlots.HINT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.hint(view, hint)) {
                reading.box(view, hint)
                // A hint is a label: the keywords of the input's identifier are about its value.
                hint.mask = reading.textMask(keywords = false)
                input.add(hint)
            }
        }
        TextWidget.compound(view, reading)?.forEach(input::add)
        input.children?.let { children ->
            for (child in children) {
                child.x = reading.round1(child.x - input.x)
                child.y = reading.round1(child.y - input.y)
            }
        }
        parts.main = input
        return parts
    }

    /** The first row of the table in rule 22 that fits. */
    private fun kind(
        view: EditText,
        type: Int,
        traits: Int,
    ): InputKind {
        val kind = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        return when {
            type == InputType.TYPE_NULL -> InputKind.Select

            kind == InputType.TYPE_CLASS_TEXT &&
                (
                    variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                        variation == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS
                ) -> InputKind.Email

            kind == InputType.TYPE_CLASS_NUMBER -> InputKind.Number

            kind == InputType.TYPE_CLASS_PHONE -> InputKind.Tel

            kind == InputType.TYPE_CLASS_TEXT && variation == InputType.TYPE_TEXT_VARIATION_URI -> InputKind.Url

            view.imeOptions and EditorInfo.IME_MASK_ACTION == EditorInfo.IME_ACTION_SEARCH ||
                traits and ViewTraits.SEARCH != 0 -> InputKind.Search

            kind == InputType.TYPE_CLASS_TEXT && type and InputType.TYPE_TEXT_FLAG_MULTI_LINE != 0 -> InputKind.Textarea

            else -> InputKind.Text
        }
    }

    private fun password(
        view: EditText,
        type: Int,
    ): Boolean {
        val kind = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        val now =
            when (kind) {
                InputType.TYPE_CLASS_TEXT -> {
                    variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
                }

                InputType.TYPE_CLASS_NUMBER -> {
                    variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD
                }

                else -> {
                    false
                }
            } || view.transformationMethod is PasswordTransformationMethod
        if (now) {
            if (passwords[view] == null) passwords[view] = true
            return true
        }
        // An app can show a password by making the field a plain one. It is still a password.
        return passwords.isNotEmpty() && passwords[view] == true
    }
}

/**
 * A `TextView`: its text or its hint, the drawables beside it, and the check mark of a
 * `CheckedTextView` (feature spec 007, rules 15 to 20 and 24).
 */
internal object TextWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is TextView) return null
        val parts = ViewParts()
        if (!view.text.isNullOrEmpty()) {
            val text = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.text(view, text, reading)) {
                reading.box(view, text)
                val mask = reading.textMask()
                text.mask = mask
                // A text recorded paragraph by paragraph is masked in every paragraph (rule 17).
                text.children?.forEach { if (it.type == Wireframe.TYPE_TEXT) it.mask = mask }
                parts.main = text
            }
        } else if (!view.hint.isNullOrEmpty()) {
            val hint = reading.part(view, ViewSlots.HINT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.hint(view, hint)) {
                reading.box(view, hint)
                hint.mask = reading.textMask(keywords = false)
                parts.main = hint
            }
        }
        parts.behind = compound(view, reading)
        if (view is CheckedTextView) parts.over = checkMark(view, reading)
        return parts
    }

    /**
     * The check mark of a `CheckedTextView`, which is a text and not a control (rule 24): its
     * drawable, read like a drawable beside a text (rule 19), where the view draws it. The view
     * places the mark each time it draws, by its gravity, padding and direction, so its bounds are
     * where it was last drawn, moved by the view's scroll position. Null when there is none.
     */
    private fun checkMark(
        view: CheckedTextView,
        reading: ViewReading,
    ): ArrayList<Wireframe>? {
        val drawable = view.checkMarkDrawable ?: return null
        if (drawable.bounds.isEmpty) return null
        val list = ArrayList<Wireframe>(1)
        reading
            .drawable(
                view,
                drawable,
                true,
                ViewSlots.CHECK_MARK,
                ViewSlots.MOST_CHECK_MARK,
                -view.scrollX.toFloat(),
                0f,
                1f,
                1f,
                list,
                view.checkMarkTintList,
            )
        return list.takeIf { it.isNotEmpty() }
    }

    /**
     * The drawables at the sides of the text, each where the view draws it (rule 19), placed in
     * the view. Null when it has none.
     */
    fun compound(
        view: TextView,
        reading: ViewReading,
    ): ArrayList<Wireframe>? {
        val drawables = view.compoundDrawables
        var out: ArrayList<Wireframe>? = null
        for (side in 0 until 4) {
            val drawable = drawables[side] ?: continue
            val bounds = drawable.bounds
            if (bounds.isEmpty) continue
            // Where TextView.onDraw moves the canvas to before it draws each one.
            val padLeft = view.compoundPaddingLeft
            val padTop = view.compoundPaddingTop
            val across = view.width - view.compoundPaddingRight - padLeft
            val down = view.height - view.compoundPaddingBottom - padTop
            val dx: Float
            val dy: Float
            when (side) {
                LEFT -> {
                    dx = view.paddingLeft.toFloat()
                    dy = padTop + (down - bounds.height()) / 2f
                }

                TOP -> {
                    dx = padLeft + (across - bounds.width()) / 2f
                    dy = view.paddingTop.toFloat()
                }

                RIGHT -> {
                    dx = (view.width - view.paddingRight - bounds.width()).toFloat()
                    dy = padTop + (down - bounds.height()) / 2f
                }

                else -> {
                    dx = padLeft + (across - bounds.width()) / 2f
                    dy = (view.height - view.paddingBottom - bounds.height()).toFloat()
                }
            }
            val list = out ?: ArrayList<Wireframe>(2).also { out = it }
            // An icon beside a text is what the view shows there: a picture is an image, as in an ImageView.
            reading
                .drawable(
                    view,
                    drawable,
                    true,
                    ViewSlots.COMPOUND + side * ViewSlots.PER_SIDE,
                    ViewSlots.PER_SIDE,
                    dx,
                    dy,
                    1f,
                    1f,
                    list,
                    view.compoundDrawableTintList,
                )
        }
        return out?.takeIf { it.isNotEmpty() }
    }

    // The order TextView.getCompoundDrawables gives them in.
    private const val LEFT = 0
    private const val TOP = 1
    private const val RIGHT = 2
}

/**
 * React Native's text view of 0.89, `PreparedLayoutTextView`, which is no `TextView` and draws its
 * text itself: a text, as a `TextView` with the same layout is (feature spec 010, rules 5 to 8
 * and 11). The views inside it, such as a view inside the text, are read as its children.
 */
internal object ReactTextWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (reading.trait and ViewTraits.REACT_TEXT == 0) return null
        // A class that lacks what these rules read, and any failure, leaves the view to the native rules (rules 1 and 2).
        val access = reading.react.access(view) ?: return null
        val parts = ViewParts()
        val text = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
        val read =
            try {
                val prepared = reading.react.prepared(view, access)
                prepared != null && reading.texts.prepared(view, prepared, text, reading)
            } catch (_: Throwable) {
                return null
            }
        // Its drawing code draws the text, which is recorded as a text: it is not run (rule 8).
        // One with no prepared layout yet is a view with its box.
        parts.ownsDrawing = true
        if (read) {
            reading.box(view, text)
            text.mask = reading.textMask()
            parts.main = text
        }
        return parts
    }
}

/**
 * React Native's `ReactImageView`: an image with the view's box, as an image the recorder cannot
 * read is, known by the network address of its source when it has one. The pictures Fresco draws
 * in it are not read (feature spec 010, rule 18).
 */
internal object ReactImageWidget : Widget {
    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (reading.trait and ViewTraits.REACT_IMAGE == 0) return null
        val parts = ViewParts()
        parts.ownsDrawing = true
        val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, 0f, 0f, view.width.toFloat(), view.height.toFloat())
        // With the image URL marker the image is known by its address (feature spec 007, rule 36);
        // without it, by the address of the source React Native shows (feature spec 010, rule 18).
        (reading.marks.imageUrl(view) ?: reading.react.imageUrl(view))?.let { image.src = it }
        // React Native's resizeMode, cover by default, as the wireframe's fit (feature spec 010, rule 18).
        reading.react.imageFit(view)?.let { image.put("fit", it) }
        parts.main = image
        return parts
    }
}

/** An `ImageView`: the picture it shows, in the box it is drawn in (feature spec 007, rules 27 and 28). */
internal object ImageWidget : Widget {
    private val drawn = RectF()

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is ImageView) return null
        val parts = ViewParts()
        val padLeft = view.paddingLeft.toFloat()
        val padTop = view.paddingTop.toFloat()
        val innerRight = (view.width - view.paddingRight).toFloat()
        val innerBottom = (view.height - view.paddingBottom).toFloat()
        if (innerRight <= padLeft || innerBottom <= padTop) return parts
        val drawable = view.drawable
        // With the image URL marker the image is known by its address (rule 36). A picture of
        // expo-image's is known by the address of the source it shows (feature spec 010, rule 27).
        val url =
            reading.marks.imageUrl(view)
                ?: if (drawable != null && reading.trait and ViewTraits.EXPO_IMAGE != 0) reading.react.expoImageUrl(view) else null
        val bounds = drawable?.bounds
        if (drawable == null || bounds == null || bounds.isEmpty) {
            // Nothing is shown yet. With the marker, the image is known by its address already:
            // it will fill the room the view has for it the way the scale type says.
            if (url != null) {
                val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, padLeft, padTop, innerRight, innerBottom)
                image.src = url
                when (view.scaleType) {
                    ImageView.ScaleType.CENTER_CROP -> {
                        image.put("fit", "cover")
                    }

                    ImageView.ScaleType.FIT_XY -> {
                        image.put("fit", "fill")
                    }

                    else -> {}
                }
                parts.main = image
            }
            return parts
        }

        // Where the scale type puts the drawable: its bounds, moved by the view's matrix, inside the padding.
        drawn.set(bounds)
        view.imageMatrix.mapRect(drawn)
        drawn.offset(padLeft, padTop)
        if (drawn.width() <= 0f || drawn.height() <= 0f) return parts
        // The part of it the view shows: the view cuts the picture off at its padding only when asked to.
        val crop = view.cropToPadding
        val left = maxOf(drawn.left, if (crop) padLeft else 0f)
        val top = maxOf(drawn.top, if (crop) padTop else 0f)
        val right = minOf(drawn.right, if (crop) innerRight else view.width.toFloat())
        val bottom = minOf(drawn.bottom, if (crop) innerBottom else view.height.toFloat())
        if (right <= left || bottom <= top) return parts
        val cut = left > drawn.left + EDGE || top > drawn.top + EDGE || right < drawn.right - EDGE || bottom < drawn.bottom - EDGE

        if (url != null) {
            val image = reading.part(view, ViewSlots.IMAGE, Wireframe.TYPE_IMAGE, left, top, right, bottom)
            image.src = url
            image.put("fit", if (cut) "cover" else "fill")
            parts.main = image
            return parts
        }
        val scaleX = drawn.width() / bounds.width()
        val scaleY = drawn.height() / bounds.height()
        val shown = ArrayList<Wireframe>(1)
        if (reading
                .drawable(
                    view,
                    drawable,
                    true,
                    ViewSlots.IMAGE,
                    ViewSlots.MOST_IMAGE,
                    drawn.left - bounds.left * scaleX,
                    drawn.top - bounds.top * scaleY,
                    scaleX,
                    scaleY,
                    shown,
                    view.imageTintList,
                )
        ) {
            parts.leftOut = true
        }
        if (shown.size == 1) {
            val only = shown[0]
            if (cut) {
                only.x = reading.points(left)
                only.y = reading.points(top)
                only.width = reading.points(right - left)
                only.height = reading.points(bottom - top)
                reading.box(view, only)
            }
            if (only.type == Wireframe.TYPE_IMAGE) only.put("fit", if (cut) "cover" else "fill")
            parts.main = only
        } else if (shown.isNotEmpty()) {
            // A drawable of several layers: each is a part of the view.
            parts.behind = shown
        }
        return parts
    }

    /** How far apart, in pixels, two edges may be and still count as the same. */
    private const val EDGE = 0.75f
}
