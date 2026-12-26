package io.rrmobile.android.internal

import io.rrmobile.android.InputKind
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.ViewInfo
import io.rrmobile.android.ViewKind
import io.rrmobile.android.internal.events.GuestTree

/**
 * The privacy rules that depend on a view's identifier: the three selectors and the keywords.
 * Used by the tree walk on the main thread. The answer for an identifier never changes during
 * a recording, so it is worked out once.
 */
@RRMobileInternalApi
public class PrivacyRules(
    options: RecordOptions,
    report: (Throwable) -> Unit,
) {
    private val block = matchers(options.blockSelector, "blockSelector", report)
    private val ignore = matchers(options.ignoreSelector, "ignoreSelector", report)
    private val mask = matchers(options.maskTextSelector, "maskTextSelector", report)
    private val keywords = options.maskTextKeywords.mapTo(HashSet()) { it.lowercase() }
    private val maskAllInputs = options.maskAllInputs
    private val maskedKinds = options.maskInputOptions.filterValues { it }.keys
    private val known = HashMap<String, Int>()

    /** Which of [BLOCK], [IGNORE], [MASK] and [KEYWORD] hold for a view with this identifier. */
    public fun flags(identifier: String?): Int {
        if (identifier == null) return 0
        return known.getOrPut(identifier) {
            var flags = 0
            if (matches(block, identifier)) flags = flags or BLOCK
            if (matches(ignore, identifier)) flags = flags or IGNORE
            if (matches(mask, identifier)) flags = flags or MASK
            if (keywords.isNotEmpty() && words(identifier).any { it in keywords }) flags = flags or KEYWORD
            flags
        }
    }

    /** Whether the options mask an input of this kind that no marker or selector decides for. */
    public fun masksInput(kind: InputKind?): Boolean = maskAllInputs || (kind != null && kind in maskedKinds)

    private fun matches(
        matchers: List<Any>,
        identifier: String,
    ): Boolean {
        for (matcher in matchers) {
            if (matcher is String && matcher == identifier) return true
            if (matcher is Regex && matcher.containsMatchIn(identifier)) return true
        }
        return false
    }

    private fun matchers(
        list: List<Any>,
        option: String,
        report: (Throwable) -> Unit,
    ): List<Any> =
        list.filter {
            val valid = it is String || it is Regex
            if (!valid) report(IllegalArgumentException("$option takes strings and Regex values, not ${it.javaClass.name}"))
            valid
        }

    @RRMobileInternalApi
    public companion object {
        public const val BLOCK: Int = 1
        public const val IGNORE: Int = 2
        public const val MASK: Int = 4
        public const val KEYWORD: Int = 8

        /**
         * The words of an identifier, in lower case. A word is a run of letters or a run of
         * digits, and inside a run of letters a capital after a small letter starts a new word.
         */
        public fun words(identifier: String): List<String> {
            val words = ArrayList<String>()
            val word = StringBuilder()
            var previous = ' '

            fun end() {
                if (word.isNotEmpty()) {
                    words.add(word.toString().lowercase())
                    word.setLength(0)
                }
            }
            for (char in identifier) {
                when {
                    char.isLetter() -> {
                        if (previous.isDigit() || (char.isUpperCase() && previous.isLowerCase())) end()
                        word.append(char)
                    }

                    char.isDigit() -> {
                        if (previous.isLetter()) end()
                        word.append(char)
                    }

                    else -> {
                        end()
                    }
                }
                previous = char
            }
            end()
            return words
        }
    }
}

/**
 * Turns what the tree walk read into what goes into an event. This is where text and input
 * values are masked and image addresses are changed, so nothing unmasked gets past it. Runs on
 * the background thread, which is also where the app's functions are called.
 */
