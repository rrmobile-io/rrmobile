package io.rrmobile.demo.kmp.sdk

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TimeMark
import kotlin.time.TimeSource
import kotlinx.coroutines.delay

/**
 * The live demo of www.rrmobile.io. The website runs this app, on a phone in the browser or as its
 * web build in a frame, and passes it a one-time token, `rrmobileDemo`: on Android a string extra
 * of the launch intent, on iOS a user default, and on the web a part of the address's fragment,
 * `#rrmobileDemo=<token>`. A token is 32 lowercase hex characters.
 *
 * With one, the app opens the shop, puts the token in its recording's metadata as `demo`, so the
 * website can find the visitor's own replay by it, and stops recording when the demo's time is up.
 * Any other value is ignored, and without a token the app is unchanged, as the other example apps
 * do. The desktop app has no demo.
 *
 * Demo mode is app code: the SDK gains nothing for it.
 */
object DemoMode {
    /** How long a demo records on a phone. The website's config holds the same length: change both together. */
    const val PHONE_SECONDS = 30

    /**
     * How long a demo records on the web, where the app runs in the visitor's own browser and no
     * phone is rented for it. The website's config holds the same length.
     */
    const val WEB_SECONDS = 120

    /** The name the token travels under, on every target. */
    const val PARAMETER = "rrmobileDemo"

    private val Token = Regex("[0-9a-f]{32}")

    /** [value] when it is a token, and null for anything else. */
    fun tokenOf(value: String?): String? = value?.takeIf { Token.matches(it) }

    /** The token in the fragment of a web address, such as `rrmobileDemo=0123…` or `#rrmobileDemo=0123…`, or null. */
    fun tokenInFragment(fragment: String): String? =
        fragment.removePrefix("#").split('&').firstOrNull { it.startsWith("$PARAMETER=") }?.let { tokenOf(it.substring(PARAMETER.length + 1)) }

    /** How long a demo records on [target]. */
    fun secondsFor(target: Target): Int = if (target == Target.Web) WEB_SECONDS else PHONE_SECONDS

    /** True once [begin] was given a token. */
    var active by mutableStateOf(false)
        private set

    /** True once the demo's time is up and the recording has stopped. */
    var ended by mutableStateOf(false)
        private set

    private var endsAt: TimeMark? = null

    /**
     * Starts demo mode: joins the recording to [token], which the caller has checked with
     * [tokenOf], and sets when the demo ends. Once per launch. Call it after the recording has
     * started.
     */
    fun begin(token: String) {
        if (active) return
        active = true
        Recording.joinDemo(token)
        endsAt = TimeSource.Monotonic.markNow() + secondsFor(currentTarget).seconds
    }

    /**
     * Waits until the demo's time is up, then stops the recording. The app's root runs it; when
     * the root is built again, as after a turn of an Android phone, it waits for what is left.
     */
    suspend fun stopWhenTimeIsUp() {
        val end = endsAt ?: return
        if (ended) return
        // What is left until the end; nothing to wait for once it has passed.
        delay(-end.elapsedNow())
        if (ended) return
        Recording.stop()
        ended = true
    }
}
