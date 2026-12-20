package io.rrmobile.reactnative.recorder

import android.content.Context
import com.facebook.react.views.view.ReactViewGroup
import io.rrmobile.android.rrBlock
import io.rrmobile.android.rrIgnore
import io.rrmobile.android.rrMask
import io.rrmobile.android.rrUnmask

/**
 * The native view of the four markers (specs/platforms/react-native.md, "Markers"). It is a
 * React Native view in every way, so it takes the props and styles of a `View`, and it carries its
 * marker as the Android SDK's tag, which holds for every view inside it.
 */
class RRMobileMarkerView(context: Context) : ReactViewGroup(context) {
    /** rrweb's class name of the marker this view carries: rr-block, rr-ignore, rr-mask or rr-unmask. */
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
}
