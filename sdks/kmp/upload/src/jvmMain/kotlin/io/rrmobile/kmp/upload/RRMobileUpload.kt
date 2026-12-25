package io.rrmobile.kmp.upload

import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.websocket.WebSockets
import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.DesktopOptions
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.upload.internal.KtorNetwork
import io.rrmobile.kmp.upload.internal.Platform
import io.rrmobile.kmp.upload.internal.RecorderPort
import io.rrmobile.kmp.upload.internal.Uploader
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import okhttp3.Dispatcher
import java.awt.EventQueue
import java.awt.Frame
import java.awt.GraphicsEnvironment
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.SynchronousQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import kotlin.math.roundToInt

/**
 * The uploader on the desktop. There is no native uploader here: this one is written in Kotlin,
 * with Ktor's client (specs/platforms/kmp.md, "Uploader").
 */
public actual object RRMobileUpload {
    private val recorder =
        object : RecorderPort {
            override fun addCustomEvent(
                tag: String,
                payload: Any?,
            ) = RRMobile.addCustomEvent(tag, payload)

            override fun addAnnotation(annotation: Annotation) = RRMobile.addAnnotation(annotation)

            override fun takeFullSnapshot() = RRMobile.takeFullSnapshot(isCheckout = true)
        }

    // Made when first used, so an app that never starts the uploader pays for none of it.
    private val client by lazy { desktopClient() }

    // One thread at a time: the uploader's own work, never the thread that runs the UI.
    private val scope by lazy { CoroutineScope(SupervisorJob() + Dispatchers.Default.limitedParallelism(1)) }
    private val uploader by lazy {
        Uploader(scope, { redirects -> KtorNetwork({ client }, redirects) }, recorder, log = ::log)
    }

    /**
     * Starts the recorder and starts sending its events. Call it on the event dispatch thread
     * of AWT, like `RRMobile.record`. When the uploader is already started, it is stopped first
     * as `stop(false)` does.
     *
     * [visitorStore] says where the visitor ID is kept; it is used only with `includePii`.
     * [desktop] holds what only the desktop has.
     */
    public fun start(
        options: UploadOptions,
        visitorStore: VisitorStore,
        desktop: DesktopOptions = DesktopOptions(),
    ) {
        guard(options) {
            check(EventQueue.isDispatchThread()) {
                "RRMobileUpload.start must be called on the event dispatch thread. Nothing was started."
            }
            val platform = Platform(language = { Locale.getDefault().toLanguageTag() }, personal = { personal(visitorStore) })
            uploader.start(options, platform) { record, emit ->
                val handle = RRMobile.record(record, desktop, emit)
                return@start { handle() }
            }
        }
    }

    public actual fun stop(resetRecordingId: Boolean): Unit = guard { uploader.stop(resetRecordingId) }

    public actual fun getRecordingId(): String = uploader.getRecordingId()

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ): Unit = guard { uploader.addCustomEvent(tag, payload) }

    public actual fun addAnnotation(annotation: Annotation): Unit = guard { uploader.addAnnotation(annotation) }

    public actual fun addMeta(payload: Map<String, Any>): Unit = guard { uploader.addCustomEvent("recording-meta", payload) }

    public actual fun addPageviewMeta(payload: Map<String, Any>): Unit = guard { uploader.addCustomEvent("pageview-meta", payload) }

    /** The uploader never throws into the app. What goes wrong is reported, or written to the log. */
    private inline fun guard(
        options: UploadOptions? = null,
        call: () -> Unit,
    ) {
        try {
            call()
        } catch (error: Throwable) {
            try {
                options?.record?.errorHandler?.invoke(error) ?: log("rrmobile uploader: ${error.message}")
            } catch (_: Throwable) {
            }
        }
    }

    /** What `includePii` adds to the recording's metadata. */
    private fun personal(visitorStore: VisitorStore): Map<String, Any> {
        val personal = linkedMapOf<String, Any>("visitor" to visitorStore.visitor(), "timezone" to TimeZone.getDefault().id)
        // The screen the app's first window is on, in dp, and that window's density.
        val screen =
            Frame.getFrames().firstOrNull { it.isShowing }?.graphicsConfiguration
                ?: GraphicsEnvironment
                    .getLocalGraphicsEnvironment()
                    .takeUnless { GraphicsEnvironment.isHeadless() }
                    ?.defaultScreenDevice
                    ?.defaultConfiguration
        if (screen != null) {
            personal["screenWidth"] = screen.bounds.width
            personal["screenHeight"] = screen.bounds.height
            personal["devicePixelRatio"] = (screen.defaultTransform.scaleX * 100).roundToInt() / 100.0
        }
        return personal
    }

    /** A request that failed is written to standard error (specs/platforms/kmp.md, "Uploader"). */
    private fun log(message: String) {
        System.err.println("rrmobile: $message")
    }
}

/**
 * Ktor's client as the uploader uses it: it follows no redirect by itself, keeps no cookie, and
 * its threads are daemons, so that an open WebSocket never keeps an app from ending.
 */
internal fun desktopClient(): HttpClient =
    HttpClient(OkHttp) {
        followRedirects = false
        expectSuccess = false
        install(WebSockets)
        engine {
            config {
                followRedirects(false)
                followSslRedirects(false)
                dispatcher(
                    Dispatcher(
                        ThreadPoolExecutor(0, Int.MAX_VALUE, 60, TimeUnit.SECONDS, SynchronousQueue()) { task ->
                            Thread(task, "rrmobile-uploader-http").apply { isDaemon = true }
                        },
                    ),
                )
            }
        }
    }
