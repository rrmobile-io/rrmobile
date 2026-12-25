package io.rrmobile.kmp.coil

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.dp
import coil3.ImageLoader
import coil3.PlatformContext
import coil3.compose.AsyncImage
import coil3.compose.SubcomposeAsyncImage
import coil3.compose.SubcomposeAsyncImageContent
import coil3.compose.rememberAsyncImagePainter
import coil3.request.ImageRequest
import coil3.toUri
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.compose.ImageAddressSources
import io.rrmobile.kmp.compose.RRMobileRoot
import io.rrmobile.kmp.compose.rrBlock
import io.rrmobile.kmp.compose.rrImageUrl
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * The artifact `record-coil` with the SDK's reader, on the desktop (feature spec 013, rules 57 to 65).
 * The images load nothing: the loader has no way to fetch from the network, so each ends in
 * Coil's error state, and the request still holds its address.
 */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class CoilAddressesTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        val readings = ArrayList<Reading>()

        override fun onReading(reading: Reading) {
            readings.add(reading)
        }

        override fun onReaderError(error: Throwable): Unit = throw AssertionError(error)
    }

    private val loader = ImageLoader(PlatformContext.INSTANCE)

    @AfterTest
    fun leave() {
        RecorderBridge.setHost(null)
        ImageAddressSources.remove(CoilAddresses)
    }

    private fun reading(
        options: RecordOptions = RecordOptions(),
        body: ComposeUiTest.(Host) -> Unit,
    ) = runComposeUiTest {
        val host = Host(options)
        RecorderBridge.setHost(host)
        body(host)
    }

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.readings.last().root
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    private fun Wireframe.sources(): List<Any?> = all(this).mapNotNull { it.props["src"] }

    @Test
    fun withoutTheCallNothingIsRead() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    AsyncImage("https://cdn.example.com/a.png", null, loader, Modifier.size(40.dp).testTag("photo"))
                }
            }
            assertEquals(emptyList(), read(host).sources())
        }

    @Test
    fun anAsyncImageIsRecordedByTheAddressOfItsRequest() =
        reading { host ->
            RRMobileCoil.install()
            // A second call does nothing.
            RRMobileCoil.install()
            assertEquals(1, ImageAddressSources.all.size)
            setContent {
                RRMobileRoot {
                    Column {
                        AsyncImage(
                            "https://cdn.example.com/a.png?size=2",
                            null,
                            loader,
                            Modifier.size(40.dp).testTag("text"),
                            contentScale = ContentScale.Crop,
                        )
                        AsyncImage(
                            ImageRequest.Builder(PlatformContext.INSTANCE).data("https://cdn.example.com/b.png".toUri()).build(),
                            "A described picture",
                            loader,
                            Modifier.size(40.dp).testTag("request"),
                        )
                    }
                }
            }
            val root = read(host)
            val text = root.find("text")
            assertEquals("image", text.type)
            assertEquals("https://cdn.example.com/a.png?size=2", text.props["src"])
            assertEquals("cover", text.props["fit"])
            // Coil's own address type, in a request the app built.
            assertEquals("https://cdn.example.com/b.png", root.find("request").props["src"])
        }

    @Test
    fun theOtherWaysToShowAnImageOfCoilsAreReadToo() =
        reading { host ->
            RRMobileCoil.install()
            setContent {
                RRMobileRoot {
                    Column {
                        SubcomposeAsyncImage("https://cdn.example.com/sub.png", null, loader, Modifier.size(40.dp)) {
                            SubcomposeAsyncImageContent(Modifier.testTag("sub"))
                        }
                        Image(
                            rememberAsyncImagePainter("https://cdn.example.com/painter.png", loader),
                            null,
                            Modifier.size(40.dp).testTag("painter"),
                        )
                    }
                }
            }
            val root = read(host)
            assertEquals(setOf<Any?>("https://cdn.example.com/sub.png", "https://cdn.example.com/painter.png"), root.sources().toSet())
            assertEquals("https://cdn.example.com/painter.png", root.find("painter").props["src"])
        }

    @Test
    fun onlyANetworkAddressIsAnAddress() =
        reading { host ->
            RRMobileCoil.install()
            setContent {
                RRMobileRoot {
                    Column {
                        AsyncImage("file:///tmp/secret.png", null, loader, Modifier.size(40.dp).testTag("file"))
                        AsyncImage("/tmp/path.png", null, loader, Modifier.size(40.dp).testTag("path"))
                        AsyncImage("data:image/png;base64,AAAA", null, loader, Modifier.size(40.dp).testTag("data"))
                        AsyncImage(byteArrayOf(1, 2, 3), null, loader, Modifier.size(40.dp).testTag("bytes"))
                        AsyncImage(null, null, loader, Modifier.size(40.dp).testTag("none"))
                    }
                }
            }
            val root = read(host)
            assertEquals(emptyList(), root.sources())
            for (tag in listOf("file", "path", "data", "bytes", "none")) assertNull(root.find(tag).props["src"], tag)
        }

    @Test
    fun theMarkerWins() =
        reading { host ->
            RRMobileCoil.install()
            setContent {
                RRMobileRoot {
                    AsyncImage(
                        "https://cdn.example.com/signed.png?token=abc",
                        null,
                        loader,
                        Modifier.size(40.dp).testTag("photo").rrImageUrl("https://cdn.example.com/public.png"),
                    )
                }
            }
            val root = read(host)
            assertEquals("https://cdn.example.com/public.png", root.find("photo").props["src"])
            assertEquals(listOf<Any?>("https://cdn.example.com/public.png"), root.sources())
        }

    @Test
    fun theFunctionSeesEveryAddressAndABlockedImageIsNeverRead() {
        val asked = ArrayList<String>()
        val options =
            RecordOptions(
                transformImageUrlFn = { url, _ ->
                    asked.add(url)
                    if (url.contains("private")) null else url.substringBefore('?')
                },
            )
        reading(options) { host ->
            RRMobileCoil.install()
            setContent {
                RRMobileRoot {
                    Column {
                        AsyncImage("https://cdn.example.com/a.png?token=abc", null, loader, Modifier.size(40.dp).testTag("photo"))
                        AsyncImage("https://cdn.example.com/private/b.png", null, loader, Modifier.size(40.dp).testTag("private"))
                        Box(Modifier.rrBlock()) {
                            AsyncImage("https://cdn.example.com/blocked.png", null, loader, Modifier.size(40.dp))
                        }
                    }
                }
            }
            val root = read(host)
            assertEquals("https://cdn.example.com/a.png", root.find("photo").props["src"])
            val kept = root.find("private")
            assertEquals("placeholder", kept.type)
            assertEquals("image", kept.props["label"])
            assertNull(kept.props["src"])
            assertTrue(asked.none { it.contains("blocked") })
            assertEquals(setOf("https://cdn.example.com/a.png?token=abc", "https://cdn.example.com/private/b.png"), asked.toSet())
        }
    }

    @Test
    fun aModifierThatSaysSomethingElseGivesNoAddress() {
        // Rule 65: another release of Coil, or another library's modifier of the same name.
        assertNull(CoilAddresses.addressOf("content", mapOf("request" to "https://cdn.example.com/a.png")))
        assertNull(CoilAddresses.addressOf("content", mapOf("painter" to Any())))
        assertNull(CoilAddresses.addressOf("paint", emptyMap()))
    }
}
