package io.rrmobile.android

import java.util.concurrent.Executor

/**
 * Options for [RRMobile.record]. Every property has a default.
 *
 * The options are defined in specs/api/options.md, and what the privacy options do is defined
 * in specs/api/privacy.md.
 */
class RecordOptions(
    /** Plugins that add events to the recording or change events before `emit`. */
    val plugins: List<RecordPlugin> = emptyList(),
    /** Receives every error the recorder catches. The recorder never throws into the app. */
    val errorHandler: ((error: Throwable) -> Unit)? = null,
    /** Take a full snapshot after this many incremental events. */
    val checkoutEveryNth: Int? = null,
    /** Take a full snapshot when this many milliseconds have passed since the last one. */
    val checkoutEveryNms: Long? = null,
    /** Mask the value of every input. */
    val maskAllInputs: Boolean = true,
    /** Which kinds of input are masked. Used only when [maskAllInputs] is false. */
    val maskInputOptions: Map<InputKind, Boolean> = emptyMap(),
    /** Produces the masked value of an input. The default is one `*` per character. */
    val maskInputFn: ((text: String, view: ViewInfo) -> String)? = null,
    /** Produces the masked form of text outside inputs. The default is `*` for every character that is not white space. */
    val maskTextFn: ((text: String, view: ViewInfo) -> String)? = null,
    /** Mask a text when one of the words of its view's test tag is in this list. An empty list turns this off. */
    val maskTextKeywords: List<String> = DefaultMaskTextKeywords,
    /** Mask a text when the text itself matches one of these expressions. An empty list turns this off. */
    val maskTextPatterns: List<Regex> = DefaultMaskTextPatterns,
    /** Block every view whose test tag matches. Each matcher is a [String], which must equal the tag, or a [Regex]. */
    val blockSelector: List<Any> = emptyList(),
    /** Ignore every input whose test tag matches. */
    val ignoreSelector: List<Any> = emptyList(),
    /** Mask every view whose test tag matches, and every view inside it. */
    val maskTextSelector: List<Any> = emptyList(),
    /** Changes the address recorded for a network image. Returning null records a placeholder. */
    val transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = null,
    /** Put the device model and the user's language in every meta event. */
    val includePii: Boolean = false,
    /** How often each kind of event is recorded. */
    val sampling: Sampling = Sampling(),
    /** Where `emit` is called. Android's own option; the default is the recorder's background thread. */
    val emitExecutor: Executor? = null,
    /**
     * A vector drawable in an Android View that is drawn in one color, and is no larger than
     * this many dp on either side, is recorded with its pixels, as most icons are
     * (specs/features/005-small-one-color-pictures.md). `0` records no picture with its pixels.
     * Compose's icons are recorded by their paths and do not need it.
     */
    val inlineIconSize: Int = 36,
) {
    /** A copy of these options with some of them changed. */
    @Suppress("LongParameterList")
    fun copy(
        plugins: List<RecordPlugin> = this.plugins,
        errorHandler: ((error: Throwable) -> Unit)? = this.errorHandler,
        checkoutEveryNth: Int? = this.checkoutEveryNth,
        checkoutEveryNms: Long? = this.checkoutEveryNms,
        maskAllInputs: Boolean = this.maskAllInputs,
        maskInputOptions: Map<InputKind, Boolean> = this.maskInputOptions,
        maskInputFn: ((text: String, view: ViewInfo) -> String)? = this.maskInputFn,
        maskTextFn: ((text: String, view: ViewInfo) -> String)? = this.maskTextFn,
        maskTextKeywords: List<String> = this.maskTextKeywords,
        maskTextPatterns: List<Regex> = this.maskTextPatterns,
        blockSelector: List<Any> = this.blockSelector,
        ignoreSelector: List<Any> = this.ignoreSelector,
        maskTextSelector: List<Any> = this.maskTextSelector,
        transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = this.transformImageUrlFn,
        includePii: Boolean = this.includePii,
        sampling: Sampling = this.sampling,
        emitExecutor: Executor? = this.emitExecutor,
        inlineIconSize: Int = this.inlineIconSize,
    ): RecordOptions = RecordOptions(
        plugins, errorHandler, checkoutEveryNth, checkoutEveryNms, maskAllInputs, maskInputOptions, maskInputFn, maskTextFn,
        maskTextKeywords, maskTextPatterns, blockSelector, ignoreSelector, maskTextSelector, transformImageUrlFn, includePii,
        sampling, emitExecutor, inlineIconSize,
    )

    companion object {
        /** The built-in list of [maskTextKeywords]. */
        @JvmField
        val DefaultMaskTextKeywords: List<String> = listOf(
            "password", "passwd", "pwd", "passcode", "pin", "secret", "token", "otp", "cvv", "cvc",
            "card", "iban", "ssn", "email", "phone", "address", "birth", "dob", "account", "balance",
        )

        /** The built-in list of [maskTextPatterns]: email addresses, payment card numbers and phone numbers. */
        @JvmField
        val DefaultMaskTextPatterns: List<Regex> = listOf(
            Regex("""[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+"""),
            Regex("""\b\d(?:[ -]?\d){12,18}\b"""),
            Regex("""\+?\(?\d(?:[ ()-]{0,2}\d){6,14}(?!\d)"""),
        )
    }
}

/** The `sampling` option: how often each kind of event is recorded. Times are in milliseconds. */
class Sampling(
    /** Record at most one touch position per this many milliseconds. Null records no touch movement. */
    val touchMove: Long? = 50,
    /** Collect touch positions for this long, then emit them as one event. */
    val touchMoveCallback: Long = 500,
    /** False records no touch interactions at all. */
    val touchInteraction: Boolean = true,
    /** Turns single interactions off. An interaction that is not named is recorded. */
    val touchInteractions: Map<TouchInteraction, Boolean> = emptyMap(),
    /** Record at most one scroll position per scrolling view per this many milliseconds. */
    val scroll: Long = 100,
    /** Record every change to an input, or only its value when editing ends. */
    val input: InputSampling = InputSampling.All,
    /** Emit at most one UI change event per this many milliseconds. */
    val mutation: Long = 100,
)

enum class InputSampling { All, Last }

/** The interactions `sampling.touchInteractions` can turn off, with rrweb's names and numbers. */
enum class TouchInteraction(val number: Int) {
    Focus(5),
    Blur(6),
    TouchStart(7),
    TouchEnd(9),
    TouchCancel(10),
}

/**
 * A record plugin, as specs/api/plugins.md defines it.
 */
class RecordPlugin(
    /** Appears in every event the plugin adds. Must not start with `rrmobile/`. */
    val name: String,
    /** Passed to [observer] unchanged. */
    val options: Any? = null,
    /**
     * Called once when the recording starts. Each call of `callback` adds a plugin event with
     * that payload. Returns the function that stops the observer.
     */
    val observer: ((callback: (payload: Any?) -> Unit, context: android.app.Application, options: Any?) -> (() -> Unit))? = null,
    /** Changes an event before it reaches `emit`. */
    val eventProcessor: ((event: Event) -> Event)? = null,
)
