package io.rrmobile.android

/**
 * Marks the builders of the options. A block sets the options of its own object only: setting a
 * record option inside `Sampling { }` does not compile.
 */
@DslMarker
@Target(AnnotationTarget.CLASS)
public annotation class OptionsBuilder

/** What the compiler says where a block reads an option, as in `includePii = includePii`. */
internal const val SET_ONLY =
    "An option is set here and cannot be read. To use a property of the same name, name its object: this@Settings.includePii."
