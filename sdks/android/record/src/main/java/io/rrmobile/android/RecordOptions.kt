package io.rrmobile.android

import io.rrmobile.android.internal.RecordSettings
import io.rrmobile.android.internal.applySettings
import java.util.concurrent.Executor

/**
 * Options for [RRMobile.record]. An app writes them in a block, `RecordOptions { checkoutEveryNth = 500 }`,
 * and every option has a default. [Builder] says what each one does.
 *
 * The options are defined in specs/api/options.md, and what the privacy options do is defined
 * in specs/api/privacy.md.
 */
public class RecordOptions {
    public var plugins: List<RecordPlugin> = emptyList()
        internal set
    public var errorHandler: ((error: Throwable) -> Unit)? = null
        internal set
    public var checkoutEveryNth: Int? = null
        internal set
    public var checkoutEveryNms: Long? = null
        internal set
    public var maskAllInputs: Boolean = true
        internal set
    public var maskInputOptions: Map<InputKind, Boolean> = emptyMap()
        internal set
    public var maskInputFn: ((text: String, view: ViewInfo) -> String)? = null
        internal set
    public var maskTextFn: ((text: String, view: ViewInfo) -> String)? = null
        internal set
    public var maskTextKeywords: List<String> = DefaultMaskTextKeywords
        internal set
    public var maskTextPatterns: List<Regex> = DefaultMaskTextPatterns
        internal set
    public var blockSelector: List<Any> = emptyList()
        internal set
    public var ignoreSelector: List<Any> = emptyList()
        internal set
    public var maskTextSelector: List<Any> = emptyList()
        internal set
    public var transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = null
        internal set
    public var includePii: Boolean = false
        internal set
    public var sampling: Sampling = Sampling()
        internal set
    public var emitExecutor: Executor? = null
        internal set
    public var inlineIconSize: Int = 36
        internal set
    public var maxInlineIconLength: Int = 10_000
        internal set
    public var maxDrawingLength: Int = 10_000
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): RecordOptions = Builder(this).apply(block).build()

    private fun duplicate(): RecordOptions =
        RecordOptions().also {
            it.plugins = plugins
            it.errorHandler = errorHandler
            it.checkoutEveryNth = checkoutEveryNth
            it.checkoutEveryNms = checkoutEveryNms
            it.maskAllInputs = maskAllInputs
            it.maskInputOptions = maskInputOptions
            it.maskInputFn = maskInputFn
            it.maskTextFn = maskTextFn
            it.maskTextKeywords = maskTextKeywords
            it.maskTextPatterns = maskTextPatterns
            it.blockSelector = blockSelector
            it.ignoreSelector = ignoreSelector
            it.maskTextSelector = maskTextSelector
            it.transformImageUrlFn = transformImageUrlFn
            it.includePii = includePii
            it.sampling = sampling
            it.emitExecutor = emitExecutor
            it.inlineIconSize = inlineIconSize
            it.maxInlineIconLength = maxInlineIconLength
            it.maxDrawingLength = maxDrawingLength
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: RecordOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(RecordOptions())

        /** Plugins that add events to the recording or change events before `emit`. */
        public var plugins: List<RecordPlugin>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.plugins
            set(value) {
                options.plugins = value
            }

        /** Receives every error the recorder catches. The recorder never throws into the app. */
        public var errorHandler: ((error: Throwable) -> Unit)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.errorHandler
            set(value) {
                options.errorHandler = value
            }

        /** Take a full snapshot after this many incremental events. */
        public var checkoutEveryNth: Int?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.checkoutEveryNth
            set(value) {
                options.checkoutEveryNth = value
            }

        /** Take a full snapshot when this many milliseconds have passed since the last one. */
        public var checkoutEveryNms: Long?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.checkoutEveryNms
            set(value) {
                options.checkoutEveryNms = value
            }

        /** Mask the value of every input. */
        public var maskAllInputs: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskAllInputs
            set(value) {
                options.maskAllInputs = value
            }

        /** Which kinds of input are masked. Used only when [maskAllInputs] is false. */
        public var maskInputOptions: Map<InputKind, Boolean>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputOptions
            set(value) {
                options.maskInputOptions = value
            }

        /** Produces the masked value of an input. The default is one `*` per character. */
        public var maskInputFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputFn
            set(value) {
                options.maskInputFn = value
            }

        /** Produces the masked form of text outside inputs. The default is `*` for every character that is not white space. */
        public var maskTextFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextFn
            set(value) {
                options.maskTextFn = value
            }

        /** Mask a text when one of the words of its view's test tag is in this list. An empty list turns this off. */
        public var maskTextKeywords: List<String>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextKeywords
            set(value) {
                options.maskTextKeywords = value
            }

        /** Mask a text when the text itself matches one of these expressions. An empty list turns this off. */
        public var maskTextPatterns: List<Regex>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextPatterns
            set(value) {
                options.maskTextPatterns = value
            }

        /** Block every view whose test tag matches. Each matcher is a [String], which must equal the tag, or a [Regex]. */
        public var blockSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.blockSelector
            set(value) {
                options.blockSelector = value
            }

        /** Ignore every input whose test tag matches. */
        public var ignoreSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.ignoreSelector
            set(value) {
                options.ignoreSelector = value
            }

        /** Mask every view whose test tag matches, and every view inside it. */
        public var maskTextSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextSelector
            set(value) {
                options.maskTextSelector = value
            }

        /** Changes the address recorded for a network image. Returning null records a placeholder. */
        public var transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.transformImageUrlFn
            set(value) {
                options.transformImageUrlFn = value
            }

        /** Put the device model and the user's language in every meta event. */
        public var includePii: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.includePii
            set(value) {
                options.includePii = value
            }

        /** How often each kind of event is recorded. */
        public var sampling: Sampling
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.sampling
            set(value) {
                options.sampling = value
            }

        /** Where `emit` is called. Android's own option; the default is the recorder's background thread. */
        public var emitExecutor: Executor?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.emitExecutor
            set(value) {
                options.emitExecutor = value
            }

        /**
         * A vector drawable in an Android View that is drawn in one color, and is no larger than
         * this many dp on either side, is recorded with its pixels, as most icons are
         * (specs/features/005-small-one-color-pictures.md). `0` records no picture with its pixels.
         * Compose's icons are recorded by their paths and do not need it.
         */
        public var inlineIconSize: Int
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.inlineIconSize
            set(value) {
                options.inlineIconSize = value
            }

        /**
         * A picture that [inlineIconSize] lets through is left out when its `data:` URL is longer than this,
         * in characters. A larger [inlineIconSize] may need a larger length too.
         */
        public var maxInlineIconLength: Int
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxInlineIconLength
            set(value) {
                options.maxInlineIconLength = value
            }

        /**
         * A drawing with more path data than this, in characters, is recorded without its paths. It holds
         * for vector drawables and Compose's vector images, drawings made in code and icons read from a
         * font. `0` records no paths.
         */
        public var maxDrawingLength: Int
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxDrawingLength
            set(value) {
                options.maxDrawingLength = value
            }

        public fun build(): RecordOptions = options.duplicate()
    }

    public companion object {
        /**
         * [base] with the options that [settings] hold, which an app can load from somewhere and so change
         * without a release: the text of a JSON object, with the names and values of specs/api/options.md.
         * What the settings do not hold stays as it is in [base]. Options that are code, such as
         * `errorHandler`, are set in [base] only. It never throws: a setting that cannot be used is left
         * out and reported to the `errorHandler` of [base].
         *
         * Do not share patterns with your apps on other platforms, in `maskTextPatterns` or in a selector. Each
         * platform reads them with an engine of its own, so one that works there can fail here, or match
         * something else. Write the patterns in these settings for Android, and test them there.
         */
        @JvmStatic
        @JvmOverloads
        public fun from(
            settings: String,
            base: RecordOptions = RecordOptions(),
        ): RecordOptions = applySettings(settings, base, base.errorHandler) { RecordSettings.apply(it, base) }

        /** [base] with the options that [settings] hold, as a map. Patterns are for one platform here too. */
        @JvmStatic
        @JvmOverloads
        public fun from(
            settings: Map<String, Any?>,
            base: RecordOptions = RecordOptions(),
        ): RecordOptions = applySettings(settings, base, base.errorHandler) { RecordSettings.apply(it, base) }

        /** The built-in list of [maskTextKeywords]. */
        @JvmField
        public val DefaultMaskTextKeywords: List<String> =
            listOf(
                "password",
                "passwd",
                "pwd",
                "passcode",
                "pin",
                "secret",
                "token",
                "otp",
                "cvv",
                "cvc",
                "card",
                "iban",
                "ssn",
                "email",
                "phone",
                "address",
                "birth",
                "dob",
                "account",
                "balance",
            )

        /** The built-in list of [maskTextPatterns]: email addresses, payment card numbers and phone numbers. */
        @JvmField
        public val DefaultMaskTextPatterns: List<Regex> =
            listOf(
                Regex("""[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+"""),
                Regex("""\b\d(?:[ -]?\d){12,18}\b"""),
                Regex("""\+?\(?\d(?:[ ()-]{0,2}\d){6,14}(?!\d)"""),
            )
    }
}

/** [RecordOptions] with the options that [block] sets. */
@JvmSynthetic
public fun RecordOptions(block: RecordOptions.Builder.() -> Unit): RecordOptions = RecordOptions.Builder().apply(block).build()

/**
 * A record plugin, as specs/api/plugins.md defines it.
 */
public class RecordPlugin(
    /** Appears in every event the plugin adds. Must not start with `rrmobile/`. */
    public val name: String,
    /** Passed to [observer] unchanged. */
    public val options: Any? = null,
    /**
     * Called once when the recording starts. Each call of `callback` adds a plugin event with
     * that payload. Returns the function that stops the observer.
     */
    public val observer: ((callback: (payload: Any?) -> Unit, context: android.app.Application, options: Any?) -> (() -> Unit))? = null,
    /** Changes an event before it reaches `emit`. */
    public val eventProcessor: ((event: Event) -> Event)? = null,
)
