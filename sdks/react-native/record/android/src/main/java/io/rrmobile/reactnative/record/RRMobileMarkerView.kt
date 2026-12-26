package io.rrmobile.reactnative.record

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import com.facebook.react.views.view.ReactViewGroup
import io.rrmobile.android.rrBlock
import io.rrmobile.android.rrIgnore
import io.rrmobile.android.rrImageUrl
import io.rrmobile.android.rrMask
import io.rrmobile.android.rrUnmask
import java.util.WeakHashMap

/**
 * The native view of the markers (specs/platforms/react-native.md, "Markers" and "Image URLs"). It
 * is a React Native view in every way, so it takes the props and styles of a `View`. It carries a
 * privacy marker as the Android SDK's tag, which holds for every view inside it, and it gives the
 * address of `<RRImageUrl>` to the image views inside it with the Android SDK's image URL marker.
 */
class RRMobileMarkerView(
    context: Context,
) : ReactViewGroup(context) {
    /** rrweb's class name of the privacy marker this view carries: rr-block, rr-ignore, rr-mask or rr-unmask. */
    var marker: String? = null
        private set

    /** Carries the marker [value], and no other. An unknown value or null carries none. */
    fun setMarker(value: String?) {
        if (value == marker) return
        marker = value
        rrBlock(value == "rr-block")
        rrIgnore(value == "rr-ignore")
        rrMask(value == "rr-mask")
        rrUnmask(value == "rr-unmask")
    }

    /** The address the image views inside this view are recorded by, or null. */
    var imageUrl: String? = null
        private set

    /** The image views this view gave its address to. */
    private val marked = WeakHashMap<ImageView, Boolean>()
    private val handler = Handler(Looper.getMainLooper())
    private var markLater = false

    /**
     * Records the image views inside this view by [value] when it is an http or https address;
     * anything else, or null, takes the address off them ("Image URLs", rules 4 and 5).
     */
    fun setImageUrl(value: String?) {
        val url = value?.takeIf { it.startsWith("http://", true) || it.startsWith("https://", true) }
        if (url == imageUrl) return
        imageUrl = url
        markImages()
    }

    override fun onViewAdded(child: View) {
        super.onViewAdded(child)
        imagesChanged()
    }

    override fun onViewRemoved(child: View) {
        super.onViewRemoved(child)
        imagesChanged()
    }

    /**
     * A view of this view's own came or went. The image views are marked now, and once more after
     * React Native has mounted the rest of what it is mounting, which may put views inside the new one.
     */
    private fun imagesChanged() {
        if (imageUrl == null && marked.isEmpty()) return
        markImages()
        if (markLater) return
        markLater = true
        handler.post {
            markLater = false
            markImages()
        }
    }

    /** Gives the address to every image view inside, and takes it off those that left or lost it. */
    private fun markImages() {
        val url = imageUrl
        val found = ArrayList<ImageView>()
        if (url != null) collect(this, found)
        val before = marked.keys.iterator()
        while (before.hasNext()) {
            val image = before.next()
            if (image !in found) {
                image.rrImageUrl(null)
                before.remove()
            }
        }
        for (image in found) {
            image.rrImageUrl(url)
            marked[image] = true
        }
    }

    /** The image views inside [group]. A marker inside with an address of its own keeps its image views. */
    private fun collect(
        group: ViewGroup,
        found: MutableList<ImageView>,
    ) {
        for (index in 0 until group.childCount) {
            val child = group.getChildAt(index)
            when {
                child is ImageView -> {
                    found.add(child)
                }

                child is RRMobileMarkerView && child.imageUrl != null -> {}

                child is ViewGroup -> {
                    collect(child, found)
                }
            }
        }
    }
}
