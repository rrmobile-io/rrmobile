package io.rrmobile.android

/** The `sampling` option: how often each kind of event is recorded. Times are in milliseconds. */
public class Sampling {
    public var touchMove: Long? = 50
        internal set
    public var touchMoveCallback: Long = 500
        internal set
    public var touchInteraction: Boolean = true
        internal set
    public var touchInteractions: Map<TouchInteraction, Boolean> = emptyMap()
        internal set
    public var scroll: Long = 100
        internal set
    public var input: InputSampling = InputSampling.All
        internal set
    public var mutation: Long = 100
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): Sampling = Builder(this).apply(block).build()

    private fun duplicate(): Sampling =
        Sampling().also {
            it.touchMove = touchMove
            it.touchMoveCallback = touchMoveCallback
            it.touchInteraction = touchInteraction
            it.touchInteractions = touchInteractions
            it.scroll = scroll
            it.input = input
            it.mutation = mutation
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: Sampling,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor() : this(Sampling())

        /** Record at most one touch position per this many milliseconds. Null records no touch movement. */
        public var touchMove: Long?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchMove
            set(value) {
                options.touchMove = value
            }

        /** Collect touch positions for this long, then emit them as one event. */
        public var touchMoveCallback: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchMoveCallback
            set(value) {
                options.touchMoveCallback = value
            }

        /** False records no touch interactions at all. */
        public var touchInteraction: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchInteraction
            set(value) {
                options.touchInteraction = value
            }

        /** Turns single interactions off. An interaction that is not named is recorded. */
        public var touchInteractions: Map<TouchInteraction, Boolean>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchInteractions
            set(value) {
                options.touchInteractions = value
            }

        /** Record at most one scroll position per scrolling view per this many milliseconds. */
        public var scroll: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scroll
            set(value) {
                options.scroll = value
            }

        /** Record every change to an input, or only its value when editing ends. */
        public var input: InputSampling
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.input
            set(value) {
                options.input = value
            }

        /** Emit at most one UI change event per this many milliseconds. */
        public var mutation: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.mutation
            set(value) {
                options.mutation = value
            }

        public fun build(): Sampling = options.duplicate()
    }
}

/** [Sampling] with the options that [block] sets. */
@JvmSynthetic
public fun Sampling(block: Sampling.Builder.() -> Unit): Sampling = Sampling.Builder().apply(block).build()

public enum class InputSampling { All, Last }

/** The interactions `sampling.touchInteractions` can turn off, with rrweb's names and numbers. */
public enum class TouchInteraction(
    public val number: Int,
) {
    Focus(5),
    Blur(6),
    TouchStart(7),
    TouchEnd(9),
    TouchCancel(10),
}
