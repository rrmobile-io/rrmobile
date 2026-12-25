package io.rrmobile.kmp

/**
 * The recorder (specs/platforms/kmp.md, "Kotlin API").
 *
 * Common code holds the calls of a running recording. `record` is declared by each target, with
 * that target's own arguments, so shared code cannot start a recording. Every call here does
 * nothing while no recording is active, and none throws.
 */
public expect object RRMobile {
    /** Emits a meta event and a full snapshot now. */
    public fun takeFullSnapshot(isCheckout: Boolean = false)

    /** Names the current screen. A new name is a screen change. */
    public fun setScreenName(name: String)

    /** Adds a custom event. [payload] holds strings, numbers, booleans, lists and maps. */
    public fun addCustomEvent(
        tag: String,
        payload: Any? = null,
    )

    /** Adds a caption or a timeline marker. */
    public fun addAnnotation(annotation: Annotation)
}
