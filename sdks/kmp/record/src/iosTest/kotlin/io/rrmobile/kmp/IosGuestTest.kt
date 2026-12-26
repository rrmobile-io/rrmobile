package io.rrmobile.kmp

import io.rrmobile.kmp.internal.GuestOptions
import io.rrmobile.kmp.internal.GuestPort
import io.rrmobile.kmp.internal.GuestSession
import io.rrmobile.kmp.internal.IosAttach
import io.rrmobile.kmp.internal.NativeView
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue

/**
 * What a Compose view hands the iOS SDK as its guest (feature spec 014, rules 18 to 20, 23 to 25,
 * 31 to 33, 36 and 38). These tests run with no iOS SDK: a port stands in its place.
 */
@OptIn(RRMobileInternalApi::class)
class IosGuestTest {
    private class Port : GuestPort {
        val trees = ArrayList<Map<String, Any?>?>()
        val changes = ArrayList<Map<String, Any?>>()
        val natives = ArrayList<List<Map<String, Any?>>>()
        var toolkit: String? = null

        override fun tree(
            node: Map<String, Any?>?,
            toolkit: String,
        ) {
            trees.add(node)
            this.toolkit = toolkit
        }

        override fun change(data: Map<String, Any?>) {
            changes.add(data)
        }

        override fun natives(views: List<Map<String, Any?>>) {
            natives.add(views)
        }
    }

    /** A view with one text inside it, and with [extra] after the text. */
    private fun screen(
        text: String,
        vararg extra: Wireframe,
    ): Wireframe {
        val root = Wireframe(10, "view")
        root.width = 390.0
        root.height = 800.0
        val label = Wireframe(11, "text")
        label.width = 100.0
        label.height = 20.0
        label.props["text"] = text
        root.children.add(label)
        root.children.addAll(extra)
        return root
    }

    @Test
    fun theFirstReadingIsHandedOverWholeWithTheGuestsRangeOnEveryId() {
        val port = Port()
        GuestSession(port, BASE).update(screen("Hello"))
        val tree = port.trees.single()!!
        assertEquals("compose", port.toolkit)
        assertEquals(BASE + 10, tree["id"])
        val child = (tree["children"] as List<*>).single() as Map<*, *>
        assertEquals(BASE + 11, child["id"])
        assertEquals("Hello", child["text"])
        assertTrue(port.changes.isEmpty())
    }

    @Test
    fun theNextReadingHandsOverOnlyWhatChanged() {
        val port = Port()
        val session = GuestSession(port, BASE)
        session.update(screen("Hello"))
        session.update(screen("Hello"))
        assertTrue(port.changes.isEmpty())

        val added = Wireframe(12, "view")
        session.update(screen("Bye", added))
        assertEquals(1, port.trees.size)
        val change = port.changes.single()
        assertEquals(0, change["source"])
        val text = (change["texts"] as List<*>).single() as Map<*, *>
        assertEquals(BASE + 11, text["id"])
        assertEquals("Bye", text["value"])
        val add = (change["adds"] as List<*>).single() as Map<*, *>
        assertEquals(BASE + 10, add["parentId"])
        assertEquals(BASE + 12, (add["node"] as Map<*, *>)["id"])

        session.update(screen("Bye"))
        val remove = (port.changes.last()["removes"] as List<*>).single() as Map<*, *>
        assertEquals(BASE + 10, remove["parentId"])
        assertEquals(BASE + 12, remove["id"])
    }

    @Test
    fun theWholeSubtreeIsHandedOverAgainWhenTheIosSdkAsksAndWhenItsTopChanges() {
        val port = Port()
        val session = GuestSession(port, BASE)
        session.resend()
        assertTrue(port.trees.isEmpty())
        session.update(screen("Hello"))
        session.resend()
        assertEquals(2, port.trees.size)
        assertEquals(port.trees[0], port.trees[1])

        val other = Wireframe(20, "view")
        session.update(other)
        assertEquals(BASE + 20, port.trees.last()!!["id"])
        session.update(null)
        assertNull(port.trees.last())
        assertTrue(port.changes.isEmpty())
    }

    /** A view with a text field and a slider inside it. */
    private fun form(
        text: String,
        focused: Boolean,
        slider: Double,
    ): Wireframe {
        val root = Wireframe(10, "view")
        root.children.add(
            Wireframe(11, "input").apply {
                props["inputType"] = "text"
                props["value"] = text
                this.focused = focused
            },
        )
        root.children.add(Wireframe(12, "slider").apply { props["value"] = slider })
        return root
    }

