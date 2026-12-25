package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.face.RRMobileGuestFaceProtocol
import kotlinx.cinterop.ExperimentalForeignApi

/** One guest of the iOS SDK's, as its Objective-C face shows it (specs/platforms/ios.md, "A guest"). */
@RRMobileInternalApi
@OptIn(ExperimentalForeignApi::class)
public class IosGuest internal constructor(
    private val face: RRMobileGuestFaceProtocol,
) : GuestPort {
    /** Added to every wireframe ID a guest makes, so its IDs never meet the iOS SDK's. */
    public val idBase: Long get() = face.idBase

    /** Main thread. The options that are data of the recording that runs, or null when none does. */
    public val recording: Map<String, Any?>? get() = options(face.recording)

    /** Main thread. The `UIView` that shows the guest, or null while it has none. */
    public fun setView(view: Any?) {
        face.setView(view)
    }

    override fun tree(
        node: Map<String, Any?>?,
        toolkit: String,
    ) {
        @Suppress("UNCHECKED_CAST")
        face.tree(node as Map<Any?, *>?, toolkit)
    }

    override fun change(data: Map<String, Any?>) {
        @Suppress("UNCHECKED_CAST")
        face.change(data as Map<Any?, *>)
    }

    override fun natives(views: List<Map<String, Any?>>) {
        face.setNativeViews(views)
    }

    public fun plugin(
        name: String,
        payload: Any?,
    ) {
        face.plugin(name, IosSdk.outgoing(payload))
    }

    /** Main thread. */
    public fun leave() {
        face.leave()
    }

    internal companion object {
        fun options(map: Map<Any?, *>?): Map<String, Any?>? {
            @Suppress("UNCHECKED_CAST")
            return IosSdk.incoming(map ?: return null) as? Map<String, Any?>
        }
    }
}

/** Where a guest hands things over: the iOS SDK, or a test. */
@RRMobileInternalApi
public interface GuestPort {
    /** The guest's whole subtree: one wireframe with everything inside it, or null when it shows nothing. */
    public fun tree(
        node: Map<String, Any?>?,
        toolkit: String,
    )

    /** The `data` of one incremental event about the guest's subtree. */
    public fun change(data: Map<String, Any?>)

    /** The native views inside what the guest shows, all of them: `id`, `view`, `mask` when a marker says so, and `ignore`. */
    public fun natives(views: List<Map<String, Any?>>)
}

/**
 * A native view inside a Compose screen (feature spec 014, rules 36 and 38): the wireframe that
 * stands for it, the `UIView`, and what Compose's markers around it say.
 */
@RRMobileInternalApi
public class NativeView(
    public val id: Int,
    public val view: Any,
    public val mask: Boolean?,
    public val ignore: Boolean,
)
