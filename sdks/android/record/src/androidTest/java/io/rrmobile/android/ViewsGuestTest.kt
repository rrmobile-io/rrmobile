@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.os.Build
import android.util.Base64
import android.view.View
import android.view.ViewGroup
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.webkit.WebViewFeature
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestHost
import io.rrmobile.android.guest.GuestListener
import io.rrmobile.android.guest.GuestNativeView
import io.rrmobile.android.guest.RRMobileGuestApi
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.ByteArrayInputStream
import java.security.MessageDigest
import java.util.concurrent.CopyOnWriteArrayList

/**
 * The view of a guest among Android Views (feature spec 012; specs/platforms/android.md, "A
 * guest"). A plain view stands for the one Flutter draws into, and the test is its guest.
 */
@RunWith(AndroidJUnit4::class)
class ViewsGuestTest : ViewsRecorderTest() {
    private var guest: Guest? = null

    @After
    fun leave() {
        rule.runOnUiThread { guest?.leave() }
    }

    /**
     * Joins as a guest that draws into [view]. As a real guest does, it hands over its subtree,
     * with one text, each time a recording starts.
     */
    private fun join(view: View): Guest {
        var joined: Guest? = null
        rule.runOnUiThread {
            val made =
                GuestHost.join(
                    object : GuestListener {
                        override fun onRecording(options: Map<String, Any?>?) {
                            val guest = joined ?: return
                            if (options != null) guest.tree(subtree(guest.idBase), "material")
                        }

                        override fun onTreeWanted() = Unit
                    },
                )
            made.setView(view)
            joined = made
        }
        return joined!!.also { guest = it }
    }

    private fun subtree(base: Long): Map<String, Any?> =
        linkedMapOf(
            "id" to base + 1,
            "type" to "view",
            "x" to 0,
            "y" to 0,
            "width" to 120,
            "height" to 80,
            "children" to
                listOf(
                    linkedMapOf(
                        "id" to base + 2,
                        "type" to "text",
                        "x" to 8,
                        "y" to 8,
                        "width" to 100,
                        "height" to 20,
                        "text" to "Drawn by the guest",
                    ),
                ),
        )

    private fun screen(
        context: Context,
        mark: (View) -> Unit = {},
    ): LinearLayout {
        val column = column(context, text(context, "title", "Native title"))
        val wrap = LinearLayout(context).named("wrap")
        wrap.addView(box(context, "stage", Color.WHITE, 120f, 80f))
        column.addView(wrap)
        mark(wrap)
        return column
    }

    @Test
    fun theSubtreeOfAGuestIsUnderItsView() {
        val shown = showView { screen(it) }
        val base = join(stage(shown)).idBase
        val all = recorded("views-guest")
        val stage = all.tagged("stage")
        assertEquals("view", stage["type"])
        val root = children(stage).single()
        assertEquals(base + 1, (root["id"] as Number).toLong())
        assertEquals("Drawn by the guest", children(root).single()["text"])
        // What the host reads itself is beside it, with IDs of its own.
        assertEquals("Native title", all.tagged("title")["text"])
        assertTrue((all.tagged("title")["id"] as Number).toLong() < base)
    }

    @Test
    fun aMaskAroundAGuestsViewHidesWhatTheGuestShows() {
        val shown = showView { context -> screen(context) { it.rrMask() } }
        join(stage(shown))
        val all = recorded("views-guest-mask")
        val stage = all.tagged("stage")
        // The mask does not reach what the guest read, so nothing of the guest is recorded.
        assertEquals("placeholder", stage["type"])
        assertEquals("flutter", stage["label"])
        assertNull(stage["children"])
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
        // Nor is what the guest hands over from now on.
        val before = events.size
        val base = guest!!.idBase
        rule.runOnUiThread {
            guest!!.change(
                linkedMapOf(
                    "source" to 0,
                    "removes" to emptyList<Any?>(),
                    "adds" to emptyList<Any?>(),
                    "texts" to listOf(linkedMapOf("id" to base + 2, "value" to "Changed by the guest")),
                    "attributes" to emptyList<Any?>(),
                ),
            )
        }
        val after = again("views-guest-mask-again")
        assertEquals("placeholder", after.tagged("stage")["type"])
        for (event in events.drop(before)) assertFalse(event.toJson().contains("by the guest"))
    }

    @Test
    fun anIgnoreOnAGuestsViewHidesItToo() {
        val shown = showView { screen(it) }
        val stage = stage(shown)
        rule.runOnUiThread { stage.rrIgnore() }
        join(stage)
        val all = recorded("views-guest-ignore")
        assertEquals("placeholder", all.tagged("stage")["type"])
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
    }

