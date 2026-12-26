package io.rrmobile.android

import io.rrmobile.android.internal.Json
import io.rrmobile.android.internal.web.WebOrigins
import io.rrmobile.android.internal.web.WebPageOptions
import io.rrmobile.android.internal.web.WebPages
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The parts of web view recording that need no device: specs/features/004-web-views.md. */
class WebViewsTest {
    private val errors = ArrayList<Throwable>()

    // Json.read: the page's messages.

    @Test
    fun readsObjectsArraysAndNumbers() {
        val value = Json.read("""{"a":1,"b":2.5,"c":[true,false,null],"d":"x","e":-3e2}""") as Map<*, *>
        assertEquals(listOf("a", "b", "c", "d", "e"), value.keys.toList())
        assertEquals(1L, value["a"])
        assertEquals(2.5, value["b"])
        assertEquals(listOf(true, false, null), value["c"])
        assertEquals("x", value["d"])
        assertEquals(-300.0, value["e"])
    }

    @Test
    fun readsEscapes() {
        assertEquals("a \"b\"\n\\c\u0001é/", Json.read(""""a \"b\"\n\\c\u0001é\/""""))
    }

    @Test
    fun readsWhatItWrites() {
        val value = linkedMapOf("t" to "event", "e" to linkedMapOf("type" to 3L, "list" to listOf(1L, 2.5, "s")))
        assertEquals(value, Json.read(Json.write(value)))
    }

    @Test(expected = IllegalArgumentException::class)
    fun refusesTextAfterTheValue() {
        Json.read("""{"a":1} x""")
    }

    @Test(expected = IllegalArgumentException::class)
    fun refusesAnUnfinishedObject() {
        Json.read("""{"a":""")
    }

    // WebOrigins: allowedOrigins.

    @Test
    fun aFrameIsRecordedOnlyWhenEveryPageAroundItIsListed() {
        val origins = WebOrigins.parse(setOf("https://shop.example.com", "https://*.pay.example.com")).getOrThrow()
        assertTrue(origins.matchesAll(listOf("https://shop.example.com")))
        assertTrue(origins.matchesAll(listOf("https://card.pay.example.com", "https://shop.example.com")))
        // A page of another origin around the frame, at any depth, or an origin the browser does not name.
        assertFalse(origins.matchesAll(listOf("https://other.example.com", "https://shop.example.com")))
        assertFalse(origins.matchesAll(listOf("https://shop.example.com", "null")))
        assertFalse(origins.matchesAll(listOf("https://shop.example.com", 7L)))
        // A frame that names no page around it, or more than any page has.
        assertFalse(origins.matchesAll(emptyList<String>()))
        assertFalse(origins.matchesAll(null))
        assertFalse(origins.matchesAll("https://shop.example.com"))
        assertFalse(origins.matchesAll(List(17) { "https://shop.example.com" }))
    }

    @Test
    fun refusesListsThatCannotBeUsed() {
        assertTrue(WebOrigins.parse(emptySet()).isFailure)
        assertTrue(WebOrigins.parse(setOf("*")).isFailure)
        assertTrue(WebOrigins.parse(setOf("https://shop.example.com/path")).isFailure)
        assertTrue(WebOrigins.parse(setOf("file:///android_asset")).isFailure)
        assertTrue(WebOrigins.parse(setOf("shop.example.com")).isFailure)
        assertTrue(WebOrigins.parse(setOf("https://*")).isFailure)
        assertTrue(WebOrigins.parse(setOf("https://shop.example.com:99999")).isFailure)
    }

    @Test
    fun matchesTheSchemeHostAndPort() {
        val origins = WebOrigins.parse(setOf("https://shop.example.com", "http://localhost:8080")).getOrThrow()
        assertTrue(origins.matches("https://shop.example.com/cart?x=1"))
        assertTrue(origins.matches("https://SHOP.example.com:443/"))
        assertTrue(origins.matches("http://localhost:8080/"))
        assertFalse(origins.matches("http://shop.example.com/"))
        assertFalse(origins.matches("https://shop.example.com:8443/"))
        assertFalse(origins.matches("https://pay.example.com/"))
        assertFalse(origins.matches("http://localhost/"))
        assertFalse(origins.matches("about:blank"))
        assertFalse(origins.matches(null))
    }

    @Test
    fun aStarMatchesSubdomainsOnly() {
        val origins = WebOrigins.parse(setOf("https://*.example.com")).getOrThrow()
        assertTrue(origins.matches("https://shop.example.com/"))
        assertTrue(origins.matches("https://a.b.example.com/"))
        assertFalse(origins.matches("https://example.com/"))
        assertFalse(origins.matches("https://badexample.com/"))
    }

    @Test
    fun readsIpv6Hosts() {
        val origins = WebOrigins.parse(setOf("http://[::1]:3000")).getOrThrow()
        assertTrue(origins.matches("http://[::1]:3000/"))
        assertFalse(origins.matches("http://[::1]:3001/"))
    }

    // WebPageOptions: the start message.

    @Test
    fun regexFlagsBecomeJavaScriptFlags() {
        assertEquals(mapOf("source" to "card", "flags" to "i"), WebPageOptions.regex(Regex("(?i)card")))
        assertEquals(
            mapOf("source" to "a.b", "flags" to "is"),
            WebPageOptions.regex(Regex("a.b", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))),
        )
        assertEquals(mapOf("source" to "x", "flags" to "im"), WebPageOptions.regex(Regex("(?im)x", RegexOption.IGNORE_CASE)))
        // Flags further in stay in the source, which JavaScript cannot compile: the page reports it
        // and masks everything. (The JVM also reports them as options; Android does not.)
        assertEquals("a(?i)b", WebPageOptions.regex(Regex("a(?i)b"))["source"])
    }

    @Test
    fun startCarriesTheRecordingsOptions() {
        val options =
            RecordOptions {
                checkoutEveryNth = 50
                maskAllInputs = false
                maskInputOptions = mapOf(InputKind.Email to true, InputKind.Tel to false)
                maskTextKeywords = listOf("IBAN")
                maskTextPatterns = listOf(Regex("\\d{4}"))
                blockSelector = listOf("ad", Regex("^promo"))
                sampling =
                    Sampling {
                        scroll = 250
                        input = InputSampling.Last
                    }
            }
        val start = Json.read(WebPageOptions.start(options)) as Map<*, *>
        assertEquals("start", start["t"])
        val o = start["o"] as Map<*, *>
        assertEquals(50L, o["checkoutEveryNth"])
        assertNull(o["checkoutEveryNms"])
        assertEquals(false, o["maskAllInputs"])
        assertEquals(listOf("email"), o["maskInputKinds"])
        assertEquals(listOf("iban"), o["maskTextKeywords"])
        assertEquals(listOf(mapOf("source" to "\\d{4}", "flags" to "")), o["maskTextPatterns"])
        assertEquals(listOf("ad", mapOf("source" to "^promo", "flags" to "")), o["blockSelector"])
        assertEquals(mapOf("scroll" to 250L, "input" to "last"), o["sampling"])
    }

    // WebPages: the events of a page.

    private val snapshot = """{"t":"event","e":{"type":2,"data":{"node":{"type":0,"id":1,"childNodes":[
        {"type":2,"id":2,"tagName":"img","attributes":{"src":"https://cdn.example.com/a.png?sig=1","data-testid":"hero"},"childNodes":[]},
        {"type":2,"id":3,"tagName":"IMG","attributes":{"srcset":"https://cdn.example.com/s.png?t=1 1x, https://cdn.example.com/l.png?t=2 2x","id":"thumb"},"childNodes":[]},
        {"type":2,"id":4,"tagName":"div","attributes":{"src":"https://cdn.example.com/not-an-image?x"},"childNodes":[]}
        ]},"initialOffset":{"left":0,"top":0}},"timestamp":5}}"""

    private fun pages(transform: ((String, ViewInfo) -> String?)?) = WebPages(transform) { errors += it }

    @Suppress("UNCHECKED_CAST")
    private fun elements(payload: Map<String, Any?>?): List<Map<String, Any?>> {
        val event = payload!!["event"] as Map<String, Any?>
        val node = (event["data"] as Map<String, Any?>)["node"] as Map<String, Any?>
        return (node["childNodes"] as List<Map<String, Any?>>).map { it["attributes"] as Map<String, Any?> }
    }

    @Test
    fun anEventIsPassedOnWithItsWebView() {
        val payload = pages(null).event(7, """{"t":"event","e":{"type":3,"data":{"source":3,"id":4,"x":0,"y":12},"timestamp":9}}""")
        assertEquals(
            mapOf(
                "id" to 7,
                "event" to mapOf("type" to 3L, "data" to mapOf("source" to 3L, "id" to 4L, "x" to 0L, "y" to 12L), "timestamp" to 9L),
            ),
            payload,
        )
        assertNull(pages(null).event(7, """{"t":"hello"}"""))
        assertEquals(mapOf("id" to 7, "left" to true), pages(null).left(7))
    }

    @Test
    fun imageAddressesGoThroughTheAppsFunction() {
        val seen = ArrayList<String?>()
        val payload =
            pages { url, view ->
                seen += view.identifier
                assertEquals(ViewKind.Image, view.kind)
                url.substringBefore('?')
            }.event(1, snapshot)
        val attributes = elements(payload)
        assertEquals("https://cdn.example.com/a.png", attributes[0]["src"])
        assertEquals("https://cdn.example.com/s.png 1x, https://cdn.example.com/l.png 2x", attributes[1]["srcset"])
        assertEquals("https://cdn.example.com/not-an-image?x", attributes[2]["src"])
        assertEquals(listOf("hero", "thumb", "thumb"), seen)
    }

    @Test
    fun noAddressWhenTheFunctionGivesNoneOrFails() {
        val payload = pages { url, _ -> if (url.contains("a.png")) null else error("broken") }.event(1, snapshot)
        val attributes = elements(payload)
        assertEquals("", attributes[0]["src"])
        assertEquals("", attributes[1]["srcset"])
        assertEquals(2, errors.size)
    }

    @Test
    @Suppress("UNCHECKED_CAST")
    fun aLaterChangeKnowsItsElement() {
        val seen = ArrayList<String?>()
        val pages =
            pages { url, view ->
                seen += view.identifier
                "changed:$url"
            }
        pages.event(1, snapshot)
        seen.clear()
        val payload =
            pages.event(
                1,
                """{"t":"event","e":{"type":3,"data":{"source":0,"texts":[],"removes":[],"adds":[
                {"parentId":1,"nextId":null,"node":{"type":2,"id":9,"tagName":"source","attributes":{"src":"v.mp4"},"childNodes":[]}}],
                "attributes":[{"id":2,"attributes":{"src":"b.png","data-testid":"banner"}},{"id":4,"attributes":{"src":"c"}}]},"timestamp":6}}""",
            )
        val data = (payload!!["event"] as Map<String, Any?>)["data"] as Map<String, Any?>
        val added = ((data["adds"] as List<Map<String, Any?>>)[0]["node"] as Map<String, Any?>)["attributes"] as Map<String, Any?>
        val changes = data["attributes"] as List<Map<String, Any?>>
        assertEquals("changed:v.mp4", added["src"])
        assertEquals("changed:b.png", (changes[0]["attributes"] as Map<String, Any?>)["src"])
        assertEquals("c", (changes[1]["attributes"] as Map<String, Any?>)["src"])
        assertEquals(listOf(null, "banner"), seen)
    }
}
