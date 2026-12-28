package io.rrmobile.flutter.upload

import io.rrmobile.android.InputKind
import io.rrmobile.android.InputSampling
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.Sampling
import io.rrmobile.android.TouchInteraction
import io.rrmobile.android.upload.AllowedRedirects
import io.rrmobile.android.upload.UploadOptions

/**
 * The options Dart gave, as the Android SDK's. Only what is data crosses: the options that are
 * Dart functions stay in Dart, and are called for what Flutter shows (feature spec 012, rules 28
 * and 29).
 */
internal object Options {
    fun uploader(
        map: Map<*, *>,
        record: RecordOptions,
    ): UploadOptions {
        val standard = UploadOptions(serverUrl = "", publicApiKey = "")
        return UploadOptions(
            serverUrl = map["serverUrl"] as? String ?: "",
            publicApiKey = map["publicApiKey"] as? String ?: "",
        ) {
            meta = meta(map["meta"])
            sessionTimeout = (map["sessionTimeout"] as? Number)?.toLong() ?: standard.sessionTimeout
            maxQueueBytes = (map["maxQueueBytes"] as? Number)?.toLong() ?: standard.maxQueueBytes
            sendInterval = (map["sendInterval"] as? Number)?.toLong() ?: standard.sendInterval
            maxRetryInterval = (map["maxRetryInterval"] as? Number)?.toLong() ?: standard.maxRetryInterval
            requestTimeout = (map["requestTimeout"] as? Number)?.toLong() ?: standard.requestTimeout
            maxRequestBytes = (map["maxRequestBytes"] as? Number)?.toLong() ?: standard.maxRequestBytes
            maxSocketMessageBytes = (map["maxSocketMessageBytes"] as? Number)?.toLong() ?: standard.maxSocketMessageBytes
            compressRequests = map["compressRequests"] == true
            this.record = record
            allowedRedirects =
                when (map["allowedRedirects"]) {
                    "sameHost" -> AllowedRedirects.SAME_HOST
                    "none" -> AllowedRedirects.NONE
                    else -> AllowedRedirects.ANY
                }
        }
    }

    /** Metadata: strings, numbers and booleans by name. Anything else is left out. */
    fun meta(value: Any?): Map<String, Any> {
        val out = LinkedHashMap<String, Any>()
        (value as? Map<*, *>)?.forEach { (key, item) ->
            if (key is String && (item is String || item is Number || item is Boolean)) out[key] = item
        }
        return out
    }

    fun record(
        map: Map<*, *>,
        report: (Throwable) -> Unit,
    ): RecordOptions {
        val standard = RecordOptions()

        // An expression that Android cannot read cannot say what is safe to record: for native content one that
        // matches everything takes its place (rule 29). The report never quotes it: it can come from an app's
        // settings, and says what the app looks for.
        fun expression(
            value: Any?,
            option: String,
        ): Regex? {
            val source = value as? Map<*, *> ?: return null
            val pattern = source["pattern"] as? String ?: return null
            val options = HashSet<RegexOption>()
            if (source["caseSensitive"] == false) options.add(RegexOption.IGNORE_CASE)
            if (source["multiLine"] == true) options.add(RegexOption.MULTILINE)
            if (source["dotAll"] == true) options.add(RegexOption.DOT_MATCHES_ALL)
            return try {
                Regex(pattern, options)
            } catch (_: Exception) {
                report(
                    IllegalArgumentException(
                        "$option is not a pattern that can be read on Android, and matches everything in native content.",
                    ),
                )
                Regex("[\\s\\S]*")
            }
        }

        fun expressions(option: String): List<Regex>? =
            (map[option] as? List<*>)?.mapIndexedNotNull { index, value -> expression(value, "$option[$index]") }

        fun selectors(option: String): List<Any> =
            (map[option] as? List<*>)?.mapIndexedNotNull { index, value -> value as? String ?: expression(value, "$option[$index]") }
                ?: emptyList()

        val sampling = map["sampling"] as? Map<*, *>
        val standardSampling = standard.sampling

        fun time(
            key: String,
            otherwise: Long,
        ): Long = (sampling?.get(key) as? Number)?.toLong() ?: otherwise
        return RecordOptions {
            errorHandler = report
            checkoutEveryNth = (map["checkoutEveryNth"] as? Number)?.toInt()
            checkoutEveryNms = (map["checkoutEveryNms"] as? Number)?.toLong()
            maskAllInputs = map["maskAllInputs"] != false
            maskInputOptions = (map["maskInputOptions"] as? Map<*, *>)?.let { kinds ->
                InputKind.values().filter { kinds[it.key] is Boolean }.associateWith { kinds[it.key] == true }
            } ?: emptyMap()
            maskTextKeywords = (map["maskTextKeywords"] as? List<*>)?.filterIsInstance<String>() ?: standard.maskTextKeywords
            maskTextPatterns = expressions("maskTextPatterns") ?: standard.maskTextPatterns
            blockSelector = selectors("blockSelector")
            ignoreSelector = selectors("ignoreSelector")
            maskTextSelector = selectors("maskTextSelector")
            includePii = map["includePii"] == true
            this.sampling =
                if (sampling == null) {
                    standardSampling
                } else {
                    Sampling {
                        touchMove = (sampling["touchMove"] as? Number)?.toLong()
                        touchMoveCallback = time("touchMoveCallback", standardSampling.touchMoveCallback)
                        touchInteraction = sampling["touchInteraction"] != false
                        touchInteractions = (sampling["touchInteractions"] as? Map<*, *>)?.let { single ->
                            TouchInteraction.values().filter { single[it.number] is Boolean }.associateWith { single[it.number] == true }
                        } ?: emptyMap()
                        scroll = time("scroll", standardSampling.scroll)
                        input = if (sampling["input"] == "last") InputSampling.Last else InputSampling.All
                        mutation = time("mutation", standardSampling.mutation)
                    }
                }
            inlineIconSize = (map["inlineIconSize"] as? Number)?.toInt() ?: standard.inlineIconSize
            maxInlineIconLength = (map["maxInlineIconLength"] as? Number)?.toInt() ?: standard.maxInlineIconLength
            maxDrawingLength = (map["maxDrawingLength"] as? Number)?.toInt() ?: standard.maxDrawingLength
        }
    }
}
