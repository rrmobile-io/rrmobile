package io.rrmobile.reactnative.record

import io.rrmobile.android.InputKind
import io.rrmobile.android.InputSampling
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.RecordPlugin
import io.rrmobile.android.Sampling
import io.rrmobile.android.TouchInteraction
import org.json.JSONArray
import org.json.JSONObject

/**
 * Reads the record options as JavaScript writes them (src/options.ts) into the Android SDK's
 * [RecordOptions]. The uploader's module reads its `record` options with it too.
 *
 * A missing key is the SDK's default. A value of the wrong type is reported and left out, and a
 * pattern Android cannot read is reported and matches everything (specs/platforms/react-native.md,
 * "Options in TypeScript", rules 1 and 3). JavaScript has checked the types already; this checks
 * them again, so that nothing it sends can throw here.
 */
object RecordOptionsReader {
    /**
     * The options in [json] for the recording [recording]. Each problem is passed to [report], and
     * so is each error the SDK reports through `errorHandler` later.
     */
    fun read(
        json: JSONObject,
        recording: Int,
        report: (message: String) -> Unit,
    ): RecordOptions {
        val reader = Reader(json, report)
        val defaults = RecordOptions()
        return RecordOptions {
            plugins = plugins(json, recording, report)
            errorHandler = { error -> report(message(error)) }
            checkoutEveryNth = reader.number("checkoutEveryNth")?.toInt()
            checkoutEveryNms = reader.number("checkoutEveryNms")?.toLong()
            maskAllInputs = reader.boolean("maskAllInputs") ?: defaults.maskAllInputs
            maskInputOptions = inputKinds(reader.obj("maskInputOptions"), report)
            maskTextKeywords = reader.strings("maskTextKeywords") ?: defaults.maskTextKeywords
            maskTextPatterns = reader.array("maskTextPatterns")?.let { patterns("maskTextPatterns", it, report) }
                ?: defaults.maskTextPatterns
            blockSelector = reader.array("blockSelector")?.let { matchers("blockSelector", it, report) } ?: emptyList()
            ignoreSelector = reader.array("ignoreSelector")?.let { matchers("ignoreSelector", it, report) } ?: emptyList()
            maskTextSelector = reader.array("maskTextSelector")?.let { matchers("maskTextSelector", it, report) }
                ?: emptyList()
            includePii = reader.boolean("includePii") ?: defaults.includePii
            sampling = reader.obj("sampling")?.let { sampling(it, report) } ?: defaults.sampling
            inlineIconSize = reader.number("inlineIconSize")?.toInt() ?: defaults.inlineIconSize
            maxInlineIconLength = reader.number("maxInlineIconLength")?.toInt() ?: defaults.maxInlineIconLength
            maxDrawingLength = reader.number("maxDrawingLength")?.toInt() ?: defaults.maxDrawingLength
            transformImageUrlFn =
                reader.strings("imageUrlParamsToRemove")?.takeIf { it.isNotEmpty() }?.let { names ->
                    { url, _ -> ImageUrls.removeParams(url, names) }
                }
        }
    }

    /** The message JavaScript's errorHandler receives for [error]. */
    fun message(error: Throwable): String = error.message ?: error.javaClass.simpleName

    /**
     * A JavaScript RegExp as Android compiles it: its source with the flags i, m and s. JavaScript
     * has dropped the others. One that Android cannot read cannot say what is safe to record: one
     * that matches everything takes its place. The report names [option] and never quotes the
     * pattern, which can come from an app's settings and says what the app looks for.
     */
    fun regex(
        json: JSONObject,
        option: String,
        report: (String) -> Unit,
    ): Regex? {
        val source = json.opt("pattern") as? String
        if (source == null) {
            report("An entry of $option has no pattern, and is left out.")
            return null
        }
        val flags = json.opt("flags") as? String ?: ""
        val options =
            buildSet {
                if ('i' in flags) add(RegexOption.IGNORE_CASE)
                if ('m' in flags) add(RegexOption.MULTILINE)
                if ('s' in flags) add(RegexOption.DOT_MATCHES_ALL)
            }
        return try {
            Regex(source, options)
        } catch (_: Throwable) {
            report("$option is not a pattern that can be read on Android, and matches everything.")
            Regex("[\\s\\S]*")
        }
    }

    private fun plugins(
        json: JSONObject,
        recording: Int,
        report: (String) -> Unit,
    ): List<RecordPlugin> {
        val list = Reader(json, report).array("plugins") ?: return emptyList()
        return (0 until list.length()).mapNotNull { index ->
            val entry = list.opt(index) as? JSONObject
            val name = entry?.opt("name") as? String
            if (entry == null || name == null) {
                report("Plugin $index has no name, and is left out.")
                null
            } else {
                RecordPlugins.plugin(recording, index, name, JsonValues.from(entry.opt("options")))
            }
        }
    }

