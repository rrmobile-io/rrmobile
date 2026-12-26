@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal.views

import android.view.View
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.Guests
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.NativeWireframe
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.toPoints

/**
 * Records the views that a guest draws in, such as the one that shows Flutter, and the native
 * views inside what it shows (feature spec 012). What the guest itself shows it hands over.
 */
internal class GuestViewReader(
    private val ids: IdRegistry,
    private val density: Float,
    private val walk: ViewWalk,
    private val compose: ComposeDoor?,
    private val contents: ViewContent,
) {
    /** The reading recorded the view of a guest. */
    var met = false
        private set

    /** True while a native view is read that a marker of its guest's ignores: every input inside it is ignored (rule 35). */
    var ignoreInside = false
        private set

    /** Where the root wireframe starts on the screen, in pixels. */
    private var rootX = 0
    private var rootY = 0
    private val guestLocation = IntArray(2)

    /** A reading begins, whose root wireframe starts at ([x], [y]) on the screen, in pixels. */
    fun begin(
        x: Int,
        y: Int,
    ) {
        met = false
        rootX = x
        rootY = y
    }

    /**
     * Records [view], which shows Flutter: with what its [guest] hands over, and with no guest as
     * a placeholder. [hidden] says that the view has a guest that must not show here.
     */
    fun flutter(
        view: View,
        guest: Guest?,
        x: Float,
        y: Float,
        identifier: String?,
        hidden: Boolean,
    ): Wireframe {
        val type = if (guest != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_PLACEHOLDER
        val wireframe = Wireframe(ids.of(view), type, points(x), points(y), points(view.width.toFloat()), points(view.height.toFloat()))
        wireframe.box = view
        wireframe.identifier = identifier
        if (guest == null) {
            wireframe.put("label", "flutter")
            contents.showsSomething = true
            if (hidden) Guests.warnHidden() else Guests.warnNoGuest()
        } else {
            wireframe.guest = guest
            met = true
            // The places of the guest's touches are measured in its view (rule 23).
            view.getLocationOnScreen(guestLocation)
            guest.originX = points((guestLocation[0] - rootX).toFloat())
            guest.originY = points((guestLocation[1] - rootY).toFloat())
            wireframe.natives = natives(guest)
        }
        return wireframe
    }

    /**
     * Reads the native views inside what [guest] shows, each by the rules of any view, from the
     * mask and the ignore the guest's own markers gave it (feature spec 012, rules 33 and 35).
     * A web view to record is left out: its wireframe is the guest's, and has nothing inside it.
     */
    private fun natives(guest: Guest): List<NativeWireframe>? {
        val named = guest.natives
        if (named.isEmpty()) return null
        var list: ArrayList<NativeWireframe>? = null
        for (native in named) {
            if (native.web != null) continue
            val view = native.view
            if (!view.isAttachedToWindow) continue
            val inherited =
                when (native.mask) {
                    true -> Wireframe.MASK_ALWAYS
                    false -> Wireframe.MASK_NEVER
                    null -> Wireframe.MASK_DEFAULT
                }
            ignoreInside = native.ignore
            compose?.ignoreInside = native.ignore
            val read =
                try {
                    // At the start of the guest's wireframe, which has the native view's box.
                    walk.view(view, 0f, 0f, inherited, null)
                } finally {
                    ignoreInside = false
                    compose?.ignoreInside = false
                }
            if (read != null) (list ?: ArrayList<NativeWireframe>().also { list = it }).add(NativeWireframe(native.id, read))
        }
        return list
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}
