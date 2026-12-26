package io.rrmobile.android.internal.web

/**
 * The errors a page reported during a recording. A page that reloads does not report the same one again,
 * and a page that goes on failing, or that sends errors on purpose, does not flood the app's `errorHandler`.
 */
internal class PageErrors {
    private val reported = HashSet<String>()

    /** What to tell the app about an error whose text the page gave as [message], or null for nothing. */
    fun next(message: Any?): String? {
        val text = (message as? String)?.ifEmpty { null }?.take(MAX_ERROR_LENGTH) ?: "A recorded page reported an error"
        return text.takeIf { reported.size < MAX_REPORTED && reported.add(it) }
    }

    fun clear() = reported.clear()

    companion object {
        const val MAX_ERROR_LENGTH = 500
        const val MAX_REPORTED = 50
    }
}