    private fun inputKinds(
        json: JSONObject?,
        report: (String) -> Unit,
    ): Map<InputKind, Boolean> {
        if (json == null) return emptyMap()
        val out = LinkedHashMap<InputKind, Boolean>()
        for (key in json.keys()) {
            val kind = InputKind.entries.firstOrNull { it.key == key }
            val on = json.opt(key) as? Boolean
            when {
                kind == null -> report("maskInputOptions has no input kind $key.")
                on == null -> report("maskInputOptions.$key must be a boolean.")
                else -> out[kind] = on
            }
        }
        return out
    }

    private fun patterns(
        option: String,
        list: JSONArray,
        report: (String) -> Unit,
    ): List<Regex> =
        (0 until list.length()).mapNotNull { index ->
            val entry = list.opt(index) as? JSONObject
            if (entry == null) {
                report("An entry of $option is not a RegExp, and is left out.")
                null
            } else {
                regex(entry, "$option[$index]", report)
            }
        }

    /** Selectors: `{exact}` is a [String] the identifier must equal, `{pattern, flags}` a [Regex]. */
    private fun matchers(
        option: String,
        list: JSONArray,
        report: (String) -> Unit,
    ): List<Any> =
        (0 until list.length()).mapNotNull { index ->
            val entry = list.opt(index) as? JSONObject
            val exact = entry?.opt("exact") as? String
            when {
                exact != null -> {
                    exact
                }

                entry != null && entry.has("pattern") -> {
                    regex(entry, "$option[$index]", report)
                }

                else -> {
                    report("An entry of $option is neither a string nor a RegExp, and is left out.")
                    null
                }
            }
        }

    private fun sampling(
        json: JSONObject,
        report: (String) -> Unit,
    ): Sampling {
        val reader = Reader(json, report, prefix = "sampling.")
        val defaults = Sampling()
        val touchMove: Long? =
            when (reader.value("touchMove")) {
                null -> defaults.touchMove
                false -> null
                else -> reader.number("touchMove")?.toLong() ?: defaults.touchMove
            }
        val input =
            when (val value = reader.value("input")) {
                null -> {
                    defaults.input
                }

                "all" -> {
                    InputSampling.All
                }

                "last" -> {
                    InputSampling.Last
                }

                else -> {
                    report("sampling.input must be 'all' or 'last', not $value; its default is used.")
                    defaults.input
                }
            }
        var touchInteraction = defaults.touchInteraction
        val touchInteractions = LinkedHashMap<TouchInteraction, Boolean>()
        when (val value = reader.value("touchInteraction")) {
            null -> {}

            is Boolean -> {
                touchInteraction = value
            }

            is JSONObject -> {
                for (key in value.keys()) {
                    val interaction = TouchInteraction.entries.firstOrNull { it.name == key }
                    val on = value.opt(key) as? Boolean
                    when {
                        interaction == null -> report("sampling.touchInteraction has no interaction $key.")
                        on == null -> report("sampling.touchInteraction.$key must be a boolean.")
                        else -> touchInteractions[interaction] = on
                    }
                }
            }

            else -> {
                report("sampling.touchInteraction must be a boolean or an object; its default is used.")
            }
        }
        return Sampling {
            this.touchMove = touchMove
            touchMoveCallback = reader.number("touchMoveCallback")?.toLong() ?: defaults.touchMoveCallback
            this.touchInteraction = touchInteraction
            this.touchInteractions = touchInteractions
            scroll = reader.number("scroll")?.toLong() ?: defaults.scroll
            this.input = input
            mutation = reader.number("mutation")?.toLong() ?: defaults.mutation
        }
    }

    /** Reads one key of [json] at a time. A value of the wrong type is reported, and read as missing. */
    private class Reader(
        val json: JSONObject,
        val report: (String) -> Unit,
        val prefix: String = "",
    ) {
        /** The value of [key], or null when it is missing or JSON's null. */
        fun value(key: String): Any? = json.opt(key).takeUnless { it == JSONObject.NULL }

        private fun wrong(
            key: String,
            expected: String,
        ) = report("The option $prefix$key must be $expected; its default is used.")

        fun number(key: String): Double? {
            val value = value(key) ?: return null
            val number = (value as? Number)?.toDouble()
            if (number == null || number.isNaN() || number.isInfinite()) {
                wrong(key, "a number")
                return null
            }
            return number
        }

        fun boolean(key: String): Boolean? {
            val value = value(key) ?: return null
            return value as? Boolean ?: run {
                wrong(key, "a boolean")
                null
            }
        }

        fun obj(key: String): JSONObject? {
            val value = value(key) ?: return null
            return value as? JSONObject ?: run {
                wrong(key, "an object")
                null
            }
        }

        fun array(key: String): JSONArray? {
            val value = value(key) ?: return null
            return value as? JSONArray ?: run {
                wrong(key, "an array")
                null
            }
        }

        fun strings(key: String): List<String>? {
            val list = array(key) ?: return null
            val strings = (0 until list.length()).map { list.opt(it) }
            if (strings.any { it !is String }) {
                wrong(key, "an array of strings")
                return null
            }
            return strings.map { it as String }
        }
    }
}
