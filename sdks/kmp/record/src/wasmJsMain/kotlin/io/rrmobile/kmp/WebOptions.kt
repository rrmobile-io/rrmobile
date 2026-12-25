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
public class WebOptions(
    /** The class of an element rrweb blocks. A name; rrweb also takes a pattern, in JavaScript. */
    public val blockClass: String? = null,
    public val blockSelector: String? = null,
    public val ignoreClass: String? = null,
    public val ignoreSelector: String? = null,
    public val maskTextClass: String? = null,
    public val maskTextSelector: String? = null,
    /** With rrweb's own keys, such as `"password"` and `"date"`. Merged over what [RecordOptions.maskInputOptions] gives. */
    public val maskInputOptions: Map<String, Boolean>? = null,
    public val slimDOMOptions: SlimDOMOptions? = null,
    public val ignoreCSSAttributes: Set<String>? = null,
    public val inlineStylesheet: Boolean? = null,
    public val recordDOM: Boolean? = null,
    public val recordCrossOriginIframes: Boolean? = null,
    public val recordAfter: RecordAfter? = null,
    public val userTriggeredOnInput: Boolean? = null,
    public val collectFonts: Boolean? = null,
    public val sampling: WebSampling? = null,
    /**
     * Changes an event before `emit` receives it and before rrweb's browser client sends it
     * (feature spec 015, rules 66 to 72). It is called for every event of the recording, rrweb's
     * own and the canvas's, and answers the event it was given, changed through
     * [RRWebEvent.raw], or another. It cannot drop an event. When it throws, the error goes to
     * `errorHandler` and the event is recorded unchanged: one that takes data out of events must
     * not throw.
     */
    public val eventProcessor: ((RRWebEvent) -> RRWebEvent)? = null,
)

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
public class WebSampling(
    /** Milliseconds between two recorded events of a video or sound. */
    public val media: Long? = null,
)
