package io.rrmobile.android.upload

import android.app.Application
import android.content.Context
import android.os.Looper
import android.util.Log
import io.rrmobile.android.Annotation
import io.rrmobile.android.Event
import io.rrmobile.android.RRMobile
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.upload.internal.Platform
import io.rrmobile.android.upload.internal.RecorderPort
import io.rrmobile.android.upload.internal.Uploader
import okhttp3.OkHttpClient
import java.util.TimeZone
import java.util.UUID
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/**
 * The uploader's entry point. It wraps [RRMobile]: it starts the recorder, gives the recording
 * an ID and sends the events to a backend with the rrweb Cloud protocol.
 *
 * The contract is in specs/api/uploader.md. An app that uses the uploader does not call
 * [RRMobile.record] itself.
 */
public object RRMobileUpload {
    private const val TAG = "rrmobile"

    private val recorder =
        object : RecorderPort {
            @Volatile
            var application: Application? = null

            override fun record(
                options: RecordOptions,
                emit: (event: Event, isCheckout: Boolean) -> Unit,
            ): () -> Unit {
                val handle = RRMobile.record(application!!, options, emit)
                return { handle() }
            }

            override fun addCustomEvent(
                tag: String,
                payload: Any?,
            ) = RRMobile.addCustomEvent(tag, payload)

            override fun addAnnotation(annotation: Annotation) = RRMobile.addAnnotation(annotation)

            override fun takeFullSnapshot() = RRMobile.takeFullSnapshot(isCheckout = true)
        }

    // Made when first used, so an app that never starts the uploader pays for neither.
    private val client by lazy { OkHttpClient() }
    private val timer by lazy {
        Executors.newSingleThreadScheduledExecutor { task -> Thread(task, "rrmobile-uploader").apply { isDaemon = true } }
    }

    private val uploader by lazy {
        Uploader(recorder, { client }, timer, log = { message, error -> Log.w(TAG, message, error) })
    }

    /**
     * Starts the recorder and starts sending its events. Must be called on the main thread.
     * When the uploader is already started, it is stopped first as `stop(false)` does.
     */
    @JvmStatic
    public fun start(
        application: Application,
        options: UploadOptions,
    ) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            val error = IllegalStateException("RRMobileUpload.start must be called on the main thread")
            try {
                options.record.errorHandler?.invoke(error)
            } catch (_: Throwable) {
            }
            return
        }
        guard(options) {
            recorder.application = application
            val language = {
                application.resources.configuration.locales[0]
                    .toLanguageTag()
            }
            uploader.start(options, Platform(application.packageName, language) { personal(application) })
        }
    }

    /**
     * Stops the recorder and closes the recording. With [resetRecordingId] the next [start]
     * begins a new recording; without it the next [start] carries on with the same one.
     */
    @JvmStatic
    public fun stop(resetRecordingId: Boolean): Unit = guard { uploader.stop(resetRecordingId) }

    /** The recording ID. When there is none yet, this makes the one the next [start] uses. */
    @JvmStatic
    public fun getRecordingId(): String = uploader.getRecordingId()

    /**
     * Adds a custom event. Before the recording has started, the event is kept with the time
     * of this call and sent once it has.
     */
    @JvmStatic
    @JvmOverloads
    public fun addCustomEvent(
        tag: String,
        payload: Any? = null,
    ): Unit = guard { uploader.addCustomEvent(tag, payload) }

    /** Adds a caption or a timeline marker. Kept like a custom event before the recording has started. */
    @JvmStatic
    public fun addAnnotation(annotation: Annotation): Unit = guard { uploader.addAnnotation(annotation) }

    /** Adds to the recording's metadata. Values are strings, numbers and booleans. */
    @JvmStatic
    public fun addMeta(payload: Map<String, Any>): Unit = guard { uploader.addCustomEvent("recording-meta", payload) }

    /** Adds metadata for the current screen. Values are strings, numbers and booleans. */
    @JvmStatic
    public fun addPageviewMeta(payload: Map<String, Any>): Unit = guard { uploader.addCustomEvent("pageview-meta", payload) }

    /** The uploader never throws into the app. What goes wrong is reported, or written to the log. */
    private inline fun guard(
        options: UploadOptions? = null,
        call: () -> Unit,
    ) {
        try {
            call()
        } catch (error: Throwable) {
            try {
                options?.record?.errorHandler?.invoke(error) ?: Log.w(TAG, "rrmobile uploader", error)
            } catch (_: Throwable) {
            }
        }
    }

    /** What `includePii` adds to the recording's metadata. */
    private fun personal(application: Application): Map<String, Any> {
        val preferences = application.getSharedPreferences("rrmobile-uploader", Context.MODE_PRIVATE)
        val visitor =
            preferences.getString("visitor", null)
                ?: UUID.randomUUID().toString().also { preferences.edit().putString("visitor", it).apply() }
        val resources = application.resources
        val metrics = resources.displayMetrics
        return linkedMapOf(
            "visitor" to visitor,
            "timezone" to TimeZone.getDefault().id,
            "screenWidth" to (metrics.widthPixels / metrics.density).roundToInt(),
            "screenHeight" to (metrics.heightPixels / metrics.density).roundToInt(),
            "devicePixelRatio" to metrics.density,
        )
    }
}
