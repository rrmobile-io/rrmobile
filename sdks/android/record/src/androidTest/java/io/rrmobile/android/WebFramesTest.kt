package io.rrmobile.android

import android.util.Base64
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.foundation.layout.size
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.webkit.WebViewFeature
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.ByteArrayInputStream
import java.security.MessageDigest
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Which frames of a recorded web view are started (feature spec 004, rule 4). Every page is made up and
 * comes from the test, so nothing is loaded from the network. A script stands in for rrweb: when it
 * is started, it asks for an address that names its page's host, which the test sees.
 */
@RunWith(AndroidJUnit4::class)
class WebFramesTest : RecorderTest() {
    private val asked = CopyOnWriteArrayList<String>()
    private val started = CopyOnWriteArrayList<String>()
    private var webView: WebView? = null

    private val library =
        """
        window.rrwebRecord = { record: function (o) {
          new Image().src = 'https://cdn.example.com/started?' + location.host;
          o.emit({ type: 4, data: { href: location.href, width: 300, height: 200 }, timestamp: 1 });
          return function () {};
        } };
        """.trimIndent()

    private val pages =
        mapOf(
            "https://shop.example.com/direct" to """<body>shop<iframe src="https://pay.example.com/inner"></iframe></body>""",
            "https://shop.example.com/nested" to """<body>shop<iframe src="https://other.example.com/middle"></iframe></body>""",
            "https://other.example.com/middle" to """<body>other<iframe src="https://pay.example.com/inner"></iframe></body>""",
            "https://other.example.com/top" to """<body>other<iframe src="https://pay.example.com/inner"></iframe></body>""",
            "https://pay.example.com/inner" to "<body>pay</body>",
        )

    @Test
    fun aFrameOfAListedOriginInsideAListedPageIsStarted() {
        open("https://shop.example.com/direct")
        waitFor("the page and its frame to start") { started.containsAll(listOf("shop.example.com", "pay.example.com")) }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aFrameWithAPageThatIsNotListedAroundItIsNotStarted() {
        open("https://shop.example.com/nested")
        waitFor("the page to start") { "shop.example.com" in started }
        waitFor("the inner frame to load") { "https://pay.example.com/inner" in asked }
        Thread.sleep(1500)
        assertFalse("the frame inside a page that is not listed was started", "pay.example.com" in started)

        // The same frame, when the page that is not listed is the top one.
        asked.clear()
        rule.runOnUiThread { webView!!.loadUrl("https://other.example.com/top") }
        waitFor("the inner frame to load again") { "https://pay.example.com/inner" in asked }
        Thread.sleep(1500)
        assertFalse("the frame inside a top page that is not listed was started", "pay.example.com" in started)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /** specs/platforms/android.md#web-views, rule 6: such a page has the URL `about:blank`. */
    @Test
    fun aPageFromAStringWithAListedBaseUrlStaysRecordedUntilTheWebViewGoesElsewhere() {
        open(null)
        rule.runOnUiThread {
            webView!!.loadDataWithBaseURL("https://shop.example.com/", "<body>shop</body>", "text/html", "utf-8", null)
        }
        waitFor("the page to start") { "shop.example.com" in started }
        waitFor("the page's event") { webPayloads().any { it["event"] != null } }
        // Readings of the UI look at the web view's URL.
        repeat(3) {
            RRMobile.takeFullSnapshot()
            settle()
        }
        assertFalse("the page left while it was showing", webPayloads().any { it["left"] == true })

        rule.runOnUiThread { webView!!.loadUrl("https://other.example.com/top") }
        waitFor("the page that is not listed to load") { "https://other.example.com/top" in asked }
        waitFor("the page to leave") {
            RRMobile.takeFullSnapshot()
            webPayloads().any { it["left"] == true }
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    private fun webPayloads(): List<Map<*, *>> =
        events.filter { it.type == 6 && it.data["plugin"] == "rrmobile/web@1" }.mapNotNull { it.data["payload"] as? Map<*, *> }

    private fun open(url: String?) {
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER))
        assumeTrue(WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT))
        val integrity =
            "sha384-" +
                Base64.encodeToString(
                    MessageDigest.getInstance("SHA-384").digest(library.toByteArray()),
                    Base64.NO_WRAP,
                )
        show {
            AndroidView(
                {
                    WebView(it).apply {
                        settings.javaScriptEnabled = true
                        webViewClient = Pages()
                        RRMobile.recordWebView(
                            this,
                            WebViewOptions(
                                allowedOrigins = setOf("https://shop.example.com", "https://pay.example.com"),
                            ) {
                                scriptUrl = "https://cdn.example.com/rrweb.js"
                                scriptIntegrity = integrity
                            },
                        )
                        webView = this
                    }
                },
                Modifier.size(200.dp),
            )
        }
        record()
        if (url != null) rule.runOnUiThread { webView!!.loadUrl(url) }
    }

    /** Answers every request itself. */
    private inner class Pages : WebViewClient() {
        override fun shouldInterceptRequest(
            view: WebView,
            request: WebResourceRequest,
        ): WebResourceResponse {
            val url = request.url.toString()
            asked += url
            val page = pages[url]
            return when {
                page != null -> {
                    response("text/html", page)
                }

                url == "https://cdn.example.com/rrweb.js" -> {
                    response("text/javascript", library)
                }

                url.startsWith("https://cdn.example.com/started?") -> {
                    started += url.substringAfter('?')
                    response("text/plain", "")
                }

                else -> {
                    response("text/plain", "")
                }
            }
        }

        private fun response(
            type: String,
            text: String,
        ) = WebResourceResponse(
            type,
            "utf-8",
            200,
            "OK",
            mapOf("Access-Control-Allow-Origin" to "*"),
            ByteArrayInputStream(text.toByteArray()),
        )
    }
}