    @Test
    fun aBlockOnAGuestsViewIsABlock() {
        val shown = showView { screen(it) }
        val stage = stage(shown)
        rule.runOnUiThread { stage.rrBlock() }
        join(stage)
        recorded("views-guest-block")
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
        assertTrue(events[1].toJson().contains("\"blocked\""))
    }

    // Native views inside what the guest shows (rules 31 to 36).

    /** The guest's view with a native text inside it, as Flutter holds a platform view. */
    private fun screenWithNative(context: Context): LinearLayout {
        val column = column(context, text(context, "title", "Native title"))
        val wrap = LinearLayout(context).named("wrap")
        val stage = FrameLayout(context).named("stage")
        stage.layoutParams = ViewGroup.LayoutParams(px(160f), px(80f))
        val label = text(context, "label", "Drawn by a native view")
        label.layoutParams = FrameLayout.LayoutParams(px(160f), px(40f))
        stage.addView(label)
        wrap.addView(stage)
        column.addView(wrap)
        return column
    }

    /** A guest whose subtree has a wireframe for a native view, empty: the host fills it. */
    private fun joinWithNative(
        view: View,
        native: String = "view",
    ): Guest {
        var joined: Guest? = null
        rule.runOnUiThread {
            val made =
                GuestHost.join(
                    object : GuestListener {
                        override fun onRecording(options: Map<String, Any?>?) {
                            val guest = joined ?: return
                            if (options == null) return
                            val base = guest.idBase
                            guest.tree(
                                linkedMapOf(
                                    "id" to base + 1,
                                    "type" to "view",
                                    "x" to 0,
                                    "y" to 0,
                                    "width" to 160,
                                    "height" to 80,
                                    "children" to
                                        listOf(
                                            linkedMapOf(
                                                "id" to base + 2,
                                                "type" to native,
                                                "x" to 0,
                                                "y" to 0,
                                                "width" to 160,
                                                "height" to 40,
                                            ),
                                            linkedMapOf(
                                                "id" to base + 3,
                                                "type" to "text",
                                                "x" to 8,
                                                "y" to 48,
                                                "width" to 100,
                                                "height" to 20,
                                                "text" to "Drawn by the guest",
                                            ),
                                        ),
                                ),
                                "material",
                            )
                        }

                        override fun onTreeWanted() = Unit
                    },
                )
            made.setView(view)
            joined = made
        }
        return joined!!.also { guest = it }
    }

    @Test
    fun aNativeViewInsideAGuestIsReadByTheHostIntoTheGuestsWireframe() {
        val shown = showView { screenWithNative(it) }
        val stage = stage(shown) as FrameLayout
        val label = stage.getChildAt(0) as TextView
        val guest = joinWithNative(stage)
        val base = guest.idBase
        rule.runOnUiThread { guest.setNativeViews(listOf(GuestNativeView(base + 2, label))) }
        val all = recorded("views-guest-native")
        val anchor = all.single { (it["id"] as Number).toLong() == base + 2 }
        val native = children(anchor).single()
        assertEquals("Drawn by a native view", native["text"])
        assertEquals("label", native["identifier"])
        assertTrue((native["id"] as Number).toLong() < base)
        // At the start of the guest's wireframe, which has the native view's box.
        assertEquals(0f, (native["x"] as Number).toFloat(), 0.01f)
        // It is recorded once: the host reads nothing else inside the guest's view.
        assertEquals(1, all.count { it["text"] == "Drawn by a native view" })
        // What changes inside it is a UI change of the host's.
        rule.runOnUiThread { label.text = "Changed natively" }
        waitFor("the native text to change") {
            incremental(0).any { data -> (data["texts"] as List<*>).any { (it as Map<*, *>)["value"] == "Changed natively" } }
        }
        // The guest's markers around it hold inside it (rule 35).
        rule.runOnUiThread { guest.setNativeViews(listOf(GuestNativeView(base + 2, label, mask = true))) }
        val masked = again("views-guest-native-masked")
        val text = children(masked.single { (it["id"] as Number).toLong() == base + 2 }).single()["text"] as String
        assertFalse(text.contains("Changed"))
        assertEquals("Changed natively".length, text.length)
        // No longer named: taken out, and the guest's wireframe stays.
        rule.runOnUiThread { guest.setNativeViews(emptyList()) }
        val after = again("views-guest-native-gone")
        assertTrue(children(after.single { (it["id"] as Number).toLong() == base + 2 }).isEmpty())
        assertFalse(events.last().toJson().contains("natively"))
    }

    @Test
    fun aNativeViewOfAHiddenGuestIsNotRead() {
        val shown = showView { screenWithNative(it) }
        val stage = stage(shown) as FrameLayout
        rule.runOnUiThread { stage.rrMask() }
        val guest = joinWithNative(stage)
        rule.runOnUiThread { guest.setNativeViews(listOf(GuestNativeView(guest.idBase + 2, stage.getChildAt(0)))) }
        val all = recorded("views-guest-native-hidden")
        assertEquals("placeholder", all.tagged("stage")["type"])
        assertFalse(events[1].toJson().contains("Drawn by a native view"))
    }

