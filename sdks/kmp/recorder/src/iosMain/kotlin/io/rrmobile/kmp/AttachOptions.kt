package io.rrmobile.kmp

/**
 * What `RRMobile.attach` takes on iOS: the options that have to be Kotlin code. Every option
 * that is data is the recording's own, set in Swift, and holds for the Compose screens too
 * (specs/platforms/kmp.md, "iOS", rule 4).
 */
public class AttachOptions(
    public val maskTextFn: ((text: String, view: ViewInfo) -> String)? = null,
    public val maskInputFn: ((text: String, view: ViewInfo) -> String)? = null,
    public val transformImageUrlFn: ((url: String, view: ViewInfo) -> String?)? = null,
    public val plugins: List<RecordPlugin> = emptyList(),
    public val errorHandler: ((error: Throwable) -> Unit)? = null,
)
