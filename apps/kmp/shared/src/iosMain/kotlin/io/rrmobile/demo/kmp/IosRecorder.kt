package io.rrmobile.demo.kmp

import io.rrmobile.demo.kmp.sdk.DemoMode
import io.rrmobile.demo.kmp.sdk.PlatformRecorder
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.kmp.AttachOptions
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.StopHandle
import io.rrmobile.kmp.upload.RRMobileUpload
import io.rrmobile.kmp.upload.UploadOptions
import platform.Foundation.NSUserDefaults

/**
 * Starts the recording on iOS, where the iOS SDK records and sends. The iOS shell calls this once,
 * when the app starts.
 *
 * With no [startInSwift], Kotlin starts the SDK's uploader, which starts the iOS SDK's. With one,
 * the shell's Swift code starts the iOS SDK itself, as an app that shares only logic does: the
 * shared code reaches that recording, and attaches its Compose screens to it.
 */
fun startRecording(startInSwift: (() -> Unit)?) {
    Recording.recorder = IosRecorder(startInSwift)
    Recording.start()
    // The website's demo starts the app with a token, the launch argument `-rrmobileDemo <token>`,
    // which the system reads as a user default (sdk/DemoMode.kt).
    DemoMode.tokenOf(NSUserDefaults.standardUserDefaults.stringForKey(DemoMode.PARAMETER))?.let(DemoMode::begin)
}

/** Where the events go, for the shell's own start. */
fun recordingServerUrl(): String = collectorUrl() + "/recordings/{recordingId}/events/ws"

/**
 * The collector service of this repo, on the development machine, which a simulator reaches as
 * `localhost`. A check names another port with the launch argument
 * `-rrmobileCollector http://localhost:4110`: only a collector on this machine is taken.
 */
private fun collectorUrl(): String {
    val given = NSUserDefaults.standardUserDefaults.stringForKey("rrmobileCollector")?.trimEnd('/')
    return given?.takeIf { LOCAL.matches(it) } ?: Recording.COLLECTOR_URL
}

private val LOCAL = Regex("http://(localhost|127\\.0\\.0\\.1)(:[0-9]{1,5})?")

private class IosRecorder(private val startInSwift: (() -> Unit)?) : PlatformRecorder {
    override val serverUrl: String = recordingServerUrl()

    override fun start(): String? {
        if (startInSwift != null) {
            // The shell's Swift code starts the recording, so the Compose screens are attached to it
            // by hand. A recording that Kotlin starts has them without this call.
            if (attached == null) attached = RRMobile.attach(AttachOptions(errorHandler = ::report))
            startInSwift()
        } else {
            // Must be called on the main thread: the shell calls this when the app starts, and the
            // catalog's controls call it from a tap.
            RRMobileUpload.start(
                UploadOptions(
                    serverUrl = serverUrl,
                    publicApiKey = PUBLIC_API_KEY,
                    meta = mapOf("app" to "kmp-ios"),
                    record = RecordOptions(errorHandler = ::report),
                    emit = ::emitted,
                ),
            )
        }
        // Empty when the app was built without the rrmobile Swift package: nothing started.
        return RRMobileUpload.getRecordingId().ifEmpty { null }
    }

    private var attached: StopHandle? = null

    private fun report(error: Throwable) {
        println("rrmobile-kmp: ${error.message}")
    }

    override fun stop(reset: Boolean) {
        RRMobileUpload.stop(reset)
    }

    override fun addMeta(payload: Map<String, Any>) {
        RRMobileUpload.addMeta(payload)
    }

    /** Every event of the iOS SDK, on its own queue: for the app's counters (SDK-05). */
    private fun emitted(event: Event, isCheckout: Boolean, sequenceId: Long?) {
        Recording.emitted(kindOf(event.type), event.timestamp, event.toJson().length)
    }

    private fun kindOf(type: Int): String = when (type) {
        2 -> "full snapshot"
        3 -> "incremental"
        4 -> "meta"
        5 -> "custom"
        6 -> "plugin"
        8 -> "annotation"
        else -> "type $type"
    }

    private companion object {
        /** Made up. The collector service stores which key a recording used and does not check it. */
        const val PUBLIC_API_KEY = "public_key_kmp_ios"
    }
}
