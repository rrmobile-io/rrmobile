@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.WebAttachment
import io.rrmobile.kmp.internal.WebRecording
import io.rrmobile.kmp.internal.Wireframe
import io.rrmobile.kmp.internal.composePlugin
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.js.Promise
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue

// The web target with no page: the converter's plugin and guest are the real ones, from the npm
// package, and rrweb is a stand-in that does what rrweb does with a record plugin. It wraps what
// the plugin's callback is given as a plugin event with its own clock, runs the plugin's
// eventProcessor, and keeps what `emit` would receive.

private fun newObject(): JsAny = js("({})")

/** Each test has a page of its own: the plugin and the guests meet in an object kept on the page. */
private fun forgetPage(): Unit = js("{ delete globalThis[Symbol.for('rrmobile.compose')]; }")

private fun fakeRrweb(plugin: JsAny): JsAny =
    js(
        """({
        plugin,
        emitted: [],
        clock: 5000,
        ids: new Map(),
        stop: null,
        give(event) { this.emitted.push(this.plugin.eventProcessor({ ...event, timestamp: this.clock++ })); },
        start() {
            this.plugin.getMirror({ nodeMirror: { getId: (node) => this.ids.get(node) ?? -1 } });
            this.stop = this.plugin.observer((payload) => this.give({ type: 6, data: { plugin: this.plugin.name, payload } }), globalThis, {});
        },
        end() { if (this.stop) this.stop(); this.stop = null; },
    })""",
    )

private fun start(rrweb: JsAny): Unit = js("{ rrweb.start(); }")

private fun end(rrweb: JsAny): Unit = js("{ rrweb.end(); }")

/** What `emit` received so far, as JSON. */
private fun emitted(rrweb: JsAny): String = js("JSON.stringify(rrweb.emitted)")

private fun emittedCount(rrweb: JsAny): Int = js("rrweb.emitted.length")

/** A canvas in an element of its own, both known to rrweb. */
private fun canvasIn(
    rrweb: JsAny,
    parentId: Int,
    top: Int,
): JsAny =
    js(
        """(() => {
        const holder = { nodeType: 1, parentNode: null, nextSibling: null, isConnected: true };
        const canvas = { nodeType: 1, tagName: 'CANVAS', parentNode: holder, nextSibling: null, isConnected: true, offsetLeft: 0, offsetTop: top, offsetWidth: 400, offsetHeight: 300 };
        rrweb.ids.set(holder, parentId);
        rrweb.ids.set(canvas, parentId + 1);
        return canvas;
    })()""",
    )

/** The parent that the UI change at [index] adds its first node to, and that node's ID. */
private fun parentOfFirstAdd(
    rrweb: JsAny,
    index: Int,
): Int = js("rrweb.emitted[index].data.adds[0].parentId")

private fun idOfFirstAdd(
    rrweb: JsAny,
    index: Int,
): Double = js("rrweb.emitted[index].data.adds[0].node.id")

private fun typeOf(
    rrweb: JsAny,
    index: Int,
): Int = js("rrweb.emitted[index].type")

/** Asks [done] every few milliseconds, for five seconds, and then runs [then], which may fail the test. */
private fun eventually(
    done: () -> Boolean,
    then: () -> Unit,
): Promise<JsAny?> =
    js(
        """new Promise((resolve, reject) => {
        const until = Date.now() + 5000;
        const look = () => {
            try {
                if (!done() && Date.now() < until) { setTimeout(look, 10); return; }
                then();
                resolve(null);
            } catch (error) { reject(error); }
        };
        look();
    })""",
    )

/** Runs [first] after [ms] milliseconds, and then waits as [eventually] does. */
private fun later(
    ms: Int,
    first: () -> Unit,
    done: () -> Boolean,
    then: () -> Unit,
): Promise<JsAny?> =
    js(
        """new Promise((resolve, reject) => {
        setTimeout(() => {
            try {
                first();
                const until = Date.now() + 5000;
                const look = () => {
                    try {
                        if (!done() && Date.now() < until) { setTimeout(look, 10); return; }
                        then();
                        resolve(null);
                    } catch (error) { reject(error); }
                };
                look();
            } catch (error) { reject(error); }
        }, ms);
    })""",
    )

