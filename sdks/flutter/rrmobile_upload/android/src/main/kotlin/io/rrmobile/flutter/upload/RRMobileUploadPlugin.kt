@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.flutter.upload

import android.app.Application
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.rrmobile.android.Annotation
import io.rrmobile.android.guest.GuestHost
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.upload.RRMobileUpload

/**
 * The Android side of the Flutter uploader: `RRMobileUpload.start` in Dart starts the Android
 * SDK's uploader, which starts its recorder (feature spec 012, rule 6). Nothing is sent from
 * Dart on Android. Every call answers with the recording's ID, so Dart has it at hand (rule 7).
 */
class RRMobileUploadPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var application: Application? = null

    /** True while a recording that this engine's Dart started is active. */
    private var started = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        application = binding.applicationContext as? Application
        channel = MethodChannel(binding.binaryMessenger, "io.rrmobile.uploader/control").also { it.setMethodCallHandler(this) }
    }

    /** A recording that Dart started stops when its engine is destroyed (rule 11). */
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        if (started) {
            started = false
            RRMobileUpload.stop(false)
        }
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "start" -> {
                val application = application
                val map = call.arguments as? Map<*, *>
                if (application == null || map == null) {
                    result.error("rrmobile", "The uploader has no application to record", null)
                    return
                }
                val record = map["record"] as? Map<*, *> ?: emptyMap<Any?, Any?>()
                val options = Options.uploader(map, Options.record(record, ::report))
                started = true
                // Dart started it: the meta event says `flutter` (rule 48).
                GuestHost.starting("flutter", record["appVersion"] as? String, record["appBuild"] as? String) {
                    RRMobileUpload.start(application, options)
                }
                result.success(RRMobileUpload.getRecordingId())
            }

            "stop" -> {
                started = false
                RRMobileUpload.stop(call.arguments == true)
                result.success(RRMobileUpload.getRecordingId())
            }

            "getRecordingId" -> {
                result.success(RRMobileUpload.getRecordingId())
            }

            "addCustomEvent" -> {
                val arguments = call.arguments as? List<*>
                (arguments?.getOrNull(0) as? String)?.let { RRMobileUpload.addCustomEvent(it, arguments.getOrNull(1)) }
                result.success(RRMobileUpload.getRecordingId())
            }

            "addAnnotation" -> {
                val map = call.arguments as? Map<*, *>
                val text = map?.get("text") as? String
                when (map?.get("type")) {
                    "caption" -> RRMobileUpload.addAnnotation(Annotation.Caption(text))
                    "timelineMarker" -> if (!text.isNullOrEmpty()) RRMobileUpload.addAnnotation(Annotation.TimelineMarker(text))
                }
                result.success(RRMobileUpload.getRecordingId())
            }

            "addMeta" -> {
                RRMobileUpload.addMeta(Options.meta(call.arguments))
                result.success(RRMobileUpload.getRecordingId())
            }

            "addPageviewMeta" -> {
                RRMobileUpload.addPageviewMeta(Options.meta(call.arguments))
                result.success(RRMobileUpload.getRecordingId())
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    /** An error of the host's goes to the Dart `errorHandler`, after it happened (rule 27). */
    private fun report(error: Throwable) {
        val message = error.message ?: error.toString()
        main.post { channel?.invokeMethod("error", message) }
    }
}
