package io.rrmobile.kmp.upload

import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.server.application.install
import io.ktor.server.cio.CIO
import io.ktor.server.engine.embeddedServer
import io.ktor.server.request.httpMethod
import io.ktor.server.request.receive
import io.ktor.server.response.header
import io.ktor.server.response.respond
import io.ktor.server.routing.get
import io.ktor.server.routing.post
import io.ktor.server.routing.routing
import io.ktor.server.websocket.WebSockets
import io.ktor.server.websocket.webSocket
import io.ktor.websocket.Frame
import io.ktor.websocket.readText
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.upload.internal.KtorNetwork
import io.rrmobile.kmp.upload.internal.Platform
import io.rrmobile.kmp.upload.internal.RecorderPort
import io.rrmobile.kmp.upload.internal.Timing
import io.rrmobile.kmp.upload.internal.Uploader
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import java.util.concurrent.CopyOnWriteArrayList
import java.util.zip.GZIPInputStream
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** What is really sent: Ktor's client, as the desktop uses it, against a backend on this machine. */
class NetworkTest {
    private class Request(
        val method: String,
        val path: String,
        val contentType: String?,
        val authorization: String?,
        val cookie: String?,
        val body: String,
        val encoding: String?,
        /** How many bytes the body had on its way. */
        val sent: Int,
    )

    private val requests = CopyOnWriteArrayList<Request>()
    private val messages = CopyOnWriteArrayList<String>()
    private val tokens = CopyOnWriteArrayList<String?>()

    /** What the backend says to every message on the socket, when anything. */
    @Volatile
    private var reply: String? = null

    private var port = 0
    private val client = desktopClient()

    private val server =
        embeddedServer(CIO, port = 0, host = "127.0.0.1") {
            install(WebSockets)
            routing {
                suspend fun io.ktor.server.routing.RoutingContext.note() {
                    val headers = call.request.headers
                    val encoding = headers[HttpHeaders.ContentEncoding]
                    val sent = call.receive<ByteArray>()
                    val body = if (encoding == "gzip") GZIPInputStream(sent.inputStream()).readBytes() else sent
                    requests +=
                        Request(
                            call.request.httpMethod.value,
                            call.request.local.uri,
                            headers[HttpHeaders.ContentType],
                            headers[HttpHeaders.Authorization],
                            headers[HttpHeaders.Cookie],
                            body.decodeToString(),
                            encoding,
                            sent.size,
                        )
                }
                post("/recordings/{id}/events") {
                    note()
                    call.response.header(HttpHeaders.SetCookie, "session=1; Path=/")
                    call.respond(HttpStatusCode.NoContent)
                }
                // A backend that takes requests and has no WebSocket.
                post("/plain/{id}/events") {
                    note()
                    call.respond(HttpStatusCode.NoContent)
                }
                get("/landed") {
                    note()
                    call.respond(HttpStatusCode.OK)
                }
                post("/refuse/{id}/events") {
                    note()
                    call.respond(HttpStatusCode.Forbidden)
                }
                // 307 keeps the request as it is; 302 turns it into a GET.
                post("/same/{id}/events") {
                    note()
                    call.response.header(HttpHeaders.Location, "/recordings/${call.parameters["id"]}/events")
                    call.respond(HttpStatusCode.TemporaryRedirect)
                }
                post("/other/{id}/events") {
                    note()
                    // Another host name for the same machine: another origin.
                    call.response.header(HttpHeaders.Location, "http://localhost:$port/recordings/${call.parameters["id"]}/events")
                    call.respond(HttpStatusCode.TemporaryRedirect)
                }
                post("/found/{id}/events") {
                    note()
                    call.response.header(HttpHeaders.Location, "/landed")
                    call.respond(HttpStatusCode.Found)
                }
                post("/loop/{id}/events") {
                    note()
                    call.response.header(HttpHeaders.Location, "/loop/${call.parameters["id"]}/events")
                    call.respond(HttpStatusCode.TemporaryRedirect)
                }
                webSocket("/recordings/{id}/events/ws") {
                    tokens += call.request.queryParameters["token"]
                    for (frame in incoming) {
                        if (frame !is Frame.Text) continue
                        messages += frame.readText()
                        reply?.let { send(Frame.Text(it)) }
                    }
                }
            }
        }

