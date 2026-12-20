package io.rrmobile.demo.views.catalog.selection

import android.content.Context
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.util.SparseArray
import android.widget.FrameLayout
import androidx.core.os.BundleCompat

/**
 * A frame that keeps the saved state of the views inside it apart from the rest of the screen.
 *
 * A screen saves the state of its views by their IDs. A widget made of several views, such as a
 * TimePicker, gives the views inside it the same IDs every time, so two of them on one screen
 * would hand each other their state when the activity is made again. Each one goes in a frame
 * like this, and the frame has an ID of its own.
 */
class OwnStateLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {

    // The screen saves and restores only the frame. The frame does it for what it holds.
    override fun dispatchSaveInstanceState(container: SparseArray<Parcelable>) = dispatchFreezeSelfOnly(container)

    override fun dispatchRestoreInstanceState(container: SparseArray<Parcelable>) = dispatchThawSelfOnly(container)

    override fun onSaveInstanceState(): Parcelable {
        val inside = SparseArray<Parcelable>()
        for (index in 0 until childCount) getChildAt(index).saveHierarchyState(inside)
        return Bundle().apply {
            putParcelable(KEY_FRAME, super.onSaveInstanceState())
            putSparseParcelableArray(KEY_INSIDE, inside)
        }
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        if (state !is Bundle) {
            super.onRestoreInstanceState(state)
            return
        }
        super.onRestoreInstanceState(BundleCompat.getParcelable(state, KEY_FRAME, Parcelable::class.java))
        val inside = BundleCompat.getSparseParcelableArray(state, KEY_INSIDE, Parcelable::class.java) ?: return
        for (index in 0 until childCount) getChildAt(index).restoreHierarchyState(inside)
    }

    private companion object {
        const val KEY_FRAME = "frame"
        const val KEY_INSIDE = "inside"
    }
}
