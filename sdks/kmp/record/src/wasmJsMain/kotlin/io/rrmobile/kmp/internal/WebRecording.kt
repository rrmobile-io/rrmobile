@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RRWebEvent
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.SlimDOMOptions
import io.rrmobile.kmp.WebOptions
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/** The name of the rrweb plugin that calls `WebOptions.eventProcessor`. A name of the recorder's own. */
private const val PROCESSOR_PLUGIN = "rrmobile/kotlin-event-processor@1"

/**
 * What the web target of the uploader needs of the recorder: rrweb's options, with the plugin,
 * for rrweb's browser client, which starts rrweb itself.
 */
@RRMobileInternalApi
public object WebRecording {
    private val attachmentState = MutableStateFlow<WebAttachment?>(null)

    /** What the app attached with, for the root composables, or null while it is not attached. */
    public val attachment: StateFlow<WebAttachment?> get() = attachmentState

    /** Whether `record`, `attach` or `start` was called and its handle was not. */
    public val isAttached: Boolean get() = attachmentState.value != null

    /** How rrweb was started in this page, as far as Kotlin knows. */
    internal var stopRrweb: JsAny? = null
    private var snapshotReported = false

    /** `record`, `attach` and `start` begin here. Compose's own HTML is blocked from this call on (feature spec 015, rule 56). */
    internal fun attach(options: RecordOptions): WebAttachment = WebAttachment(checkedOptions(options)).also { attachmentState.value = it }

    internal fun detach(attachment: WebAttachment) {
        if (attachmentState.value === attachment) attachmentState.value = null
        attachment.leave()
    }

    /**
     * rrweb's record options for the page: the ones of [options] that mean the same in rrweb,
     * those of [web], and the plugin that adds the Compose canvas. No `emit`.
     */
    public fun rrwebOptions(
        options: RecordOptions,
        web: WebOptions,
    ): JsAny {
        val out = jsObject()
        options.checkoutEveryNth?.let { jsSetNumber(out, "checkoutEveryNth", it.toDouble()) }
        options.checkoutEveryNms?.let { jsSetNumber(out, "checkoutEveryNms", it.toDouble()) }
        jsSetBoolean(out, "maskAllInputs", options.maskAllInputs)

        val inputs = LinkedHashMap<String, Boolean>()
        for ((kind, masked) in options.maskInputOptions) inputs[kind.key] = masked
        web.maskInputOptions?.let { inputs.putAll(it) }
        if (inputs.isNotEmpty()) jsSet(out, "maskInputOptions", flags(inputs))

        val sampling = jsObject()
        val move = options.sampling.touchMove
        if (move == null) jsSetBoolean(sampling, "mousemove", false) else jsSetNumber(sampling, "mousemove", move.toDouble())
        jsSetNumber(sampling, "mousemoveCallback", options.sampling.touchMoveCallback.toDouble())
        if (!options.sampling.touchInteraction) {
            jsSetBoolean(sampling, "mouseInteraction", false)
        } else if (options.sampling.touchInteractions.isNotEmpty()) {
            // rrweb names each kind as this SDK's enum does.
            jsSet(sampling, "mouseInteraction", flags(options.sampling.touchInteractions.mapKeys { it.key.name }))
        }
        jsSetNumber(sampling, "scroll", options.sampling.scroll.toDouble())
        jsSetString(sampling, "input", if (options.sampling.input == InputSampling.Last) "last" else "all")
        web.sampling?.media?.let { jsSetNumber(sampling, "media", it.toDouble()) }
        jsSet(out, "sampling", sampling)

        options.errorHandler?.let { handler ->
            jsSetListener(out, "errorHandler") { error ->
                try {
                    handler(IllegalStateException(jsMessage(error)))
                } catch (_: Throwable) {
                }
            }
        }

        web.blockClass?.let { jsSetString(out, "blockClass", it) }
        web.blockSelector?.let { jsSetString(out, "blockSelector", it) }
        web.ignoreClass?.let { jsSetString(out, "ignoreClass", it) }
        web.ignoreSelector?.let { jsSetString(out, "ignoreSelector", it) }
        web.maskTextClass?.let { jsSetString(out, "maskTextClass", it) }
        web.maskTextSelector?.let { jsSetString(out, "maskTextSelector", it) }
        when (val slim = web.slimDOMOptions) {
            null -> {}

            SlimDOMOptions.All -> {
                jsSetString(out, "slimDOMOptions", "all")
            }

            SlimDOMOptions.Common -> {
                jsSetBoolean(out, "slimDOMOptions", true)
            }

            is SlimDOMOptions.Custom -> {
                jsSet(out, "slimDOMOptions", flags(slim.options))
            }
        }
        web.ignoreCSSAttributes?.let { names ->
            val list = jsArray()
            for (name in names) jsPush(list, name.toJsString())
            jsSet(out, "ignoreCSSAttributes", jsSetOf(list))
        }
        web.inlineStylesheet?.let { jsSetBoolean(out, "inlineStylesheet", it) }
        web.recordDOM?.let { jsSetBoolean(out, "recordDOM", it) }
        web.recordCrossOriginIframes?.let { jsSetBoolean(out, "recordCrossOriginIframes", it) }
        web.recordAfter?.let { jsSetString(out, "recordAfter", it.key) }
        web.userTriggeredOnInput?.let { jsSetBoolean(out, "userTriggeredOnInput", it) }
        web.collectFonts?.let { jsSetBoolean(out, "collectFonts", it) }

        // The plugin puts rrweb's class for a blocked element on Compose's own HTML beside the canvas.
        val pluginOptions = jsObject()
        web.blockClass?.let { jsSetString(pluginOptions, "blockClass", it) }
        val plugins = jsArray()
        jsPush(plugins, composePlugin(pluginOptions))
        // The app's own processor comes last, so it sees each event as it will be recorded: the
        // plugin above has by then turned a canvas's plugin event into the event it carries
        // (feature spec 015, rules 67 and 68).
        web.eventProcessor?.let { processor ->
            val own = jsObject()
            jsSetString(own, "name", PROCESSOR_PLUGIN)
            jsSetProcessor(own, "eventProcessor") { event ->
                try {
                    processor(RRWebEvent(event)).raw
                } catch (error: Throwable) {
                    // A failed processor is skipped for that event (specs/api/plugins.md).
                    try {
                        options.errorHandler?.invoke(error)
                    } catch (_: Throwable) {
                    }
                    event
                }
            }
            jsPush(plugins, own)
        }
        jsSet(out, "plugins", plugins)
        return out
    }

    /** A map, a list, a string, a number or a boolean as JavaScript's own value. */
    public fun toJs(value: Any?): JsAny? = jsParse(Json.write(value))

    /** rrweb's data for an annotation, or null for one that is ignored. */
    public fun annotation(annotation: Annotation): JsAny? = Events.annotation(annotation)?.let { toJs(it) }

    /** A full snapshot cannot be asked of an rrweb this SDK did not start with `RRMobile.record`. */
    internal fun cannotSnapshot() {
        if (snapshotReported) return
        snapshotReported = true
        attachmentState.value?.report(
            IllegalStateException(
                "RRMobile.takeFullSnapshot reaches rrweb only where RRMobile.record started it. Where the page or rrweb's browser client started rrweb, call rrweb's own takeFullSnapshot.",
            ),
        )
    }

    private fun flags(values: Map<String, Boolean>): JsAny {
        val out = jsObject()
        for ((key, value) in values) jsSetBoolean(out, key, value)
        return out
    }
}

private fun jsSetOf(list: JsAny): JsAny = js("new Set(list)")