    @BeforeTest
    fun startServer() {
        server.start()
        port =
            runBlocking {
                server.engine
                    .resolvedConnectors()
                    .first()
                    .port
            }
    }

    @AfterTest
    fun stopServer() {
        client.close()
        server.stop(0, 0)
    }

    private fun network(redirects: AllowedRedirects = AllowedRedirects.ANY) = KtorNetwork({ client }, redirects)

    @Test
    fun aPostCarriesTheKeyAndTheEventsAndNoCookie() =
        runBlocking {
            val network = network()
            val address = "http://127.0.0.1:$port/recordings/abc/events"
            assertEquals(204, network.post(address, "public_key_1", "{\"a\":1}\n{\"b\":\"ü\"}").status)
            // The backend set a cookie. It is not stored and not sent.
            assertEquals(204, network.post(address, "public_key_1", "{}").status)
            assertEquals(2, requests.size)
            val first = requests[0]
            assertEquals("POST", first.method)
            assertEquals("application/x-ndjson", first.contentType)
            assertEquals("Bearer public_key_1", first.authorization)
            assertEquals("{\"a\":1}\n{\"b\":\"ü\"}", first.body)
            assertNull(requests[1].cookie)
            assertEquals(403, network.post("http://127.0.0.1:$port/refuse/abc/events", "public_key_1", "{}").status)
        }

    @Test
    fun redirectsAreFollowedAsTheOptionSays() =
        runBlocking {
            val same = "http://127.0.0.1:$port/same/abc/events"
            val other = "http://127.0.0.1:$port/other/abc/events"
            // Any: both are followed, and the key goes only to the host that was asked.
            assertEquals(204, network().post(same, "key", "{}").status)
            assertEquals(listOf("/same/abc/events", "/recordings/abc/events"), requests.map { it.path })
            assertEquals("Bearer key", requests[1].authorization)
            assertEquals("{}", requests[1].body)
            requests.clear()
            assertEquals(204, network().post(other, "key", "{}").status)
            assertEquals("Bearer key", requests[0].authorization)
            assertNull(requests[1].authorization)
            assertEquals("{}", requests[1].body)
            requests.clear()
            // Same host: the redirect to another host is the answer, and it is no success.
            assertEquals(204, network(AllowedRedirects.SAME_HOST).post(same, "key", "{}").status)
            assertEquals(307, network(AllowedRedirects.SAME_HOST).post(other, "key", "{}").status)
            assertEquals(3, requests.size)
            requests.clear()
            // None: no redirect is followed.
            assertEquals(307, network(AllowedRedirects.NONE).post(same, "key", "{}").status)
            assertEquals(1, requests.size)
            requests.clear()
            // A 302 goes on as a GET without the events, as in a browser.
            assertEquals(200, network().post("http://127.0.0.1:$port/found/abc/events", "key", "{}").status)
            assertEquals(listOf("POST", "GET"), requests.map { it.method })
            assertEquals("", requests[1].body)
            requests.clear()
            // A backend that redirects in a circle is given up on.
            assertEquals(307, network().post("http://127.0.0.1:$port/loop/abc/events", "key", "{}").status)
            assertEquals(21, requests.size)
        }

    @Test
    fun aCompressedPostSaysSoAndHoldsTheSameEvents() =
        runBlocking {
            val body = List(20_000) { """{"a":"ü and words"}""" }.joinToString("\n")
            // The header goes with the events, also through a redirect, and not with the GET of a 302.
            assertEquals(204, network().post("http://127.0.0.1:$port/same/abc/events", "key", body, compressed = true).status)
            assertEquals(200, network().post("http://127.0.0.1:$port/found/abc/events", "key", body, compressed = true).status)
            assertEquals(listOf("gzip", "gzip", "gzip", null), requests.map { it.encoding })
            for (request in requests.take(3)) {
                assertEquals(body, request.body)
                assertTrue(request.sent < 10_000, "${request.sent}")
                assertEquals("application/x-ndjson", request.contentType)
            }
            assertEquals("", requests.last().body)
        }

