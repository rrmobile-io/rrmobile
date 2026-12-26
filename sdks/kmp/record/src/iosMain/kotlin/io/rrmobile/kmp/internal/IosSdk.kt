package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.WebViewOptions
import io.rrmobile.kmp.face.RRMobileRecordFaceProtocol
import kotlinx.cinterop.BetaInteropApi
import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSClassFromString
import platform.Foundation.NSLog
import platform.Foundation.NSNull
import platform.darwin.NSObjectMeta
import kotlin.concurrent.AtomicInt

/**
 * How this SDK reaches the iOS SDK, which records on iOS (feature spec 014, rules 12 to 16, 48 and
 * 49). The library holds no code of the iOS SDK and names no symbol of it: it finds the classes
 * of that SDK's Objective-C face by name when the app runs, and uses them through the
 * description it was compiled against. Options and events cross as maps, lists, strings and
 * numbers.
 */
@RRMobileInternalApi
@OptIn(ExperimentalForeignApi::class, BetaInteropApi::class)
public object IosSdk {
    /** The number of the face this SDK was written for (rule 16). */
    public const val FACE: Long = 1

    public const val MISSING: String =
        "rrmobile found no iOS SDK in this app. Add the rrmobile Swift package to the app in Xcode. Nothing was started."

    private val recorderFace: RRMobileRecordFaceProtocol? by lazy { make("RRMobileRecordFaceImpl") as? RRMobileRecordFaceProtocol }
    private val logged = AtomicInt(0)

    /** One object of the class with this Objective-C name, or null in an app that has no such class. */
    public fun make(className: String): Any? = (NSClassFromString(className) as? NSObjectMeta)?.new()

    /** The recorder's face, for a call that starts nothing: null when the app has no iOS SDK this SDK works with. */
    public val recorder: RRMobileRecordFaceProtocol? get() = recorderFace?.takeIf { it.face == FACE }

    /** The recorder's face for a call that starts something. Says why to [errorHandler] when there is none. */
    public fun recorderOrReport(errorHandler: ((Throwable) -> Unit)?): RRMobileRecordFaceProtocol? {
        val face = recorderFace
        val problem = problem(face != null, face?.face, face?.version) ?: return face
        reportProblem(errorHandler, problem)
        return null
    }

    /**
     * Main thread. A guest joins the iOS SDK's recorder (specs/platforms/ios.md, "A guest"): the
     * iOS SDK records the touches on its view itself, and its placeholder is labelled `compose`.
     * [recordingChanged] is called on the main thread with the options of a recording that
     * started, or null when it stopped, and [treeWanted] on any thread. Null in an app that has
     * no iOS SDK this SDK works with.
     */
    public fun join(
        recordingChanged: (Map<String, Any?>?) -> Unit,
        treeWanted: () -> Unit,
    ): IosGuest? {
        val face = recorder ?: return null
        val joined =
            face.join(
                mapOf("label" to GuestSession.TOOLKIT, "hostRecordsTouches" to true),
                recordingChanged = { options -> recordingChanged(IosGuest.options(options)) },
                treeWanted = treeWanted,
            )
        if (idBase == 0L) idBase = joined.idBase
        return IosGuest(joined)
    }

    /**
     * Added to every wireframe ID this SDK makes on iOS, so its IDs never meet the iOS SDK's: the
     * range of the first guest that joined. Every guest of this SDK's numbers its wireframes from
     * one source, so the one range serves them all. Main thread.
     */
    public var idBase: Long = 0
        private set

    /** Why a face cannot be used, or null when it can: the app has none (rule 49), or it has another number (rule 16). */
    public fun problem(
        found: Boolean,
        face: Long?,
        version: String?,
    ): String? =
        when {
            !found -> {
                MISSING
            }

            face != FACE -> {
                "The rrmobile iOS SDK in this app, version $version, is not one this SDK works with: " +
                    "its face is number $face, and this SDK uses number $FACE. Nothing was started."
            }

            else -> {
                null
            }
        }

    /**
     * Reports that the iOS SDK cannot be used, with one of this SDK's own texts. The first one of
     * a process is also written to the log, since an app can have no `errorHandler` (rule 49).
     */
    public fun reportProblem(
        errorHandler: ((Throwable) -> Unit)?,
        problem: String,
    ) {
        if (logged.compareAndSet(0, 1)) log("rrmobile: $problem")
        report(errorHandler, IllegalStateException(problem))
    }

