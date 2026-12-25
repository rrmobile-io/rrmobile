package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.Sampling
import platform.darwin.DISPATCH_TIME_NOW
import platform.darwin.dispatch_after
import platform.darwin.dispatch_get_main_queue
import platform.darwin.dispatch_time
import kotlin.time.Clock
import kotlin.time.ExperimentalTime

/**
 * What one guest handed over in one recording, and what it hands over next (rules 24 and 25):
 * its whole subtree first, and when the iOS SDK asks for it, and after that only what changed
 * between two readings. Main thread only.
 */
@RRMobileInternalApi
public class GuestSession(
    private val port: GuestPort,
    private val idBase: Long,
    sampling: Sampling = Sampling(),
    /** The clock that sampling goes by, in milliseconds. */
    private val now: () -> Long = ::milliseconds,
    /** Calls back on the main thread after so many milliseconds. A test gives its own. */
    private val later: (Long, () -> Unit) -> Unit = ::afterOnMain,
) {
    private var last: Wireframe? = null
    private var named: List<NativeView>? = null

    /** Scrolls, input values, focus and blur, as `sampling` has them (specs/platforms/kmp.md, "How the UI is observed"). */
    private val sampler = Sampler(sampling)
    private var dueAsked = false

    /** The iOS SDK's copy of the subtree is of no use: the last reading is handed over whole again. */
    public fun resend() {
        last?.let { port.tree(crossed(it.toMap()), TOOLKIT) }
    }

    /** The guest shows [tree] now, with the native views [natives] inside it. Null when it shows nothing. */
    public fun update(
        tree: Wireframe?,
        natives: List<NativeView> = emptyList(),
    ) {
        val before = last
        last = tree
        if (tree == null) {
            sampler.reset()
            if (before != null) port.tree(null, TOOLKIT)
            name(emptyList())
            return
        }
        if (before == null || before.id != tree.id || before.type != tree.type) {
            // The whole subtree holds every value as it is now: nothing older is still owed.
            sampler.reset()
            port.tree(crossed(tree.toMap()), TOOLKIT)
        } else {
            // An ignored input stays as it was first recorded (specs/api/privacy.md, "Ignore", rule 5).
            Differ.holdIgnored(before, tree)
            val changes = Differ.diff(before, tree)
            if (changes.hasUiChange) {
                port.change(
                    crossed(
                        linkedMapOf(
                            "source" to SOURCE_MUTATION,
                            "removes" to changes.removes,
                            "adds" to changes.adds,
                            "texts" to changes.texts,
                            "attributes" to changes.attributes,
                        ),
                    ),
                )
            }
            for (data in sampler.take(changes, now())) port.change(crossed(data))
            held()
        }
        name(natives)
    }

    /** Hands over what sampling held back and is due now, and comes back for what still waits. */
    private fun held() {
        val at = now()
        val next = sampler.nextDue ?: return
        if (next <= at) {
            val tree = last ?: return
            val ids = HashSet<Int>()

            fun collect(node: Wireframe) {
                ids.add(node.id)
                for (child in node.children) collect(child)
            }
            collect(tree)
            for (data in sampler.due(at, ids::contains)) port.change(crossed(data))
        }
        val wait = (sampler.nextDue ?: return) - at
        if (dueAsked) return
        dueAsked = true
        later(wait.coerceAtLeast(1)) {
            dueAsked = false
            held()
        }
    }

    /** Names the native views again when one came, went or changed what its markers say. */
    private fun name(natives: List<NativeView>) {
        val before = named
        val same =
            before != null && natives.size == before.size &&
                natives.indices.all { index ->
                    val now = natives[index]
                    val was = before[index]
                    now.id == was.id && now.view === was.view && now.mask == was.mask && now.ignore == was.ignore
                }
        if (same) return
        named = natives
        port.natives(
            natives.map { native ->
                buildMap {
                    put("id", native.id + idBase)
                    put("view", native.view)
                    native.mask?.let { put("mask", it) }
                    put("ignore", native.ignore)
                }
            },
        )
    }

    /** A wireframe or an event's data as what crosses, with the guest's range added to every wireframe ID. */
    @Suppress("UNCHECKED_CAST")
    private fun crossed(map: Map<String, Any?>): Map<String, Any?> = cross(map) as Map<String, Any?>

    private fun cross(value: Any?): Any? =
        when (value) {
            is Map<*, *> -> {
                LinkedHashMap<String, Any?>(value.size).also { out ->
                    for ((key, item) in value) {
                        val name = key.toString()
                        out[name] = if (item is Int && name in ID_KEYS) item + idBase else cross(item)
                    }
                }
            }

            is Iterable<*> -> {
                value.map(::cross)
            }

            else -> {
                IosSdk.outgoing(value)
            }
        }

    public companion object {
        /** This SDK's part of the meta event's `toolkit` (rule 41). */
        public const val TOOLKIT: String = "compose"
        private const val SOURCE_MUTATION = 0
        private val ID_KEYS = setOf("id", "parentId", "nextId")
    }
}

@OptIn(ExperimentalTime::class)
private fun milliseconds(): Long = Clock.System.now().toEpochMilliseconds()

private fun afterOnMain(
    milliseconds: Long,
    work: () -> Unit,
) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, milliseconds * NANOSECONDS_IN_A_MILLISECOND), dispatch_get_main_queue()) { work() }
}

private const val NANOSECONDS_IN_A_MILLISECOND = 1_000_000L