    @Test
    fun focusBlurAndTheValuesSamplingHeldBackAreHandedOverAsIncrementalEvents() {
        val port = Port()
        var clock = 1_000L
        val timers = ArrayList<Pair<Long, () -> Unit>>()
        val session =
            GuestSession(port, BASE, Sampling { input = InputSampling.Last }, { clock }, { wait, work -> timers.add(wait to work) })
        session.update(form("", focused = false, slider = 0.0))

        session.update(form("", focused = true, slider = 0.0))
        assertEquals(mapOf<String, Any?>("source" to 2, "type" to 5, "id" to BASE + 11), port.changes.single())

        // With `last` a typed text waits for the blur, and a slider until it has rested for 300 ms.
        session.update(form("a", focused = true, slider = 0.5))
        assertEquals(1, port.changes.size)
        assertEquals(300L, timers.single().first)

        clock = 1_300L
        timers.single().second()
        val slid = port.changes.last()
        assertEquals(5, slid["source"])
        assertEquals(BASE + 12, slid["id"])
        assertEquals("0.5", slid["text"])
        assertEquals(1, timers.size)

        clock = 2_000L
        session.update(form("a", focused = false, slider = 0.5))
        val typed = port.changes[port.changes.size - 2]
        assertEquals(5, typed["source"])
        assertEquals(BASE + 11, typed["id"])
        assertEquals("a", typed["text"])
        assertEquals(mapOf<String, Any?>("source" to 2, "type" to 6, "id" to BASE + 11), port.changes.last())
    }

    @Test
    fun theNativeViewsAreNamedWithWhatTheMarkersSayAndAgainOnlyWhenTheyChange() {
        val port = Port()
        val session = GuestSession(port, BASE)
        val view = Any()
        session.update(screen("Hello"))
        // The first reading names them, also when there is none.
        assertEquals(listOf(emptyList()), port.natives)

        session.update(screen("Hello", Wireframe(12, "view")), listOf(NativeView(12, view, null, false)))
        val named = port.natives.last().single()
        assertEquals(BASE + 12, named["id"])
        assertSame(view, named["view"])
        assertTrue("mask" !in named)
        assertEquals(false, named["ignore"])

        session.update(screen("Hello", Wireframe(12, "view")), listOf(NativeView(12, view, null, false)))
        assertEquals(2, port.natives.size)

        session.update(screen("Hello", Wireframe(12, "view")), listOf(NativeView(12, view, true, true)))
        assertEquals(3, port.natives.size)
        assertEquals(true, port.natives.last().single()["mask"])
        assertEquals(true, port.natives.last().single()["ignore"])

        session.update(null)
        assertEquals(emptyList(), port.natives.last())
    }

    @Test
    fun theOptionsOfARecordingThatSwiftStartedAreReadWithKotlinsFunctions() {
        val errors = ArrayList<String?>()
        val mask: (String, ViewInfo) -> String = { _, _ -> "x" }
        val options =
            GuestOptions.from(
                mapOf(
                    "maskAllInputs" to 0,
                    "maskInputOptions" to mapOf("email" to 1, "text" to 0, "unknown" to 1),
                    "maskTextKeywords" to listOf("secret"),
                    "maskTextPatterns" to listOf("[0-9]{4}", "(unclosed", "iban"),
                    "maskTextPatternFlags" to listOf("", "", "i"),
                    "blockSelector" to listOf("card", mapOf("pattern" to "^ad-", "flags" to "i")),
                    "includePii" to true,
                    "inlineIconSize" to 24,
                    "maxInlineIconLength" to 5_000,
                    "maxDrawingLength" to 6_000,
                    "sampling" to
                        mapOf(
                            "touchMove" to null,
                            "scroll" to 250,
                            "input" to "last",
                            "touchInteractions" to mapOf("7" to false, "99" to true),
                        ),
                ),
                AttachOptions {
                    maskTextFn = mask
                    errorHandler = { errors += it.message }
                },
            )
        assertEquals(false, options.maskAllInputs)
        assertEquals(mapOf(InputKind.Email to true, InputKind.Text to false), options.maskInputOptions)
        assertEquals(listOf("secret"), options.maskTextKeywords)
        // A pattern that Kotlin does not take cannot say what is safe: in its place stands one that matches every text.
        assertEquals(listOf("[0-9]{4}", "", "iban"), options.maskTextPatterns.map { it.pattern })
        assertTrue(options.maskTextPatterns[1].containsMatchIn("any text") && options.maskTextPatterns[1].containsMatchIn(""))
        // A pattern matches in Kotlin as it does in Swift: what it was made with crosses with it.
        assertTrue(options.maskTextPatterns[2].containsMatchIn("IBAN DE00"))
        assertTrue(!options.maskTextPatterns[0].containsMatchIn("IBAN"))
        assertEquals("card", options.blockSelector[0])
        assertEquals("^ad-", (options.blockSelector[1] as Regex).pattern)
        assertTrue((options.blockSelector[1] as Regex).containsMatchIn("AD-top"))
        assertTrue(options.includePii)
        assertEquals(24, options.inlineIconSize)
        assertEquals(5_000, options.maxInlineIconLength)
        assertEquals(6_000, options.maxDrawingLength)
        assertNull(options.sampling.touchMove)
        assertEquals(250L, options.sampling.scroll)
        assertEquals(InputSampling.Last, options.sampling.input)
        assertEquals(mapOf(TouchInteraction.TouchStart to false), options.sampling.touchInteractions)
        assertSame(mask, options.maskTextFn)
        // The pattern that Kotlin does not take is reported, and its text is not written out.
        assertEquals(1, errors.size)
        assertTrue("maskTextPatterns[1]" in errors[0]!! && "masks every text" in errors[0]!! && "unclosed" !in errors[0]!!)
    }

