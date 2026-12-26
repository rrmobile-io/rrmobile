package io.rrmobile.kmp.internal

import io.rrmobile.kmp.AttachOptions
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.TouchInteraction

/** The options of a recording that Swift started, as the iOS SDK hands them to a guest (rule 33). */
@RRMobileInternalApi
public object GuestOptions {
    /**
     * The options that are data, from [map], with the Kotlin code of [functions]. A pattern that
     * Kotlin's `Regex` does not take cannot say what is safe to record: in its place stands one
     * that matches everything, so a mask pattern masks every text and a selector takes every node
     * that has an identifier (rule 33). It is reported to `errorHandler` and written to the log.
     * Its text is not written out: it can say what an app looks for.
     */
    public fun from(
        map: Map<String, Any?>,
        functions: AttachOptions,
    ): RecordOptions {
        val defaults = RecordOptions()
        val report = functions.errorHandler
        return RecordOptions {
            plugins = functions.plugins
            errorHandler = report
            maskAllInputs = bool(map["maskAllInputs"]) ?: defaults.maskAllInputs
            maskInputOptions = (map["maskInputOptions"] as? Map<*, *>)
                ?.entries
                ?.mapNotNull { (key, value) ->
                    val kind = InputKind.entries.firstOrNull { it.key == key } ?: return@mapNotNull null
                    kind to (bool(value) ?: return@mapNotNull null)
                }?.toMap() ?: defaults.maskInputOptions
            maskInputFn = functions.maskInputFn
            maskTextFn = functions.maskTextFn
            maskTextKeywords = (map["maskTextKeywords"] as? List<*>)?.filterIsInstance<String>() ?: defaults.maskTextKeywords
            maskTextPatterns = (map["maskTextPatterns"] as? List<*>)?.mapIndexedNotNull { index, pattern ->
                regex(
                    pattern,
                    (map["maskTextPatternFlags"] as? List<*>)?.getOrNull(index),
                    "maskTextPatterns[$index]",
                    "masks every text",
                    report,
                )
            } ?: defaults.maskTextPatterns
            blockSelector = selector(map["blockSelector"], "blockSelector", report)
            ignoreSelector = selector(map["ignoreSelector"], "ignoreSelector", report)
            maskTextSelector = selector(map["maskTextSelector"], "maskTextSelector", report)
            transformImageUrlFn = functions.transformImageUrlFn
            includePii = bool(map["includePii"]) ?: defaults.includePii
            sampling = sampling(map["sampling"] as? Map<*, *>)
            inlineIconSize = (map["inlineIconSize"] as? Number)?.toInt() ?: defaults.inlineIconSize
            maxInlineIconLength = (map["maxInlineIconLength"] as? Number)?.toInt() ?: defaults.maxInlineIconLength
            maxDrawingLength = (map["maxDrawingLength"] as? Number)?.toInt() ?: defaults.maxDrawingLength
        }
    }

    /**
     * The options a Compose screen is read with in the recording that runs, whose options that are
     * data are [map]. [own] is what Kotlin started a recording with, when it started one: it is
     * used only while it says the same as [map] about what is recorded and what is masked. A
     * recording that Swift started since, with other options, is read with its own (rule 54).
     */
    public fun reading(
        map: Map<String, Any?>,
        functions: AttachOptions,
        own: RecordOptions?,
    ): RecordOptions {
        val host = from(map, functions)
        return if (own != null && agree(own, host)) own else host
    }

    /**
     * True when [own] blocks, ignores and masks what [host] does. The iOS SDK may hold fewer
     * patterns than Kotlin gave, since it leaves out no pattern but may stand another in its
     * place: every pattern and selector of [host] must be one of [own], and the rest must be the same.
     */
    internal fun agree(
        own: RecordOptions,
        host: RecordOptions,
    ): Boolean =
        own.maskAllInputs == host.maskAllInputs &&
            InputKind.entries.all { (own.maskInputOptions[it] == true) == (host.maskInputOptions[it] == true) } &&
            own.maskTextKeywords == host.maskTextKeywords &&
            texts(own.maskTextPatterns).containsAll(texts(host.maskTextPatterns)) &&
            texts(own.blockSelector).containsAll(texts(host.blockSelector)) &&
            texts(own.ignoreSelector).containsAll(texts(host.ignoreSelector)) &&
            texts(own.maskTextSelector).containsAll(texts(host.maskTextSelector)) &&
            own.includePii == host.includePii &&
            own.maxDrawingLength == host.maxDrawingLength