internal class Masker(
    private val options: RecordOptions,
    private val report: (Throwable) -> Unit,
) {
    private val patterns = options.maskTextPatterns

    /** Gives the copy of what a guest shows, for the wireframe of the view that shows it. */
    var guestTree: ((guest: Any) -> GuestTree)? = null

    fun node(wireframe: Wireframe): Node {
        var type = wireframe.type
        val props = LinkedHashMap<String, Any?>()
        if (type != Wireframe.TYPE_ROOT) {
            props["x"] = wireframe.x
            props["y"] = wireframe.y
        }
        props["width"] = wireframe.width
        props["height"] = wireframe.height
        wireframe.identifier?.let { props["identifier"] = it }
        wireframe.style?.takeIf { it.isNotEmpty() }?.let { props["style"] = it }

        val text = wireframe.text
        val value = wireframe.value
        val src = wireframe.src
        if (type == Wireframe.TYPE_TEXT && text != null) {
            val masked =
                wireframe.mask == Wireframe.MASK_ALWAYS ||
                    // A text the device cut short is matched in full: a value must not get past a
                    // pattern because its end was not on the screen.
                    (wireframe.mask == Wireframe.MASK_DEFAULT && patterns.any { it.containsMatchIn(wireframe.wholeText ?: text) })
            val glyphs = wireframe.glyphs
            if (!masked && glyphs != null) {
                // The letters of an icon font are a drawing of their outlines, where the text is
                // not masked: the replay has no such font (feature spec 007, rule 44).
                props["x"] = PathData.round2(wireframe.x + glyphs.left)
                props["y"] = PathData.round2(wireframe.y + glyphs.top)
                props["width"] = glyphs.width
                props["height"] = glyphs.height
                // Of the text's style only what any wireframe has is kept.
                props.remove("style")
                wireframe.style?.get("opacity")?.let { props["style"] = mapOf("opacity" to it) }
                props["vector"] = glyphs.vector
                // What the view says beside its text, such as that it is disabled.
                wireframe.props?.let { props.putAll(it) }
                return Node(wireframe.id, Wireframe.TYPE_IMAGE, props, emptyList(), wireframe.ignored, wireframe.focused)
            }
            val shown = if (masked) maskText(text, wireframe) else text
            props["text"] = shown
            if (masked) props["masked"] = true
            // Offsets into the text only mean something while the masked text has the same length.
            if (shown.length == text.length) {
                // An empty list is written too: it says the text was on one line.
                wireframe.lineBreaks?.let { props["lineBreaks"] = it }
                wireframe.spans?.takeIf { it.isNotEmpty() }?.let { props["spans"] = it }
                // Each inline box stands on a U+FFFC character, which the built-in mask leaves in place.
                wireframe.inline
                    ?.takeIf { boxes -> boxes.isNotEmpty() && boxes.all { shown.getOrNull(it.offset) == InlineText.OBJECT } }
                    ?.let { boxes ->
                        props["inline"] =
                            boxes.map { box ->
                                val map = linkedMapOf<String, Any?>("offset" to box.offset, "width" to box.width, "height" to box.height)
                                box.verticalAlign?.let { map["verticalAlign"] = it }
                                if (box.children.isNotEmpty()) map["children"] = box.children.map { node(it).toMap() }
                                map
                            }
                    }
            }
        } else if (type == Wireframe.TYPE_INPUT) {
            wireframe.props?.get("inputType")?.let { props["inputType"] = it }
            val masked = wireframe.mask != Wireframe.MASK_NEVER
            props["value"] = if (masked) maskInput(value.orEmpty(), wireframe) else value.orEmpty()
            if (masked) props["masked"] = true
        } else if (type == Wireframe.TYPE_IMAGE && src != null) {
            val transform = options.transformImageUrlFn
            val url =
                if (transform == null) {
                    src
                } else {
                    try {
                        transform(src, info(wireframe, ViewKind.Image))
                    } catch (error: Throwable) {
                        report(error)
                        null
                    }
                }
            if (url != null) {
                props["src"] = url
            } else {
                // The function kept the address back: a placeholder, and nothing about the image.
                type = Wireframe.TYPE_PLACEHOLDER
                props["label"] = "image"
            }
        }
        wireframe.props?.let { extra ->
            for ((key, item) in extra) {
                if (key == "inputType") continue
                if (type == Wireframe.TYPE_PLACEHOLDER && key == "fit") continue
                props[key] = item
            }
        }
        val children = wireframe.children?.map { node(it) } ?: emptyList()
        val node = Node(wireframe.id, type, props, children, wireframe.ignored, wireframe.focused)
        wireframe.guest?.let { node.guest = guestTree?.invoke(it) }
        wireframe.natives?.let { natives -> node.natives = natives.map { NativeNode(it.anchor, node(it.wireframe)) } }
        return node
    }

    private fun maskText(
        text: String,
        wireframe: Wireframe,
    ): String {
        val custom = if (wireframe.typed) null else options.maskTextFn
        if (custom != null) {
            try {
                return custom(text, info(wireframe, ViewKind.Text))
            } catch (error: Throwable) {
                // The app's function failed. The text must still not get out unmasked.
                report(error)
            }
        }
        val out = StringBuilder(text.length)
        for (char in text) out.append(if (char.isWhitespace() || char == InlineText.OBJECT) char else '*')
        return out.toString()
    }

    private fun maskInput(
        value: String,
        wireframe: Wireframe,
    ): String {
        val custom = options.maskInputFn
        if (custom != null) {
            try {
                return custom(value, info(wireframe, ViewKind.Input))
            } catch (error: Throwable) {
                report(error)
            }
        }
        return "*".repeat(value.length)
    }

    private fun info(
        wireframe: Wireframe,
        kind: ViewKind,
    ) = ViewInfo(
        kind = kind,
        inputKind = if (kind == ViewKind.Input && !wireframe.password) wireframe.inputKind else null,
        isPassword = wireframe.password,
        identifier = wireframe.identifier ?: wireframe.ownerIdentifier,
    )
}
