package io.rrmobile.kmp

/**
 * rrweb's own options for the HTML of the page, for a recording that Kotlin starts
 * (specs/platforms/kmp.md, "Web"). One property for each record option of rrweb's that is plain
 * data and records no pixel, with rrweb's name and meaning. A property left `null` is left to
 * rrweb, or to rrweb's browser client, which has defaults of its own.
 *
 * The options of [RecordOptions], and the markers, are for the Compose canvas; these are for
 * what rrweb records itself. An option of rrweb's that is a function, and rrweb's own plugins,
 * are given in JavaScript, by a page that starts rrweb itself and attaches with `RRMobile.attach`.
 * The one function here is [eventProcessor], which is this SDK's own.
 */
public class WebOptions {
    public var blockClass: String? = null
        internal set
    public var blockSelector: String? = null
        internal set
    public var ignoreClass: String? = null
        internal set
    public var ignoreSelector: String? = null
        internal set
    public var maskTextClass: String? = null
        internal set
    public var maskTextSelector: String? = null
        internal set
    public var maskInputOptions: Map<String, Boolean>? = null
        internal set
    public var slimDOMOptions: SlimDOMOptions? = null
        internal set
    public var ignoreCSSAttributes: Set<String>? = null
        internal set
    public var inlineStylesheet: Boolean? = null
        internal set
    public var recordDOM: Boolean? = null
        internal set
    public var recordCrossOriginIframes: Boolean? = null
        internal set
    public var recordAfter: RecordAfter? = null
        internal set
    public var userTriggeredOnInput: Boolean? = null
        internal set
    public var collectFonts: Boolean? = null
        internal set
    public var sampling: WebSampling? = null
        internal set
    public var eventProcessor: ((RRWebEvent) -> RRWebEvent)? = null
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): WebOptions = Builder(this).apply(block).build()

    private fun duplicate(): WebOptions =
        WebOptions().also {
            it.blockClass = blockClass
            it.blockSelector = blockSelector
            it.ignoreClass = ignoreClass
            it.ignoreSelector = ignoreSelector
            it.maskTextClass = maskTextClass
            it.maskTextSelector = maskTextSelector
            it.maskInputOptions = maskInputOptions
            it.slimDOMOptions = slimDOMOptions
            it.ignoreCSSAttributes = ignoreCSSAttributes
            it.inlineStylesheet = inlineStylesheet
            it.recordDOM = recordDOM
            it.recordCrossOriginIframes = recordCrossOriginIframes
            it.recordAfter = recordAfter
            it.userTriggeredOnInput = userTriggeredOnInput
            it.collectFonts = collectFonts
            it.sampling = sampling
            it.eventProcessor = eventProcessor
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: WebOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(WebOptions())

        /** The class of an element rrweb blocks. A name; rrweb also takes a pattern, in JavaScript. */
        public var blockClass: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.blockClass
            set(value) {
                options.blockClass = value
            }

        public var blockSelector: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.blockSelector
            set(value) {
                options.blockSelector = value
            }

        public var ignoreClass: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.ignoreClass
            set(value) {
                options.ignoreClass = value
            }

        public var ignoreSelector: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.ignoreSelector
            set(value) {
                options.ignoreSelector = value
            }

        public var maskTextClass: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextClass
            set(value) {
                options.maskTextClass = value
            }

        public var maskTextSelector: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextSelector
            set(value) {
                options.maskTextSelector = value
            }

        /** With rrweb's own keys, such as `"password"` and `"date"`. Merged over what [RecordOptions.maskInputOptions] gives. */
        public var maskInputOptions: Map<String, Boolean>?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputOptions
            set(value) {
                options.maskInputOptions = value
            }

        public var slimDOMOptions: SlimDOMOptions?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.slimDOMOptions
            set(value) {
                options.slimDOMOptions = value
            }

        public var ignoreCSSAttributes: Set<String>?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.ignoreCSSAttributes
            set(value) {
                options.ignoreCSSAttributes = value
            }

        public var inlineStylesheet: Boolean?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.inlineStylesheet
            set(value) {
                options.inlineStylesheet = value
            }

        public var recordDOM: Boolean?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.recordDOM
            set(value) {
                options.recordDOM = value
            }

        public var recordCrossOriginIframes: Boolean?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.recordCrossOriginIframes
            set(value) {
                options.recordCrossOriginIframes = value
            }

        public var recordAfter: RecordAfter?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.recordAfter
            set(value) {
                options.recordAfter = value
            }

        public var userTriggeredOnInput: Boolean?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.userTriggeredOnInput
            set(value) {
                options.userTriggeredOnInput = value
            }

        public var collectFonts: Boolean?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.collectFonts
            set(value) {
                options.collectFonts = value
            }

        public var sampling: WebSampling?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.sampling
            set(value) {
                options.sampling = value
            }

        /**
         * Changes an event before `emit` receives it and before rrweb's browser client sends it
         * (feature spec 015, rules 66 to 72). It is called for every event of the recording, rrweb's
         * own and the canvas's, and answers the event it was given, changed through
         * [RRWebEvent.raw], or another. It cannot drop an event. When it throws, the error goes to
         * `errorHandler` and the event is recorded unchanged: one that takes data out of events must
         * not throw.
         */
        public var eventProcessor: ((RRWebEvent) -> RRWebEvent)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.eventProcessor
            set(value) {
                options.eventProcessor = value
            }

        public fun build(): WebOptions = options.duplicate()
    }
}

/** [WebOptions] with the options that [block] sets. */
public fun WebOptions(block: WebOptions.Builder.() -> Unit): WebOptions = WebOptions.Builder().apply(block).build()

/** rrweb's `slimDOMOptions`: what of a page's head and comments is left out. */
public sealed class SlimDOMOptions {
    /** rrweb's `"all"`. */
    public data object All : SlimDOMOptions()

    /** rrweb's `true`. */
    public data object Common : SlimDOMOptions()

    /** rrweb's own keys, such as `"script"` and `"comment"`. */
    public class Custom(
        public val options: Map<String, Boolean>,
    ) : SlimDOMOptions()
}

/** rrweb's `recordAfter`: the event of the page after which rrweb starts. */
public enum class RecordAfter(
    internal val key: String,
) {
    DOMContentLoaded("DOMContentLoaded"),
    Load("load"),
}

/** The part of rrweb's `sampling` that [Sampling] has no word for. */
public class WebSampling {
    public var media: Long? = null
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): WebSampling = Builder(this).apply(block).build()

    private fun duplicate(): WebSampling =
        WebSampling().also {
            it.media = media
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: WebSampling,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(WebSampling())

        /** Milliseconds between two recorded events of a video or sound. */
        public var media: Long?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.media
            set(value) {
                options.media = value
            }

        public fun build(): WebSampling = options.duplicate()
    }
}

/** [WebSampling] with the options that [block] sets. */
public fun WebSampling(block: WebSampling.Builder.() -> Unit): WebSampling = WebSampling.Builder().apply(block).build()
