package io.rrmobile.kmp

/**
 * The options of a recording (specs/api/options.md), with the names, types and defaults of the
 * Android SDK's (specs/platforms/kmp.md, "Options in Kotlin"). `emit` is not among them: it is
 * the last argument of `record`.
 */
public class RecordOptions(
    public val plugins: List<RecordPlugin> = emptyList(),
    public val errorHandler: ((error: Throwable) -> Unit)? = null,
    public val checkoutEveryNth: Int? = null,
    public val checkoutEveryNms: Long? = null,
    public val maskAllInputs: Boolean = true,
    public val maskInputOptions: Map<InputKind, Boolean> = emptyMap(),
    public val maskInputFn: ((text: String, view: ViewInfo) -> String)? = null,
    public val maskTextFn: ((text: String, view: ViewInfo) -> String)? = null,
    public val maskTextKeywords: List<String> = DefaultMaskTextKeywords,
    public val maskTextPatterns: List<Regex> = DefaultMaskTextPatterns,
    /** Each entry is a `String`, matched whole, or a `Regex`. */
    public val blockSelector: List<Any> = emptyList(),
    public val ignoreSelector: List<Any> = emptyList(),
    public val maskTextSelector: List<Any> = emptyList(),
    public val transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = null,
    public val includePii: Boolean = false,
    public val sampling: Sampling = Sampling(),
    public val inlineIconSize: Int = 36,
    /** The app's version for the meta event, where the system does not know it: the desktop. */
    public val appVersion: String? = null,
    /** The app's build for the meta event, where the system does not know it: the desktop. */
    public val appBuild: String? = null,
) {
    @Suppress("LongParameterList")
    public fun copy(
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
        inlineIconSize: Int = this.inlineIconSize,
        appVersion: String? = this.appVersion,
        appBuild: String? = this.appBuild,
    ): RecordOptions =
        RecordOptions(
            plugins,
            errorHandler,
            checkoutEveryNth,
            checkoutEveryNms,
            maskAllInputs,
            maskInputOptions,
            maskInputFn,
            maskTextFn,
            maskTextKeywords,
            maskTextPatterns,
            blockSelector,
            ignoreSelector,
            maskTextSelector,
            transformImageUrlFn,
            includePii,
            sampling,
            inlineIconSize,
            appVersion,
            appBuild,
        )

    public companion object {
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

/** How often each kind of event is recorded (specs/api/options.md, "Sampling"). */
public class Sampling(
    /** Milliseconds between two recorded positions of a pointer. `null` records no movement. */
    public val touchMove: Long? = 50,
    public val touchMoveCallback: Long = 500,
    public val touchInteraction: Boolean = true,
    public val touchInteractions: Map<TouchInteraction, Boolean> = emptyMap(),
    public val scroll: Long = 100,
    public val input: InputSampling = InputSampling.All,
    public val mutation: Long = 100,
)

public enum class InputSampling { All, Last }

public enum class TouchInteraction(
    public val number: Int,
) {
    Focus(5),
    Blur(6),
    TouchStart(7),
    TouchEnd(9),
    TouchCancel(10),
}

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