    /** Each text or pattern as its text, with a mark for a pattern, so two lists can be compared. */
    private fun texts(list: List<Any>): List<String> =
        list.map { entry ->
            if (entry !is Regex) return@map "=$entry"
            val made = listOf(RegexOption.IGNORE_CASE to 'i', RegexOption.MULTILINE to 'm', RegexOption.DOT_MATCHES_ALL to 's')
            made.filter { it.first in entry.options }.map { it.second }.joinToString("") + "/" + entry.pattern
        }

    private fun sampling(map: Map<*, *>?): Sampling {
        val defaults = Sampling()
        if (map == null) return defaults
        return Sampling {
            // The iOS SDK says its null for "no movement". A missing key keeps the default.
            touchMove = if ("touchMove" in map) (map["touchMove"] as? Number)?.toLong() else defaults.touchMove
            touchMoveCallback = (map["touchMoveCallback"] as? Number)?.toLong() ?: defaults.touchMoveCallback
            touchInteraction = bool(map["touchInteraction"]) ?: defaults.touchInteraction
            touchInteractions = (map["touchInteractions"] as? Map<*, *>)
                ?.entries
                ?.mapNotNull { (key, value) ->
                    val number = key.toString().toIntOrNull()
                    val kind = TouchInteraction.entries.firstOrNull { it.number == number } ?: return@mapNotNull null
                    kind to (bool(value) ?: return@mapNotNull null)
                }?.toMap() ?: defaults.touchInteractions
            scroll = (map["scroll"] as? Number)?.toLong() ?: defaults.scroll
            input = if (map["input"] == "last") InputSampling.Last else InputSampling.All
            mutation = (map["mutation"] as? Number)?.toLong() ?: defaults.mutation
        }
    }

    /** Each entry is a text, matched whole, or a map with the `pattern` of a regular expression. */
    private fun selector(
        value: Any?,
        option: String,
        report: ((Throwable) -> Unit)?,
    ): List<Any> =
        (value as? List<*>)?.mapIndexedNotNull { index, entry ->
            when (entry) {
                is String -> {
                    entry
                }

                is Map<*, *> -> {
                    regex(
                        entry["pattern"],
                        entry["flags"],
                        "$option[$index]",
                        "takes every node that has an identifier",
                        report,
                    )
                }

                else -> {
                    null
                }
            }
        } ?: emptyList()

    /**
     * [flags] says what the pattern was made with in Swift, so that it matches here as it does
     * there: `i` ignores case, `m` matches `^` and `$` at each line, `s` lets `.` match a line's end.
     */
    private fun regex(
        pattern: Any?,
        flags: Any?,
        option: String,
        effect: String,
        report: ((Throwable) -> Unit)?,
    ): Regex? {
        if (pattern !is String) return null
        return try {
            val options = HashSet<RegexOption>()
            val letters = flags as? String ?: ""
            if ('i' in letters) options.add(RegexOption.IGNORE_CASE)
            if ('m' in letters) options.add(RegexOption.MULTILINE)
            if ('s' in letters) options.add(RegexOption.DOT_MATCHES_ALL)
            Regex(pattern, options)
        } catch (_: Throwable) {
            val problem =
                "$option is a pattern that Kotlin's Regex does not take. " +
                    "For Compose screens it $effect, until the pattern is one Kotlin takes."
            IosSdk.log("rrmobile: $problem")
            IosSdk.report(report, IllegalArgumentException(problem))
            EVERYTHING
        }
    }

    /** Stands for a pattern that could not be made: it matches every text, the empty one too. */
    internal val EVERYTHING: Regex = Regex("")

    /** A boolean that crossed from Objective-C, which has it as a number. */
    private fun bool(value: Any?): Boolean? =
        when (value) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            else -> null
        }
}