class WebRecordingTest {
    private val errors = ArrayList<String>()
    private lateinit var rrweb: JsAny
    private var handle: StopHandle? = null

    @BeforeTest
    fun aPageOfItsOwn() {
        forgetPage()
        rrweb = fakeRrweb(composePlugin(newObject()))
    }

    @AfterTest
    fun leave() {
        handle?.invoke()
        end(rrweb)
        assertNull(WebRecording.attachment.value)
    }

    private fun attach(plugins: List<RecordPlugin> = emptyList()): WebAttachment {
        handle =
            RRMobile.attach(
                RecordOptions {
                    this.plugins = plugins
                    errorHandler = { errors.add(it.message.orEmpty()) }
                },
            )
        return assertNotNull(WebRecording.attachment.value)
    }

    private fun reading(text: String): Reading {
        val root =
            Wireframe(1, "root").apply {
                width = 400.0
                height = 300.0
            }
        root.children.add(
            Wireframe(2, "text").apply {
                width = 100.0
                height = 20.0
                props["text"] = text
            },
        )
        return Reading(root, density = 2.0, rightToLeft = false, defaultScreenName = "")
    }

    // ------------------------------------------------------------ plugins ---

    @Test
    fun aPluginsObserverRunsWhileRrwebRecordsAndItsPayloadsArePluginEventsUnderItsName() {
        var observed = 0
        var stopped = 0
        var context: Any? = "unset"
        var options: Any? = null
        var callback: ((Any?) -> Unit)? = null
        val plugin =
            RecordPlugin(
                name = "shop/cart@1",
                options = mapOf("currency" to "EUR"),
                observer = { given, givenContext, givenOptions ->
                    observed += 1
                    callback = given
                    context = givenContext
                    options = givenOptions
                    val stop: () -> Unit = { stopped += 1 }
                    stop
                },
            )
        attach(listOf(plugin))
        // No rrweb runs yet: the observer waits for one.
        assertEquals(0, observed)

        start(rrweb)
        assertEquals(1, observed)
        assertNull(context)
        assertEquals(mapOf("currency" to "EUR"), options)
        callback?.invoke(mapOf("items" to 2, "names" to listOf("Rye loaf")))
        assertEquals(
            """[{"type":6,"data":{"plugin":"shop/cart@1","payload":{"items":2,"names":["Rye loaf"]}},"timestamp":5000}]""",
            emitted(rrweb),
        )

        // rrweb stops: the observer is stopped, and what it still reports goes nowhere.
        val first = callback
        end(rrweb)
        assertEquals(1, stopped)
        first?.invoke("late")
        assertEquals(1, emittedCount(rrweb))

        // rrweb starts anew, as its browser client does after a page was frozen: the observer runs again.
        start(rrweb)
        assertEquals(2, observed)
        callback?.invoke("again")
        first?.invoke("from the first run")
        assertEquals(2, emittedCount(rrweb))
        assertTrue(emitted(rrweb).endsWith(""",{"type":6,"data":{"plugin":"shop/cart@1","payload":"again"},"timestamp":5001}]"""))

        // The handle leaves the recording: the observer is stopped for good.
        handle?.invoke()
        handle = null
        assertEquals(2, stopped)
        callback?.invoke("after")
        assertEquals(2, emittedCount(rrweb))
        assertEquals(emptyList(), errors)
    }

    @Test
    fun aPluginStartsAtOnceWhenRrwebRunsAlready() {
        start(rrweb)
        var callback: ((Any?) -> Unit)? = null
        val plugin =
            RecordPlugin(
                name = "early@1",
                observer = { given, _, _ ->
                    // What an observer reports while it is being started is not lost.
                    given("at once")
                    callback = given
                    val stop: () -> Unit = {}
                    stop
                },
            )
        attach(listOf(plugin))
        callback?.invoke("later")
        assertEquals(
            """[{"type":6,"data":{"plugin":"early@1","payload":"at once"},"timestamp":5000},{"type":6,"data":{"plugin":"early@1","payload":"later"},"timestamp":5001}]""",
            emitted(rrweb),
        )
    }