    @Test
    fun aSocketCarriesOneEventPerMessage() =
        runBlocking {
            reply = """{"type":"error","message":"no"}"""
            val socket = network().open("ws://127.0.0.1:$port/recordings/abc/events/ws?token=public_key_1")
            socket.send("""{"a":1}""")
            socket.send("""{"b":2}""")
            repeat(2) { assertEquals("""{"type":"error","message":"no"}""", withTimeout(5_000) { socket.receive() }) }
            socket.close()
            await { messages.size == 2 }
            assertEquals(listOf("""{"a":1}""", """{"b":2}"""), messages.toList())
            assertEquals(listOf<String?>("public_key_1"), tokens.toList())
            assertNull(withTimeout(5_000) { socket.receive() })
        }

    private class Recorder : RecorderPort {
        override fun addCustomEvent(
            tag: String,
            payload: Any?,
        ) = Unit

        override fun addAnnotation(annotation: io.rrmobile.kmp.Annotation) = Unit

        override fun takeFullSnapshot() = Unit
    }

    /** The whole uploader on its real thread, with short waits. */
    private fun uploader(
        scope: CoroutineScope,
        log: MutableList<String>,
    ) = Uploader(scope, { KtorNetwork({ client }, it) }, Recorder(), Timing(leastWait = 1, reconnectFirst = 100), log = { log += it })

    private fun run(
        path: String,
        block: suspend (emit: (Event, Boolean) -> Unit, uploader: Uploader, log: List<String>) -> Unit,
    ) = runBlocking {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default.limitedParallelism(1))
        val log = CopyOnWriteArrayList<String>()
        val uploader = uploader(scope, log)
        var emit: ((Event, Boolean) -> Unit)? = null
        val options =
            UploadOptions("http://127.0.0.1:$port/$path/{recordingId}/events/ws", "public_key_1") {
                record = RecordOptions()
                sendInterval = 200
            }
        uploader.start(options, Platform({ "en-US" }, { emptyMap() })) { _, to ->
            emit = to
            return@start {}
        }
        try {
            block(emit!!, uploader, log)
        } finally {
            scope.cancel()
        }
    }

    @Test
    fun aRecordingGoesOverTheSocket() =
        run("recordings") { emit, uploader, _ ->
            emit(Event(4, mapOf("href" to "Login"), 1), false)
            emit(Event(2, mapOf("node" to mapOf("id" to 1)), 1), false)
            await { messages.size == 3 }
            uploader.stop(true)
            await { messages.size == 4 }
            assertTrue(messages[0].contains(""""tag":"recording-meta""""))
            assertEquals("""{"type":4,"data":{"href":"Login"},"timestamp":1,"sequenceId":0}""", messages[1])
            assertTrue(messages[3].contains(""""tag":"close-permanent""""))
            assertTrue(messages[3].endsWith(""","sequenceId":2}"""))
            assertTrue(requests.isEmpty())
        }

    @Test
    fun withoutASocketARecordingGoesByPost() =
        run("plain") { emit, uploader, log ->
            emit(Event(4, mapOf("href" to "Login"), 1), false)
            emit(Event(2, mapOf("node" to mapOf("id" to 1)), 1), false)
            await { requests.isNotEmpty() }
            uploader.stop(false)
            await { requests.sumOf { it.body.lines().size } == 4 }
            val lines = requests.flatMap { it.body.lines() }
            assertTrue(lines[0].contains(""""tag":"recording-meta""""))
            assertTrue(lines[3].contains(""""tag":"close-temporary""""))
            assertTrue(
                requests.all { it.authorization == "Bearer public_key_1" && it.path.startsWith("/plain/") && it.path.endsWith("/events") },
            )
            assertTrue(messages.isEmpty())
            // What is written about a failure never holds the key.
            assertFalse(log.any { it.contains("public_key_1") })
        }

    @Test
    fun aBackendThatRefusesIsWrittenToTheLogWithoutTheKey() =
        run("refuse") { emit, _, log ->
            emit(Event(4, emptyMap(), 1), false)
            await { requests.size >= 1 && log.any { it.startsWith("Could not POST events") } }
            assertTrue(log.any { it.startsWith("Could not open the WebSocket") })
            assertTrue(log.any { it.startsWith("Could not POST events; they will be sent again: 403") })
            assertFalse(log.any { it.contains("public_key_1") })
        }

    private suspend fun await(done: () -> Boolean) =
        withTimeout(10_000) {
            while (!done()) delay(20)
        }
}