    @Test
    fun aSelectorThatKotlinDoesNotTakeTakesEveryIdentifier() {
        val errors = ArrayList<String?>()
        val closed =
            GuestOptions
                .from(
                    mapOf("blockSelector" to listOf(mapOf("pattern" to "[", "flags" to ""))),
                    AttachOptions { errorHandler = { errors += it.message } },
                )
        assertTrue((closed.blockSelector.single() as Regex).containsMatchIn("checkout-total"))
        assertEquals(1, errors.size)
    }

    @Test
    fun whatTheIosSdkDoesNotSayHasItsDefault() {
        val defaults = GuestOptions.from(emptyMap(), AttachOptions())
        assertEquals(RecordOptions().maskAllInputs, defaults.maskAllInputs)
        assertEquals(Sampling().touchMove, defaults.sampling.touchMove)
    }

    @Test
    fun kotlinsOwnOptionsAreUsedOnlyWhileTheRecordingSaysTheSame() {
        // Feature spec 014, rule 54: a recording that Swift started after Kotlin's is read with its own options.
        val own =
            RecordOptions {
                maskTextKeywords = listOf("secret")
                maskTextPatterns = listOf(Regex("iban", RegexOption.IGNORE_CASE))
                blockSelector = listOf("card", Regex("^ad-"))
            }
        val same =
            mapOf(
                "maskAllInputs" to own.maskAllInputs,
                "maskInputOptions" to own.maskInputOptions.entries.associate { (kind, masked) -> kind.key to masked },
                "maskTextKeywords" to listOf("secret"),
                "maskTextPatterns" to listOf("iban"),
                "maskTextPatternFlags" to listOf("i"),
                "blockSelector" to listOf("card", mapOf("pattern" to "^ad-", "flags" to "")),
                "includePii" to own.includePii,
            )
        assertSame(own, GuestOptions.reading(same, AttachOptions(), own))
        for (other in listOf(
            same + ("maskAllInputs" to !own.maskAllInputs),
            same + ("maskTextKeywords" to listOf("secret", "name")),
            same + ("maskTextPatternFlags" to listOf("")),
            same + ("blockSelector" to listOf("card", "banner")),
            same + ("maskTextSelector" to listOf("note")),
            same + ("includePii" to !own.includePii),
            same + ("maxDrawingLength" to 1),
        )) {
            val read = GuestOptions.reading(other, AttachOptions(), own)
            assertTrue(read !== own)
            assertEquals(GuestOptions.from(other, AttachOptions()).maskTextKeywords, read.maskTextKeywords)
        }
        // The iOS SDK may hold fewer patterns than Kotlin gave: Kotlin's own options mask no less.
        assertSame(own, GuestOptions.reading(same + ("blockSelector" to listOf("card")), AttachOptions(), own))
        // With no recording of Kotlin's, the recording's options are the ones.
        assertEquals(listOf("secret"), GuestOptions.reading(same, AttachOptions(), null).maskTextKeywords)
    }

    @Test
    fun composeScreensAreAttachedFromAttachUntilItsHandleAndWhileARecordingOfKotlinsRuns() {
        assertNull(IosAttach.attachment.value)
        val first = AttachOptions()
        val second = AttachOptions()
        val detachFirst = IosAttach.attach(first)
        assertSame(first, IosAttach.attachment.value?.functions)
        assertNull(IosAttach.attachment.value?.own)
        val detachSecond = IosAttach.attach(second)
        assertSame(second, IosAttach.attachment.value?.functions)

        // A recording that Kotlin starts is read with its own options.
        val own = RecordOptions { maskTextFn = { _, _ -> "x" } }
        val ended = IosAttach.started(own)
        assertSame(own, IosAttach.attachment.value?.own)
        assertSame(
            own.maskTextFn,
            IosAttach.attachment.value
                ?.functions
                ?.maskTextFn,
        )
        ended()
        ended()
        assertSame(second, IosAttach.attachment.value?.functions)

        detachSecond()
        assertSame(first, IosAttach.attachment.value?.functions)
        detachFirst()
        detachFirst()
        assertNull(IosAttach.attachment.value)
    }

    private companion object {
        const val BASE = 3_000_000_000L
    }
}
