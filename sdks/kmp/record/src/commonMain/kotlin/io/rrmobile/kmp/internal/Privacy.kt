package io.rrmobile.kmp.internal

import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.ViewInfo
import io.rrmobile.kmp.ViewKind

/** A marker a developer put on a view (specs/api/privacy.md, "How a control is applied"). */
@RRMobileInternalApi
public enum class Marker { Block, Ignore, Mask, Unmask }

/** What the views around a view decided: the nearest mask or unmask, by marker, selector or the toolkit's own mark. */
@RRMobileInternalApi
public enum class Inherited { None, Mask, Unmask }

/**
 * The privacy rules of specs/api/privacy.md, for one recording's options. It holds no Compose:
 * a reader says what it found on a view, and this says what is recorded.
 */
@RRMobileInternalApi
public class Privacy(
    private val options: RecordOptions,
) {
    /** Reports a function of the app's that threw. The value is then masked with the built-in mask. */
    public var onError: (Throwable) -> Unit = {}

    public fun isBlocked(
        markers: Set<Marker>,
        identifier: String?,
    ): Boolean = Marker.Block in markers || matches(options.blockSelector, identifier)

    public fun isIgnored(
        markers: Set<Marker>,
        identifier: String?,
    ): Boolean = Marker.Ignore in markers || matches(options.ignoreSelector, identifier)

    /** What a view hands on to the views inside it. */
    public fun inherit(
        parent: Inherited,
        markers: Set<Marker>,
        identifier: String?,
        sensitive: Boolean,
    ): Inherited =
        when {
            Marker.Unmask in markers -> Inherited.Unmask
            Marker.Mask in markers -> Inherited.Mask
            sensitive || matches(options.maskTextSelector, identifier) -> Inherited.Mask
            else -> parent
        }

    /**
     * A text outside an input: the text to record, and whether it was masked. [whole] is the text
     * before the device cut it short, where it did: the patterns are matched against all of it.
     */
    public fun text(
        text: String,
        markers: Set<Marker>,
        identifier: String?,
        sensitive: Boolean,
        around: Inherited,
        whole: String = text,
    ): Pair<String, Boolean> {
        val mask =
            when (inherit(around, markers, identifier, sensitive)) {
                Inherited.Mask -> true
                Inherited.Unmask -> false
                Inherited.None -> keywordMatches(identifier) || patternMatches(whole)
            }
        if (!mask) return text to false
        val info = ViewInfo(ViewKind.Text, null, false, identifier)
        val custom = options.maskTextFn
        if (custom != null) {
            try {
                return custom(text, info) to true
            } catch (error: Throwable) {
                onError(error)
            }
        }
        return defaultTextMask(text) to true
    }

    /** The value of an input: the value to record, and whether it was masked. */
    public fun input(
        value: String,
        kind: InputKind,
        isPassword: Boolean,
        markers: Set<Marker>,
        identifier: String?,
        sensitive: Boolean,
        around: Inherited,
    ): Pair<String, Boolean> {
        val mask =
            when {
                // Only an unmask marker on the password input itself unmasks it.
                isPassword -> {
                    Marker.Unmask !in markers
                }

                else -> {
                    when (inherit(around, markers, identifier, sensitive)) {
                        Inherited.Mask -> true
                        Inherited.Unmask -> false
                        Inherited.None -> options.maskAllInputs || options.maskInputOptions[kind] == true
                    }
                }
            }
        if (!mask) return value to false
        val info = ViewInfo(ViewKind.Input, if (isPassword) null else kind, isPassword, identifier)
        val custom = options.maskInputFn
        if (custom != null) {
            try {
                return custom(value, info) to true
            } catch (error: Throwable) {
                onError(error)
            }
        }
        return "*".repeat(value.length) to true
    }

    /**
     * The address a network image is recorded with: what `transformImageUrlFn` returns for
     * [url], or [url] itself where there is no such function. `null` when the function kept the
     * address back, threw, or returned what is no `http` or `https` address: the image is then a
     * placeholder (specs/api/privacy.md, "Image URLs").
     */
    public fun imageUrl(
        url: String,
        identifier: String?,
    ): String? {
        val transform = options.transformImageUrlFn ?: return url
        val result =
            try {
                transform(url, ViewInfo(ViewKind.Image, null, false, identifier))
            } catch (error: Throwable) {
                onError(error)
                null
            }
        return result?.takeIf { isNetworkAddress(it) }
    }

    private fun matches(
        selector: List<Any>,
        identifier: String?,
    ): Boolean {
        if (identifier == null) return false
        for (matcher in selector) {
            when (matcher) {
                is String -> if (matcher == identifier) return true
                is Regex -> if (matcher.containsMatchIn(identifier)) return true
            }
        }
        return false
    }

    private fun keywordMatches(identifier: String?): Boolean {
        if (identifier == null || options.maskTextKeywords.isEmpty()) return false
        val keywords = options.maskTextKeywords.mapTo(HashSet()) { it.lowercase() }
        return words(identifier).any { it in keywords }
    }

    private fun patternMatches(text: String): Boolean =
        options.maskTextPatterns.any {
            try {
                it.containsMatchIn(text)
            } catch (error: Throwable) {
                // An expression that fails on a text cannot say the text is safe: the text is masked.
                onError(error)
                true
            }
        }

    @RRMobileInternalApi
    public companion object {
        /** True for an address that starts with `http://` or `https://` and has a host: the only kind an image is recorded with. */
        public fun isNetworkAddress(url: String): Boolean {
            val rest =
                when {
                    url.startsWith("https://", ignoreCase = true) -> url.substring(8)
                    url.startsWith("http://", ignoreCase = true) -> url.substring(7)
                    else -> return false
                }
            return rest.isNotEmpty() && rest[0] != '/' && rest[0] != '?' && rest[0] != '#' && !rest[0].isWhitespace()
        }

        /** `*` for every character that is not white space. The length stays, so offsets into the text still fit. */
        public fun defaultTextMask(text: String): String {
            val out = StringBuilder(text.length)
            for (char in text) out.append(if (char.isWhitespace() || char == '￼') char else '*')
            return out.toString()
        }

        /**
         * The words of an identifier, in lower case: a word is a run of letters or a run of
         * digits, and a capital letter after a small one starts a new word.
         */
        public fun words(identifier: String): List<String> {
            val words = ArrayList<String>()
            val word = StringBuilder()
            var previous = ' '

            fun end() {
                if (word.isNotEmpty()) words.add(word.toString().lowercase())
                word.clear()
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
