package io.rrmobile.kmp

import io.rrmobile.kmp.internal.RecordSettings
import io.rrmobile.kmp.internal.applySettings
import kotlin.jvm.JvmSynthetic

/**
 * The options of a recording (specs/api/options.md), with the names, types and defaults of the
 * Android SDK's (specs/platforms/kmp.md, "Options in Kotlin"). `emit` is not among them: it is
 * the last argument of `record`. An app writes them in a block,
 * `RecordOptions { checkoutEveryNth = 500 }`, and every option has a default.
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
    public var inlineIconSize: Int = 36
        internal set
    public var maxInlineIconLength: Int = 10_000
        internal set
    public var maxDrawingLength: Int = 10_000
        internal set
    public var appVersion: String? = null
        internal set
    public var appBuild: String? = null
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
            it.inlineIconSize = inlineIconSize
            it.maxInlineIconLength = maxInlineIconLength
            it.maxDrawingLength = maxDrawingLength
            it.appVersion = appVersion
            it.appBuild = appBuild
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: RecordOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(RecordOptions())

        public var plugins: List<RecordPlugin>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.plugins
            set(value) {
                options.plugins = value
            }

        public var errorHandler: ((error: Throwable) -> Unit)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.errorHandler
            set(value) {
                options.errorHandler = value
            }

        public var checkoutEveryNth: Int?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.checkoutEveryNth
            set(value) {
                options.checkoutEveryNth = value
            }

        public var checkoutEveryNms: Long?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.checkoutEveryNms
            set(value) {
                options.checkoutEveryNms = value
            }

        public var maskAllInputs: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskAllInputs
            set(value) {
                options.maskAllInputs = value
            }

        public var maskInputOptions: Map<InputKind, Boolean>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputOptions
            set(value) {
                options.maskInputOptions = value
            }

        public var maskInputFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputFn
            set(value) {
                options.maskInputFn = value
            }

        public var maskTextFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextFn
            set(value) {
                options.maskTextFn = value
            }

        public var maskTextKeywords: List<String>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextKeywords
            set(value) {
                options.maskTextKeywords = value
            }

        public var maskTextPatterns: List<Regex>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextPatterns
            set(value) {
                options.maskTextPatterns = value
            }

        /** Each entry is a `String`, matched whole, or a `Regex`. */
        public var blockSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.blockSelector
            set(value) {
                options.blockSelector = value
            }

        public var ignoreSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.ignoreSelector
            set(value) {
                options.ignoreSelector = value
            }

        public var maskTextSelector: List<Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextSelector
            set(value) {
                options.maskTextSelector = value
            }

        public var transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.transformImageUrlFn
            set(value) {
                options.transformImageUrlFn = value
            }

        public var includePii: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.includePii
            set(value) {
                options.includePii = value
            }

        public var sampling: Sampling
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.sampling
            set(value) {
                options.sampling = value
            }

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
         * for vector images, drawings made in code and icons read from a font. `0` records no paths.
         */
        public var maxDrawingLength: Int
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxDrawingLength
            set(value) {
                options.maxDrawingLength = value
            }

        /** The app's version for the meta event, where the system does not know it: the desktop. */
        public var appVersion: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.appVersion
            set(value) {
                options.appVersion = value
            }

        /** The app's build for the meta event, where the system does not know it: the desktop. */
        public var appBuild: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.appBuild
            set(value) {
                options.appBuild = value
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
         * Do not share patterns between platforms, in `maskTextPatterns` or in a selector. Android, iOS, the
         * desktop and the web each read them with an engine of its own, so one that works on one can fail on
         * another, or match something else. Load settings with patterns for each target, and test them there.
         */
        public fun from(
            settings: String,
            base: RecordOptions = RecordOptions(),
        ): RecordOptions = applySettings(settings, base, base.errorHandler) { RecordSettings.apply(it, base) }

        /** [base] with the options that [settings] hold, as a map. Patterns are for one platform here too. */
        public fun from(
            settings: Map<String, Any?>,
            base: RecordOptions = RecordOptions(),
        ): RecordOptions = applySettings(settings, base, base.errorHandler) { RecordSettings.apply(it, base) }

        /** The built-in keywords (specs/api/privacy.md, "Keywords and patterns"). */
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

        /** The built-in patterns: an email address, a card number and a phone number. */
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

/** The kinds of input (specs/api/options.md, "Input kinds"). */
public enum class InputKind(
    /** The name the wireframe format uses for this kind. */
    public val key: String,
) {
    Text("text"),
    Textarea("textarea"),
    Email("email"),
    Number("number"),
    Tel("tel"),
    Url("url"),
    Search("search"),
    Select("select"),
}

public enum class ViewKind { Text, Input, Image }

/** What `maskInputFn`, `maskTextFn` and `transformImageUrlFn` are told about a view. It gives no access to the view. */
public class ViewInfo
    @RRMobileInternalApi
    constructor(
        public val kind: ViewKind,
        /** For an input that is not a password input, its kind. */
        public val inputKind: InputKind?,
        /** True for a password input. */
        public val isPassword: Boolean,
        /** The node's test tag, when it has one. */
        public val identifier: String?,
    )

/**
 * A record plugin (specs/api/plugins.md). `context` is the `Application` on Android and `null`
 * on every other target.
 */
public class RecordPlugin(
    public val name: String,
    public val options: Any? = null,
    public val observer: ((callback: (payload: Any?) -> Unit, context: Any?, options: Any?) -> (() -> Unit))? = null,
    public val eventProcessor: ((event: Event) -> Event)? = null,
)