    // A web view the guest has recorded before it names it (rule 52).

    /** Stands in for rrweb: when it is started it sends one event, which names its page. */
    private val library =
        """
        window.rrwebRecord = { record: function (o) {
          o.emit({ type: 4, data: { href: location.href, width: 300, height: 200 }, timestamp: 1 });
          return function () {};
        } };
        """.trimIndent()

    private fun webPayloads(): List<Map<*, *>> =
        events.filter { it.type == 6 && it.data["plugin"] == "rrmobile/web@1" }.mapNotNull { it.data["payload"] as? Map<*, *> }

    @Test
    fun aWebViewTheGuestPreparesIsRecordedFromThePageItLoadsNext() {
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER))
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT))
        val asked = CopyOnWriteArrayList<String>()
        val shown = showView { screenWithNative(it) }
        val stage = stage(shown) as FrameLayout
        var web: WebView? = null
        rule.runOnUiThread {
            stage.removeAllViews()
            web =
                WebView(stage.context).apply {
                    settings.javaScriptEnabled = true
                    webViewClient =
                        object : WebViewClient() {
                            override fun shouldInterceptRequest(
                                view: WebView,
                                request: WebResourceRequest,
                            ): WebResourceResponse {
                                asked += request.url.toString()
                                val script = request.url.toString() == "https://cdn.example.com/rrweb.js"
                                return WebResourceResponse(
                                    if (script) "text/javascript" else "text/plain",
                                    "utf-8",
                                    200,
                                    "OK",
                                    mapOf("Access-Control-Allow-Origin" to "*"),
                                    ByteArrayInputStream((if (script) library else "").toByteArray()),
                                )
                            }
                        }
                    layoutParams = FrameLayout.LayoutParams(px(160f), px(40f))
                }
            stage.addView(web)
        }
        val options =
            WebViewOptions(allowedOrigins = setOf("https://shop.example.com")) {
                scriptUrl = "https://cdn.example.com/rrweb.js"
                scriptIntegrity =
                    "sha384-" + Base64.encodeToString(MessageDigest.getInstance("SHA-384").digest(library.toByteArray()), Base64.NO_WRAP)
            }
        val guest = joinWithNative(stage, native = "web")
        val base = guest.idBase
        // No recording yet, and the guest has not named the web view: its pages are recorded from now on.
        rule.runOnUiThread {
            assertTrue(guest.prepareWebView(web!!, options))
            web!!.loadDataWithBaseURL("https://shop.example.com/", "<body>shop</body>", "text/html", "utf-8", null)
        }
        // The page is loaded, and waits: it loads the script when a recording starts it.
        Thread.sleep(1000)
        assertFalse("https://cdn.example.com/rrweb.js" in asked)
        recorded("views-guest-web-prepared")
        waitFor("the page to be started") { "https://cdn.example.com/rrweb.js" in asked }
        // The page was started, and what it sent waits: no wireframe is known for it. The host
        // waits two seconds for the guest to name it, so the test names it well before.
        RRMobile.takeFullSnapshot()
        settle()
        assertEquals(emptyList<Map<*, *>>(), webPayloads())
        // The guest names it: the page that was loaded before is in the recording, with the guest's ID.
        rule.runOnUiThread { guest.setNativeViews(listOf(GuestNativeView(base + 2, web!!, web = options))) }
        waitFor("the page's event") {
            RRMobile.takeFullSnapshot()
            webPayloads().any { it["event"] != null }
        }
        assertTrue(webPayloads().all { (it["id"] as Number).toLong() == base + 2 })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aPreparedWebViewTheGuestNeverNamesIsNotRecorded() {
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER))
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT))
        val shown = showView { screenWithNative(it) }
        val stage = stage(shown) as FrameLayout
        var web: WebView? = null
        rule.runOnUiThread {
            stage.removeAllViews()
            web =
                WebView(stage.context).apply {
                    settings.javaScriptEnabled = true
                    webViewClient =
                        object : WebViewClient() {
                            override fun shouldInterceptRequest(
                                view: WebView,
                                request: WebResourceRequest,
                            ): WebResourceResponse {
                                val script = request.url.toString() == "https://cdn.example.com/rrweb.js"
                                return WebResourceResponse(
                                    if (script) "text/javascript" else "text/plain",
                                    "utf-8",
                                    200,
                                    "OK",
                                    mapOf("Access-Control-Allow-Origin" to "*"),
                                    ByteArrayInputStream((if (script) library else "").toByteArray()),
                                )
                            }
                        }
                }
            stage.addView(web)
        }
        val options =
            WebViewOptions(allowedOrigins = setOf("https://shop.example.com")) {
                scriptUrl = "https://cdn.example.com/rrweb.js"
                scriptIntegrity =
                    "sha384-" + Base64.encodeToString(MessageDigest.getInstance("SHA-384").digest(library.toByteArray()), Base64.NO_WRAP)
            }
        val guest = joinWithNative(stage)
        rule.runOnUiThread { assertTrue(guest.prepareWebView(web!!, options)) }
        recorded("views-guest-web-unnamed")
        rule.runOnUiThread { web!!.loadDataWithBaseURL("https://shop.example.com/", "<body>shop</body>", "text/html", "utf-8", null) }
        // Past the two seconds the host waits for the guest to name it.
        repeat(8) {
            Thread.sleep(400)
            RRMobile.takeFullSnapshot()
            settle()
        }
        assertEquals(emptyList<Map<*, *>>(), webPayloads())
        // The guest forgets it: the web view is no longer recorded at all.
        rule.runOnUiThread { guest.forgetWebView(web!!) }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aWebViewTheGuestNamesAgainIsRecordedWithNoNewLoad() {
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER))
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT))
        val shown = showView { screenWithNative(it) }
        val stage = stage(shown) as FrameLayout
        var web: WebView? = null
        rule.runOnUiThread {
            stage.removeAllViews()
            web =
                WebView(stage.context).apply {
                    settings.javaScriptEnabled = true
                    webViewClient =
                        object : WebViewClient() {
                            override fun shouldInterceptRequest(
                                view: WebView,
                                request: WebResourceRequest,
                            ): WebResourceResponse {
                                val script = request.url.toString() == "https://cdn.example.com/rrweb.js"
                                return WebResourceResponse(
                                    if (script) "text/javascript" else "text/plain",
                                    "utf-8",
                                    200,
                                    "OK",
                                    mapOf("Access-Control-Allow-Origin" to "*"),
                                    ByteArrayInputStream((if (script) library else "").toByteArray()),
                                )
                            }
                        }
                    layoutParams = FrameLayout.LayoutParams(px(160f), px(40f))
                }
            stage.addView(web)
        }
        val options =
            WebViewOptions(allowedOrigins = setOf("https://shop.example.com")) {
                scriptUrl = "https://cdn.example.com/rrweb.js"
                scriptIntegrity =
                    "sha384-" + Base64.encodeToString(MessageDigest.getInstance("SHA-384").digest(library.toByteArray()), Base64.NO_WRAP)
            }
        val guest = joinWithNative(stage, native = "web")
        val named = listOf(GuestNativeView(guest.idBase + 2, web!!, web = options))
        rule.runOnUiThread {
            guest.setNativeViews(named)
            web!!.loadDataWithBaseURL("https://shop.example.com/", "<body>shop</body>", "text/html", "utf-8", null)
        }
        recorded("views-guest-web-again")

        fun starts() = webPayloads().count { it["event"] != null }

        fun ends() = webPayloads().count { it["left"] == true }
        waitFor("the page's first event") {
            RRMobile.takeFullSnapshot()
            starts() == 1
        }
        // Another page covers it: the page is no longer recorded, and the recording says so.
        rule.runOnUiThread { guest.setNativeViews(emptyList()) }
        waitFor("the page to be left") { ends() == 1 }
        RRMobile.takeFullSnapshot()
        settle()
        assertEquals(1, starts())
        // It is back, on the page it had loaded: that page begins anew.
        rule.runOnUiThread { guest.setNativeViews(named) }
        waitFor("the page's event after it is back") {
            RRMobile.takeFullSnapshot()
            starts() == 2
        }
        assertTrue(webPayloads().all { (it["id"] as Number).toLong() == guest.idBase + 2 })
        assertEquals(1, ends())
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aMarkTheGuestSpeaksForDoesNotHideWhatItShows() {
        // Android marks a view as sensitive from Android 15 on.
        assumeTrue(Build.VERSION.SDK_INT >= 35)
        val shown = showView { screen(it) }
        val stage = stage(shown)
        val guest = join(stage)
        rule.runOnUiThread {
            guest.setSensitiveContent(true)
            stage.contentSensitivity = View.CONTENT_SENSITIVITY_SENSITIVE
        }
        assertEquals("view", recorded("views-guest-sensitive").tagged("stage")["type"])
        // The guest shows no such content any more, and the view is still marked: that is the app's own mark.
        rule.runOnUiThread { guest.setSensitiveContent(false) }
        again("views-guest-sensitive-ending")
        Thread.sleep(1_100)
        assertEquals("placeholder", again("views-guest-sensitive-app").tagged("stage")["type"])
    }

    /** The view the guest draws into: the only child of the wrapper. */
    private fun stage(shown: LinearLayout): View = (shown.getChildAt(1) as LinearLayout).getChildAt(0)
}
