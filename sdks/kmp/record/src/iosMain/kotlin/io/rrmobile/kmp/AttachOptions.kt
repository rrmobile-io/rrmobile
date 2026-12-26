package io.rrmobile.kmp

/**
 * What `RRMobile.attach` takes on iOS: the options that have to be Kotlin code. Every option
 * that is data is the recording's own, set in Swift, and holds for the Compose screens too
 * (specs/platforms/kmp.md, "iOS", rule 4).
 */
public class AttachOptions {
    public var maskTextFn: ((text: String, view: ViewInfo) -> String)? = null
        internal set
    public var maskInputFn: ((text: String, view: ViewInfo) -> String)? = null
        internal set
    public var transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = null
        internal set
    public var plugins: List<RecordPlugin> = emptyList()
        internal set
    public var errorHandler: ((error: Throwable) -> Unit)? = null
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): AttachOptions = Builder(this).apply(block).build()

    private fun duplicate(): AttachOptions =
        AttachOptions().also {
            it.maskTextFn = maskTextFn
            it.maskInputFn = maskInputFn
            it.transformImageUrlFn = transformImageUrlFn
            it.plugins = plugins
            it.errorHandler = errorHandler
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: AttachOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(AttachOptions())

        public var maskTextFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskTextFn
            set(value) {
                options.maskTextFn = value
            }

        public var maskInputFn: ((text: String, view: ViewInfo) -> String)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maskInputFn
            set(value) {
                options.maskInputFn = value
            }

        public var transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.transformImageUrlFn
            set(value) {
                options.transformImageUrlFn = value
            }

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

        public fun build(): AttachOptions = options.duplicate()
    }
}

/** [AttachOptions] with the options that [block] sets. */
public fun AttachOptions(block: AttachOptions.Builder.() -> Unit): AttachOptions = AttachOptions.Builder().apply(block).build()
