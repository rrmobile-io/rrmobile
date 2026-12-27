@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.flutter.record

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import io.rrmobile.android.Annotation
import io.rrmobile.android.RRMobile
import io.rrmobile.android.WebViewOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestHost
import io.rrmobile.android.guest.GuestListener
import io.rrmobile.android.guest.GuestNativeView
import io.rrmobile.android.guest.RRMobileGuestApi
import java.lang.ref.WeakReference

/**
 * The Android side of the Flutter recorder: the guest of the Android SDK's recorder (feature
 * spec 012). One for each Flutter engine (rule 4). It reads nothing itself. Dart reads the
 * Flutter screen, masks it and hands over what changed; this class passes it on to the host, and
 * tells the host which native view shows this engine.
 */
class RRMobileRecordPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    GuestListener {
    private val main = Handler(Looper.getMainLooper())
    private var control: MethodChannel? = null
    private var handover: BasicMessageChannel<Any?>? = null
    private var engine: FlutterEngine? = null
    private var activity: Activity? = null

    @Volatile
    private var guest: Guest? = null
    private var looking = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        @Suppress("DEPRECATION")
        engine = binding.flutterEngine
        val messenger = binding.binaryMessenger
        control =
            MethodChannel(messenger, "io.rrmobile.recorder/control", StandardMethodCodec(OrderedCodec.INSTANCE)).also {
                it.setMethodCallHandler(this)
            }
        // What Dart hands over is decoded and passed on away from the main thread (rule 22).
        val queue = messenger.makeBackgroundTaskQueue()
        handover =
            BasicMessageChannel(messenger, "io.rrmobile.recorder/handover", OrderedCodec.INSTANCE, queue).also {
                it.setMessageHandler { message, reply ->
                    try {
                        handed(message)
                    } catch (_: Throwable) {
                        // What cannot be read is dropped. The host asks for the whole subtree when its copy no longer fits.
                    }
                    reply.reply(null)
                }
            }
    }

    /** The engine is destroyed, or Dart is restarted with a new one: the guest leaves (rule 4). */
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        control?.setMethodCallHandler(null)
        handover?.setMessageHandler(null)
        control = null
        handover = null
        engine = null
        leave()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        look()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        look()
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
        guest?.setView(null)
    }

    override fun onDetachedFromActivity() {
        activity = null
        guest?.setView(null)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "join" -> {
                // Dart starts anew after a hot restart with the same engine: the guest it had left with it.
                leave()
                val joined = GuestHost.join(this)
                guest = joined
                look()
                result.success(linkedMapOf("idBase" to joined.idBase, "recording" to joined.recording))
            }

            "leave" -> {
                leave()
                result.success(null)
            }

            "setScreenName" -> {
                (call.arguments as? String)?.let { RRMobile.setScreenName(it) }
                result.success(null)
            }

            "addCustomEvent" -> {
                val arguments = call.arguments as? List<*>
                (arguments?.getOrNull(0) as? String)?.let { RRMobile.addCustomEvent(it, arguments.getOrNull(1)) }
                result.success(null)
            }

            "addAnnotation" -> {
                annotation(call.arguments)?.let { RRMobile.addAnnotation(it) }
                result.success(null)
            }

            "takeFullSnapshot" -> {
                RRMobile.takeFullSnapshot(call.arguments == true)
                result.success(null)
            }

            "plugin" -> {
                val arguments = call.arguments as? List<*>
                (arguments?.getOrNull(0) as? String)?.let { guest?.plugin(it, arguments.getOrNull(1)) }
                result.success(null)
            }

            "webView" -> {
                val arguments = call.arguments as? Map<*, *>
                val viewId = (arguments?.get("view") as? Number)?.toInt()
                val options = webOptions(arguments?.get("options"))
                val guest = guest
                if (viewId == null || options == null ||
                    guest == null
                ) {
                    result.success(false)
                } else {
                    prepare(guest, viewId, options, NATIVE_TRIES, result)
                }
            }

            "webViewGone" -> {
                (call.arguments as? Number)?.toInt()?.let { id -> prepared.remove(id)?.get()?.let { guest?.forgetWebView(it) } }
                result.success(null)
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    // What the host tells the guest. Both go to Dart on the main thread.

    override fun onRecording(options: Map<String, Any?>?) {
        control?.invokeMethod("recording", options)
        if (options != null) look()
    }

    override fun onTreeWanted() {
        main.post { control?.invokeMethod("treeWanted", null) }
    }

    /** One message of the hand-over, on the channel's background thread. */
    @Suppress("UNCHECKED_CAST")
    private fun handed(message: Any?) {
        val list = message as? List<*> ?: return
        val guest = guest ?: return
        when ((list.getOrNull(0) as? Number)?.toInt()) {
            TREE -> {
                guest.tree(list.getOrNull(1) as? Map<String, Any?>, list.getOrNull(2) as? String ?: "")
                // A subtree with no view to show it in: the view was made after the guest joined.
                if (!hasView) main.post { look() }
            }

            CHANGE -> {
                guest.change(list.getOrNull(1) as? Map<String, Any?> ?: return)
            }

            NATIVES -> {
                val named = list.getOrNull(1) as? List<*> ?: return
                main.post { natives(guest, named, NATIVE_TRIES) }
            }

            SENSITIVE -> {
                guest.setSensitiveContent(list.getOrNull(1) == true)
            }
        }
    }

    /** The list of native views Dart named last, so an older list that still waits for a view is dropped. */
    private var named: List<*>? = null

    /**
     * Main thread. Tells the host which native views are inside the Flutter screen: each by the
     * view Flutter made for the ID Dart names (rules 32 and 36). A view Flutter has not made yet
     * is looked for again.
     */
    private fun natives(
        guest: Guest,
        named: List<*>,
        tries: Int,
    ) {
        if (tries == NATIVE_TRIES) {
            this.named = named
        } else if (this.named !== named) {
            return
        }
        if (this.guest !== guest) return
        val engine = engine ?: return
        val views = ArrayList<GuestNativeView>(named.size)
        var missing = false
        for (item in named) {
            val map = item as? Map<*, *> ?: continue
            val id = (map["id"] as? Number)?.toLong() ?: continue
            val viewId = (map["view"] as? Number)?.toInt() ?: continue
            val view = platformView(engine, viewId)
            if (view == null) {
                missing = true
                continue
            }
            views.add(GuestNativeView(id, view, map["mask"] as? Boolean, map["ignore"] == true, webOptions(map["web"])))
        }
        guest.setNativeViews(views)
        if (missing && tries > 0) main.postDelayed({ natives(guest, named, tries - 1) }, LOOK_AGAIN_MS)
    }

    /** The native views whose web view the host records before Dart names them, by Flutter's ID. Main thread. */
    private val prepared = HashMap<Int, WeakReference<View>>()

    /**
     * Main thread. Has the host record the pages of the web view Flutter made for [viewId], and
     * answers Dart when it does, so the app loads the first page after that (rule 52). Flutter
     * may still be making the view: it is looked for again, for two seconds.
     */
    private fun prepare(
        guest: Guest,
        viewId: Int,
        options: WebViewOptions,
        tries: Int,
        result: MethodChannel.Result,
    ) {
        val engine = engine
        if (this.guest !== guest || engine == null) {
            result.success(false)
            return
        }
        val view = platformView(engine, viewId)
        if (view != null && guest.prepareWebView(view, options)) {
            prepared[viewId] = WeakReference(view)
            result.success(true)
        } else if (tries > 0) {
            main.postDelayed({ prepare(guest, viewId, options, tries - 1, result) }, LOOK_AGAIN_MS)
        } else {
            result.success(false)
        }
    }

    /** The native view Flutter shows for [id], in whichever way Flutter composes it. */
    private fun platformView(
        engine: FlutterEngine,
        id: Int,
    ): View? {
        try {
            engine.platformViewsController.getPlatformViewById(id)?.let { return it }
        } catch (_: Throwable) {
        }
        return try {
            engine.platformViewsController2.getPlatformViewById(id)
        } catch (_: Throwable) {
            // An engine with one way of composing only.
            null
        }
    }

    private fun webOptions(value: Any?): WebViewOptions? {
        val map = value as? Map<*, *> ?: return null
        val origins = (map["allowedOrigins"] as? List<*>)?.filterIsInstance<String>() ?: return null
        return WebViewOptions(allowedOrigins = origins.toSet()) {
            scriptUrl = map["scriptUrl"] as? String
            scriptIntegrity = map["scriptIntegrity"] as? String
            keepDataUrls = map["keepDataUrls"] == true
        }
    }

    @Volatile
    private var hasView = false

    /** Finds the native view that shows this engine and tells the host (rule 20). Main thread. */
    private fun look() {
        val guest = guest ?: return
        val view = activity?.window?.peekDecorView()?.let { find(it) }
        hasView = view != null
        guest.setView(view)
        if (view != null || activity == null || looking) return
        // The activity makes its Flutter view after the plugins are attached to it.
        looking = true
        main.postDelayed({
            looking = false
            if (!hasView) look()
        }, LOOK_AGAIN_MS)
    }

    private fun find(view: View): View? {
        if (view is FlutterView) return if (view.attachedFlutterEngine === engine) view else null
        if (view is ViewGroup) {
            for (index in 0 until view.childCount) find(view.getChildAt(index) ?: continue)?.let { return it }
        }
        return null
    }

    private fun leave() {
        val leaving = guest ?: return
        guest = null
        hasView = false
        prepared.clear()
        leaving.leave()
    }

    private fun annotation(value: Any?): Annotation? {
        val map = value as? Map<*, *> ?: return null
        val text = map["text"] as? String
        return when (map["type"]) {
            "caption" -> Annotation.Caption(text)
            "timelineMarker" -> if (text.isNullOrEmpty()) null else Annotation.TimelineMarker(text)
            else -> null
        }
    }

    private companion object {
        const val TREE = 0
        const val CHANGE = 1
        const val NATIVES = 2
        const val SENSITIVE = 3
        const val NATIVE_TRIES = 20
        const val LOOK_AGAIN_MS = 100L
    }
}
