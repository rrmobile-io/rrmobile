package io.rrmobile.android.upload

import android.app.Application
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.Annotation
import io.rrmobile.android.RecordOptions
import mockwebserver3.Dispatcher
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import mockwebserver3.RecordedRequest
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

/**
 * The uploader with the real recorder, on a device. The backend is a server on the device
 * itself, except in the last test, which sends a recording to the collector service.
 */
class UploaderDeviceTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private val application: Application
        get() = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
    private val server = MockWebServer()
    private val posted = LinkedBlockingQueue<Pair<String, JSONObject>>()
    private val messages = LinkedBlockingQueue<JSONObject>()
    private val errors = CopyOnWriteArrayList<Throwable>()

    @Volatile private var acceptSocket = false

    @Before
    fun startServer() {
        server.dispatcher =
            object : Dispatcher() {
                override fun dispatch(request: RecordedRequest): MockResponse {
                    if (request.method == "GET") {
                        if (!acceptSocket) return MockResponse.Builder().code(404).build()
                        return MockResponse
                            .Builder()
                            .webSocketUpgrade(
                                object : WebSocketListener() {
                                    override fun onMessage(
                                        webSocket: WebSocket,
                                        text: String,
                                    ) {
                                        messages += JSONObject(text)
                                    }

                                    override fun onClosing(
                                        webSocket: WebSocket,
                                        code: Int,
                                        reason: String,
                                    ) {
                                        webSocket.close(1000, null)
                                    }
                                },
                            ).build()
                    }
                    for (line in request.body
                        ?.utf8()
                        .orEmpty()
                        .split("\n")) {
                        posted += request.url.encodedPath to JSONObject(line)
                    }
                    return MockResponse
                        .Builder()
                        .code(200)
                        .body("{\"ok\":true}")
                        .build()
                }
            }
        server.start()
    }

    @After
    fun stop() {
        RRMobileUpload.stop(true)
        server.close()
    }

    private fun show() {
        rule.setContent {
            MaterialTheme {
                Column(Modifier.testTag("screen")) {
                    var count by remember { mutableIntStateOf(0) }
                    Text("Clicked $count times")
                    Button(onClick = { count++ }, modifier = Modifier.testTag("button")) { Text("Click") }
                }
            }
        }
        rule.waitForIdle()
    }

    private fun start(
        serverUrl: String = "http://localhost:${server.port}/recordings/{recordingId}/events/ws",
        includePii: Boolean = false,
        meta: Map<String, Any> = emptyMap(),
    ) {
        val options =
            UploadOptions(serverUrl = serverUrl, publicApiKey = "public_key_test") {
                this.meta = meta
                record =
                    RecordOptions {
                        errorHandler = { errors += it }
                        this.includePii = includePii
                    }
            }
        rule.runOnUiThread { RRMobileUpload.start(application, options) }
    }

    private fun JSONObject.tag(): String? = optJSONObject("data")?.optString("tag", null)

    /** Reads events from [queue] until one matches. */
    private fun <T> until(
        queue: LinkedBlockingQueue<T>,
        seen: MutableList<T>,
        what: String,
        matches: (T) -> Boolean,
    ) {
        while (true) {
            val next = queue.poll(15, TimeUnit.SECONDS) ?: error("Waited for $what, but received only $seen")
            seen += next
            if (matches(next)) return
        }
    }

    @Test
    fun aRecordingReachesTheBackendByPost() {
        show()
        start(includePii = true, meta = mapOf("environment" to "test"))
        val id = RRMobileUpload.getRecordingId()
        RRMobileUpload.addCustomEvent("early", mapOf("step" to 1))

        val seen = ArrayList<Pair<String, JSONObject>>()
        until(posted, seen, "the early custom event") { it.second.tag() == "early" }
        rule.onNodeWithTag("button").performClick()
        rule.waitForIdle()
        RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Clicked"))
        until(posted, seen, "the annotation") { it.second.getInt("type") == 8 }
        RRMobileUpload.stop(false)
        until(posted, seen, "the close event") { it.second.tag() == "close-temporary" }

        assertEquals(emptyList<Throwable>(), errors.toList())
        assertTrue(seen.all { it.first == "/recordings/$id/events" })
        val events = seen.map { it.second }

        val payload = events[0].getJSONObject("data").getJSONObject("payload")
        assertEquals("recording-meta", events[0].tag())
        assertEquals(application.packageName, payload.getString("domain"))
        assertEquals(true, payload.getBoolean("includePii"))
        assertEquals("test", payload.getString("environment"))
        assertTrue(payload.getString("visitor").length == 36)
        assertTrue(payload.getString("timezone").isNotEmpty())
        assertTrue(payload.getInt("screenWidth") > 0)
        assertTrue(payload.getDouble("devicePixelRatio") > 0)

        // Numbered from 0 without a hole; metadata has no number.
        val numbered = events.drop(1)
        assertEquals(numbered.indices.map { it.toLong() }, numbered.map { it.getLong("sequenceId") })
        assertEquals(listOf(4, 2), numbered.take(2).map { it.getInt("type") })
        // The event added before the first snapshot follows it.
        assertEquals("early", numbered[2].tag())
        assertTrue(numbered[2].getLong("timestamp") <= numbered[0].getLong("timestamp"))
        // The click changed the text.
        assertTrue(numbered.any { it.getInt("type") == 3 && it.getJSONObject("data").getInt("source") == 0 })
    }

    @Test
    fun aRecordingStreamsOverTheWebSocket() {
        acceptSocket = true
        show()
        start()
        val seen = ArrayList<JSONObject>()
        until(messages, seen, "the full snapshot") { it.getInt("type") == 2 }
        rule.onNodeWithTag("button").performClick()
        rule.waitForIdle()
        until(messages, seen, "a UI change") { it.getInt("type") == 3 && it.getJSONObject("data").getInt("source") == 0 }
        RRMobileUpload.stop(true)
        until(messages, seen, "the close event") { it.tag() == "close-permanent" }

        assertEquals(emptyList<Throwable>(), errors.toList())
        assertEquals("recording-meta", seen[0].tag())
        assertFalse(seen[0].getJSONObject("data").getJSONObject("payload").has("visitor"))
        assertEquals(seen.indices.drop(1).map { it - 1L }, seen.drop(1).map { it.getLong("sequenceId") })
        assertTrue(posted.isEmpty())
    }

    @Test
    fun theVisitorIsTheSameInTheNextRecording() {
        show()
        val visitors =
            List(2) {
                start(includePii = true)
                rule.waitForIdle()
                val seen = ArrayList<Pair<String, JSONObject>>()
                until(posted, seen, "the metadata") { it.second.tag() == "recording-meta" }
                RRMobileUpload.stop(true)
                until(posted, seen, "the close event") { it.second.tag() == "close-permanent" }
                seen
                    .first { it.second.tag() == "recording-meta" }
                    .second
                    .getJSONObject("data")
                    .getJSONObject("payload")
                    .getString("visitor")
            }
        assertEquals(visitors[0], visitors[1])
    }

    /**
     * Sends a recording to the collector service of this repo. Runs only when its address is given:
     * `-Pandroid.testInstrumentationRunnerArguments.collectorUrl=http://10.0.2.2:4100`.
     */
    @Test
    fun aRecordingReachesTheCollectorService() {
        val collector = InstrumentationRegistry.getArguments().getString("collectorUrl")
        assumeTrue("No collectorUrl argument", collector != null)

        show()
        start(serverUrl = "$collector/recordings/{recordingId}/events/ws", meta = mapOf("source" to "UploaderDeviceTest"))
        val id = RRMobileUpload.getRecordingId()
        rule.waitForIdle()
        repeat(3) {
            rule.onNodeWithTag("button").performClick()
            rule.waitForIdle()
            Thread.sleep(300)
        }
        RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Three clicks"))
        Thread.sleep(500)
        RRMobileUpload.stop(true)

        val client = OkHttpClient()
        var stored: JSONObject? = null
        val deadline = System.currentTimeMillis() + 15_000
        while (System.currentTimeMillis() < deadline) {
            val text =
                client.newCall(Request.Builder().url("$collector/api/recordings/$id").build()).execute().use {
                    if (it.isSuccessful) it.body.string() else null
                }
            if (text != null) stored = JSONObject(text)
            if (stored?.optBoolean("closed", false) == true) break
            Thread.sleep(500)
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
        assertTrue("The collector service has no closed recording $id: $stored", stored?.optBoolean("closed", false) == true)
        android.util.Log.i("rrmobile-uploader-test", "recording $id: $stored")
    }
}