    @Test
    fun aKotlinEventProcessorIsReportedOnceAndNeverCalled() {
        var processed = 0
        val plugin =
            RecordPlugin(
                name = "change@1",
                eventProcessor = { event ->
                    processed += 1
                    event
                },
            )
        val attachment = attach(listOf(plugin))
        start(rrweb)
        RRMobile.addCustomEvent("checkout", mapOf("step" to 1))
        assertEquals(1, emittedCount(rrweb))
        assertEquals(0, processed)
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("eventProcessor"))
        assertTrue(attachment.isJoined)
    }

    @Test
    fun anObserverThatThrowsIsReportedAndTheOthersRun() {
        var ran = false
        attach(
            listOf(
                RecordPlugin(name = "broken@1", observer = { _, _, _ -> error("no cart") }),
                RecordPlugin(
                    name = "fine@1",
                    observer = { _, _, _ ->
                        ran = true
                        val stop: () -> Unit = { error("no stop") }
                        stop
                    },
                ),
            ),
        )
        start(rrweb)
        assertTrue(ran)
        assertEquals(listOf("no cart"), errors)
        end(rrweb)
        assertEquals(listOf("no cart", "no stop"), errors)
    }

    // ----------------------------------------------------------- the calls ---

    @Test
    fun whatTheAppAddsBeforeRrwebRunsIsKeptAndAddedWhenItStarts() {
        attach()
        RRMobile.addCustomEvent("checkout", mapOf("step" to 1))
        RRMobile.addAnnotation(Annotation.TimelineMarker("Paid"))
        RRMobile.addAnnotation(Annotation.TimelineMarker(""))
        assertEquals(0, emittedCount(rrweb))

        start(rrweb)
        assertEquals(
            """[{"type":5,"data":{"tag":"checkout","payload":{"step":1}},"timestamp":5000},{"type":8,"data":{"type":"timelineMarker","text":"Paid"},"timestamp":5001}]""",
            emitted(rrweb),
        )
        RRMobile.addAnnotation(Annotation.Caption("Thanks"))
        assertEquals(3, emittedCount(rrweb))
        assertEquals(emptyList(), errors)
    }

    @Test
    fun aScreensNameIsAMetaEventOfRrwebsAndIsToldAgainToEachStart() {
        attach()
        RRMobile.setScreenName("shop/cart")
        start(rrweb)
        assertEquals(1, emittedCount(rrweb))
        assertEquals(4, typeOf(rrweb, 0))
        assertTrue(emitted(rrweb).contains(""""href":"shop/cart""""))

        // The same name again, and an empty one, add nothing.
        RRMobile.setScreenName("shop/cart")
        RRMobile.setScreenName("")
        assertEquals(1, emittedCount(rrweb))
        RRMobile.setScreenName("shop/paid")
        assertEquals(2, emittedCount(rrweb))

        end(rrweb)
        start(rrweb)
        assertEquals(3, emittedCount(rrweb))
        assertTrue(emitted(rrweb).endsWith(""""href":"shop/paid","width":0,"height":0},"timestamp":5002}]"""))
        assertEquals(emptyList(), errors)
    }

    @Test
    fun onlyOneAttachmentAtATime() {
        val first = attach()
        val second = RRMobile.attach(RecordOptions { errorHandler = { errors.add(it.message.orEmpty()) } })
        assertSame(first, WebRecording.attachment.value)
        assertEquals(1, errors.size)
        // The handle of the call that changed nothing leaves nothing.
        second()
        assertSame(first, WebRecording.attachment.value)
    }

    // -------------------------------------------------------- the canvases ---

    @Test
    fun oneCanvasIsOneGuestAndASecondRootComposableOnItWaits() {
        val attachment = attach()
        val shop = canvasIn(rrweb, 7, 0)
        val cart = canvasIn(rrweb, 20, 400)
        val first = assertNotNull(attachment.canvas(shop))
        val before = attachment.released.value
        assertNull(attachment.canvas(shop))
        assertNull(attachment.canvas(shop))
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("one canvas"))
        // Another canvas of the page is a guest of its own.
        val second = assertNotNull(attachment.canvas(cart))

        first.leave()
        assertEquals(before + 1, attachment.released.value)
        val again = assertNotNull(attachment.canvas(shop))
        again.leave()
        second.leave()
    }

    @Test
    fun aCanvasOfAnUnknownElementIsTheFirstOfThePageAndOnlyOne() {
        val attachment = attach()
        val first = assertNotNull(attachment.canvas(null))
        assertNull(attachment.canvas(null))
        // A canvas that Compose names is another one.
        val named = assertNotNull(attachment.canvas(canvasIn(rrweb, 7, 0)))
        first.leave()
        named.leave()
    }

    @Test
    fun aCanvasIsReadOnlyWhileRrwebRuns() {
        val attachment = attach()
        val canvas = assertNotNull(attachment.canvas(canvasIn(rrweb, 7, 0)))
        assertNull(canvas.host.value)
        start(rrweb)
        val host = assertNotNull(canvas.host.value)
        end(rrweb)
        assertNull(canvas.host.value)
        start(rrweb)
        // The same recording of the canvas goes on: its wireframes keep their IDs.
        assertSame(host, canvas.host.value)
        handle?.invoke()
        handle = null
        assertNull(canvas.host.value)
        assertNull(attachment.canvas(canvasIn(rrweb, 20, 0)))
    }

    @Test
    fun twoCanvasesAreAddedEachAfterItsOwnCanvasWithNodeIdsOfItsOwn(): Promise<JsAny?> {
        val attachment = attach()
        start(rrweb)
        val shop = assertNotNull(attachment.canvas(canvasIn(rrweb, 7, 0)))
        val cart = assertNotNull(attachment.canvas(canvasIn(rrweb, 20, 400)))
        assertNotNull(shop.host.value).onReading(reading("Sourdough loaf"))
        assertNotNull(cart.host.value).onReading(reading("Two items"))
        return eventually({ emittedCount(rrweb) >= 2 }) {
            assertEquals(2, emittedCount(rrweb))
            val parents = listOf(parentOfFirstAdd(rrweb, 0), parentOfFirstAdd(rrweb, 1))
            assertEquals(setOf(7, 20), parents.toSet())
            val shopAt = parents.indexOf(7)
            val all = emitted(rrweb)
            assertTrue(all.contains("Sourdough loaf"))
            assertTrue(all.contains("Two items"))
            // The first canvas has the first range of node IDs, from 2^42 on, and the second the next one.
            val range = 4398046511104.0
            val shopId = idOfFirstAdd(rrweb, shopAt)
            val cartId = idOfFirstAdd(rrweb, 1 - shopAt)
            assertTrue(shopId >= range && shopId < 2 * range, "the first canvas's container is $shopId")
            assertTrue(cartId >= 2 * range && cartId < 3 * range, "the second canvas's container is $cartId")
            // No event in the wireframe format, and no plugin event of the SDK's, reaches emit.
            assertEquals(listOf(3, 3), listOf(typeOf(rrweb, 0), typeOf(rrweb, 1)))
            assertEquals(emptyList(), errors)
        }
    }

    @Test
    fun aCanvasThatIsDrawnLateIsAddedOnce(): Promise<JsAny?> {
        val attachment = attach()
        start(rrweb)
        val canvas = assertNotNull(attachment.canvas(canvasIn(rrweb, 7, 0)))
        val host = assertNotNull(canvas.host.value)
        // In a tab nobody sees, Compose draws nothing for a while, and the guest asks for the
        // canvas again and again, the fourth time after close to four seconds. The asks do not add up.
        return later(
            3_900,
            first = {
                host.onReading(reading("Seen at last"))
                host.onReading(reading("Seen at last"))
            },
            done = { emittedCount(rrweb) >= 2 },
        ) {
            assertEquals(1, emittedCount(rrweb))
            assertEquals(7, parentOfFirstAdd(rrweb, 0))
            assertEquals(emptyList(), errors)
        }
    }

    @Test
    fun aChangeInACanvasIsOneUiChangeOfRrwebs(): Promise<JsAny?> {
        val attachment = attach()
        start(rrweb)
        val canvas = assertNotNull(attachment.canvas(canvasIn(rrweb, 7, 0)))
        val host = assertNotNull(canvas.host.value)
        host.onReading(reading("Total: 1"))
        host.onReading(reading("Total: 1"))
        host.onReading(reading("Total: 2"))
        return eventually({ emittedCount(rrweb) >= 2 }) {
            assertEquals(2, emittedCount(rrweb))
            assertEquals(listOf(3, 3), listOf(typeOf(rrweb, 0), typeOf(rrweb, 1)))
            assertTrue(emitted(rrweb).contains("Total: 2"))
            assertEquals(emptyList(), errors)
        }
    }
}
