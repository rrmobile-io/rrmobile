package io.rrmobile.kmp

import kotlin.jvm.JvmSynthetic

/** How often each kind of event is recorded (specs/api/options.md, "Sampling"). */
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

        /** Milliseconds between two recorded positions of a pointer. `null` records no movement. */
        public var touchMove: Long?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchMove
            set(value) {
                options.touchMove = value
            }

        public var touchMoveCallback: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchMoveCallback
            set(value) {
                options.touchMoveCallback = value
            }

        public var touchInteraction: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchInteraction
            set(value) {
                options.touchInteraction = value
            }

        public var touchInteractions: Map<TouchInteraction, Boolean>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.touchInteractions
            set(value) {
                options.touchInteractions = value
            }

        public var scroll: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scroll
            set(value) {
                options.scroll = value
            }

        public var input: InputSampling
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.input
            set(value) {
                options.input = value
            }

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

public enum class TouchInteraction(
    public val number: Int,
) {
    Focus(5),
    Blur(6),
    TouchStart(7),
    TouchEnd(9),
    TouchCancel(10),
}
