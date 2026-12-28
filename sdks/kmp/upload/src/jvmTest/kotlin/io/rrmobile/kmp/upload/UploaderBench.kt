package io.rrmobile.kmp.upload

import io.ktor.http.Url
import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.upload.internal.Addresses
import io.rrmobile.kmp.upload.internal.Answer
import io.rrmobile.kmp.upload.internal.KtorNetwork
import io.rrmobile.kmp.upload.internal.Network
import io.rrmobile.kmp.upload.internal.Platform
import io.rrmobile.kmp.upload.internal.RecorderPort
import io.rrmobile.kmp.upload.internal.Socket
import io.rrmobile.kmp.upload.internal.Timing
import io.rrmobile.kmp.upload.internal.Uploader
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

// A made-up recorder, a made-up network and a clock the test moves, for the tests of the uploader.

internal const val SNAPSHOT = 2
internal const val INCREMENTAL = 3
internal const val META = 4
internal const val CUSTOM = 5
internal const val PLUGIN = 6
internal const val ANNOTATION = 8

internal class FakeSocket : Socket {
    val sent = ArrayList<String>()
    val incoming = Channel<String>(Channel.UNLIMITED)
    var closed = false
    var broken = false

    override suspend fun send(text: String) {
        check(!closed && !broken) { "the socket is gone" }
        sent += text
    }

    override suspend fun receive(): String? = incoming.receiveCatching().getOrNull()

    override suspend fun close() {
        closed = true
        incoming.close()
    }

    override fun cancel() {
        closed = true
        incoming.close()
    }
}

internal class Posted(
    val address: String,
    val key: String,
    val body: String,
    val compressed: Boolean,
) {
    val lines: List<String> get() = body.split("\n")
}

internal class FakeNetwork : Network {
    var opens = true
    var status = 200

    /** The answer to a compressed request, when it is another one. */
    var compressedStatus: Int? = null
    var hangs = false
    val opened = ArrayList<String>()
    val sockets = ArrayList<FakeSocket>()
    val posts = ArrayList<Posted>()

    override suspend fun post(
        address: String,
        publicApiKey: String,
        body: String,
        compressed: Boolean,
    ): Answer {
        posts += Posted(address, publicApiKey, body, compressed)
        if (hangs) awaitCancellation()
        return Answer(compressedStatus?.takeIf { compressed } ?: status, "said")
    }

    override suspend fun open(address: String): Socket {
        opened += address
        // As an engine words it: with the address, which carries the key.
        check(opens) { "Connect timeout has expired [url=$address, connect_timeout=unknown ms]" }
        return FakeSocket().also { sockets += it }
    }
}

internal class Recorder : RecorderPort {
    var emit: ((Event, Boolean) -> Unit)? = null
    var starts = 0
    var stops = 0
    var snapshots = 0
    val customs = ArrayList<String>()

    fun record(
        options: RecordOptions,
        emit: (Event, Boolean) -> Unit,
    ): () -> Unit {
        starts++
        this.emit = emit
        return {
            stops++
            this.emit = null
        }
    }

    override fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        customs += tag
    }

    override fun addAnnotation(annotation: Annotation) = Unit

    override fun takeFullSnapshot() {
        snapshots++
    }
}

internal class Bench(
    scope: TestScope,
) {
    val network = FakeNetwork()
    val recorder = Recorder()
    val errors = ArrayList<String>()
    val log = ArrayList<String>()
    val ids = ArrayList<String>()
    var personalReads = 0
    private val test = scope
    val uploader =
        Uploader(
            scope.backgroundScope,
            { network },
            recorder,
            Timing(reconnectFirst = 1_000),
            now = { scope.testScheduler.currentTime },
            newId = { "id-${ids.size + 1}".also { ids += it } },
            log = { log += it },
        )
    val platform =
        Platform(
            language = { "en-US" },
            personal = {
                personalReads++
                linkedMapOf(
                    "visitor" to "v-1",
                    "timezone" to "Europe/Berlin",
                    "screenWidth" to 1440,
                    "screenHeight" to 900,
                    "devicePixelRatio" to 2.0,
                )
            },
        )

    fun options(
        serverUrl: String = "https://replay.example.com/recordings/{recordingId}/events/ws",
        includePii: Boolean = false,
        maxQueueBytes: Long = 10_000_000,
        sessionTimeout: Long = 1_800_000,
        emit: ((Event, Boolean, Long?) -> Unit)? = null,
        meta: Map<String, Any> = mapOf("plan" to "pro"),
        more: UploadOptions.Builder.() -> Unit = {},
    ) = UploadOptions(serverUrl = serverUrl, publicApiKey = "public_key_1") {
        this.meta = meta
        this.sessionTimeout = sessionTimeout
        this.maxQueueBytes = maxQueueBytes
        record =
            RecordOptions {
                this.includePii = includePii
                errorHandler = { errors += it.message.orEmpty() }
            }
        this.emit = emit
        domain = "com.example.desktop"
        more()
    }

    fun start(options: UploadOptions = options()) {
        uploader.start(options, platform, recorder::record)
        test.runCurrent()
    }

    fun emit(
        type: Int,
        data: Map<String, Any?> = emptyMap(),
        isCheckout: Boolean = false,
    ) {
        recorder.emit!!.invoke(Event(type, data, test.testScheduler.currentTime), isCheckout)
        test.runCurrent()
    }

    /** The meta event and the full snapshot a recording starts with. */
    fun begin() {
        emit(META)
        emit(SNAPSHOT)
    }

    fun lifecycle(state: String) = emit(PLUGIN, mapOf("plugin" to "rrmobile/lifecycle@1", "payload" to mapOf("state" to state)))

    val socket: FakeSocket get() = network.sockets.last()
}

internal fun bench(block: suspend TestScope.(Bench) -> Unit) = runTest { block(Bench(this)) }