    /** Tells [errorHandler], which must not stop the app. Nothing of an app's own error is written to the log. */
    public fun report(
        errorHandler: ((Throwable) -> Unit)?,
        error: Throwable,
    ) {
        try {
            errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }

    /** Writes one line to the system's log. The text is the format itself, so a `%` in it is doubled. */
    public fun log(message: String) {
        NSLog(message.replace("%", "%%"))
    }

    /** What the iOS SDK reports, as text, for a Kotlin `errorHandler`. */
    public fun errors(errorHandler: ((Throwable) -> Unit)?): ((String?) -> Unit)? {
        if (errorHandler == null) return null
        return { message ->
            try {
                errorHandler(RuntimeException(message ?: "rrmobile: the iOS SDK reported an error"))
            } catch (_: Throwable) {
            }
        }
    }

    /**
     * The options that are data, by their names (rule 32). The options that are Kotlin functions
     * stay in Kotlin: they are for what this SDK reads, and never for native content (rule 31).
     * `appVersion` and `appBuild` are said when the recording starts (rule 42).
     */
    public fun options(options: RecordOptions): Map<Any?, Any?> =
        buildMap {
            options.checkoutEveryNth?.let { put("checkoutEveryNth", it) }
            options.checkoutEveryNms?.let { put("checkoutEveryNms", it) }
            put("maskAllInputs", options.maskAllInputs)
            put("maskInputOptions", options.maskInputOptions.entries.associate { (kind, masked) -> kind.key to masked })
            put("maskTextKeywords", options.maskTextKeywords)
            put("maskTextPatterns", options.maskTextPatterns.map(::pattern))
            put("blockSelector", selector(options.blockSelector))
            put("ignoreSelector", selector(options.ignoreSelector))
            put("maskTextSelector", selector(options.maskTextSelector))
            put("includePii", options.includePii)
            put("inlineIconSize", options.inlineIconSize)
            put("maxInlineIconLength", options.maxInlineIconLength)
            put("maxDrawingLength", options.maxDrawingLength)
            put("sampling", sampling(options.sampling))
        }

    private fun sampling(sampling: Sampling): Map<Any?, Any?> =
        mapOf(
            // No value records no movement. It crosses as Objective-C's null.
            "touchMove" to sampling.touchMove,
            "touchMoveCallback" to sampling.touchMoveCallback,
            "touchInteraction" to sampling.touchInteraction,
            "touchInteractions" to sampling.touchInteractions.entries.associate { (kind, on) -> kind.name to on },
            "scroll" to sampling.scroll,
            "input" to if (sampling.input == InputSampling.Last) "last" else "all",
            "mutation" to sampling.mutation,
        )

    /** A pattern as its text and its options: `i` ignores case, `m` matches `^` and `$` at each line. */
    private fun pattern(regex: Regex): Map<Any?, Any?> =
        mapOf(
            "pattern" to regex.pattern,
            "flags" to
                buildString {
                    if (RegexOption.IGNORE_CASE in regex.options) append('i')
                    if (RegexOption.MULTILINE in regex.options) append('m')
                },
        )

    /** Each entry of a selector is a `String`, matched whole, or a `Regex`. Anything else is left out. */
    private fun selector(entries: List<Any>): List<Any> =
        entries.mapNotNull { entry ->
            when (entry) {
                is String -> entry
                is Regex -> pattern(entry)
                else -> null
            }
        }

    public fun webView(options: WebViewOptions): Map<Any?, Any?> =
        buildMap {
            put("allowedOrigins", options.allowedOrigins.toList())
            options.scriptUrl?.let { put("scriptUrl", it) }
            options.scriptIntegrity?.let { put("scriptIntegrity", it) }
            put("keepDataUrls", options.keepDataUrls)
        }

    /** The name the face has for an annotation, and its text. */
    public fun annotation(annotation: Annotation): Pair<String, String?> =
        when (annotation) {
            is Annotation.Caption -> "caption" to annotation.text
            is Annotation.TimelineMarker -> "timelineMarker" to annotation.text
        }

    /**
     * A payload as what can cross: strings, booleans, numbers, lists and maps with strings as
     * keys. Anything else crosses as its text, as the JSON of the other targets has it.
     */
    public fun outgoing(value: Any?): Any? =
        when (value) {
            null, is String, is Boolean, is Int, is Long, is Double -> value

            // A small whole number has the type of Objective-C's BOOL, and would arrive as a boolean.
            is Byte, is Short -> (value as Number).toInt()

            is Number -> value.toDouble()

            is Map<*, *> -> value.entries.associate { (key, item) -> key.toString() to outgoing(item) }

            is Iterable<*> -> value.map(::outgoing)

            is Array<*> -> value.map(::outgoing)

            else -> value.toString()
        }

    /**
     * The event processors of Kotlin's plugins as the one function the face takes (rule 34;
     * specs/api/plugins.md, "Event processor"). Null when no plugin has one: no event then crosses
     * for them. The iOS SDK calls it on its own queue with each event, already masked, before
     * `emit`. It answers null for an event that no processor changed, which then does not cross
     * back. A processor that fails is reported and skipped for that event.
     */
    public fun processor(options: RecordOptions): ((Map<Any?, *>?) -> Map<Any?, *>?)? {
        // A plugin that took a name of the recorder's own is left out: it is reported where the observers start.
        val processors = Plugins.named(options.plugins).mapNotNull { it.eventProcessor }
        if (processors.isEmpty()) return null
        return process@{ crossed ->
            val given =
                try {
                    event(crossed ?: return@process null)
                } catch (_: Throwable) {
                    return@process null
                }
            var current = given
            for (processor in processors) {
                try {
                    current = processor(current)
                } catch (error: Throwable) {
                    report(options.errorHandler, error)
                }
            }
            if (current ===
                given
            ) {
                null
            } else {
                mapOf("type" to current.type, "data" to outgoing(current.data), "timestamp" to current.timestamp)
            }
        }
    }

    /** An event the iOS SDK made, which crossed as one map (rule 35). */
    public fun event(map: Map<Any?, *>): Event {
        @Suppress("UNCHECKED_CAST")
        val data = incoming(map["data"]) as? Map<String, Any?> ?: emptyMap()
        return Event((map["type"] as Number).toInt(), data, (map["timestamp"] as Number).toLong())
    }

    /** What crossed from Objective-C as Kotlin's own maps and lists, with `null` where it had its null object. */
    public fun incoming(value: Any?): Any? =
        when (value) {
            null, is NSNull -> {
                null
            }

            is Map<*, *> -> {
                LinkedHashMap<String, Any?>(value.size).also { out ->
                    for ((key, item) in value) out[key.toString()] = incoming(item)
                }
            }

            is List<*> -> {
                value.map(::incoming)
            }

            else -> {
                value
            }
        }
}
