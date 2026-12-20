package io.rrmobile.demo.views.shop.profile

import android.content.Context
import android.os.Bundle
import android.os.Parcelable
import android.util.AttributeSet
import android.util.SparseArray
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Checkable
import android.widget.LinearLayout
import androidx.core.content.withStyledAttributes
import androidx.core.os.BundleCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopProfileSwitchRowBinding
import io.rrmobile.demo.views.ui.dp

/**
 * A row of settings that is one switch (SEL-03): an icon, a title, an optional line under it and
 * a MaterialSwitch at the end. A press anywhere on the row toggles it, and the row is what a
 * screen reader and a test see as the switch.
 *
 * The row keeps its own state under its ID, so several rows can share one layout. A row whose
 * state comes from somewhere else sets `android:saveEnabled="false"`.
 */
class SwitchRowView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : LinearLayout(context, attrs), Checkable {

    private val binding = ViewsShopProfileSwitchRowBinding.inflate(LayoutInflater.from(context), this)

    /** Called when the user toggles the row, not when [setChecked] changes it. */
    var onToggled: ((Boolean) -> Unit)? = null

    /** The line under the title. Null or empty hides it. */
    var subtitle: CharSequence?
        get() = binding.profileRowSubtitle.text
        set(value) {
            binding.profileRowSubtitle.text = value
            binding.profileRowSubtitle.visibility = if (value.isNullOrEmpty()) View.GONE else View.VISIBLE
            // A row of two lines is taller, as a list item of two lines is.
            minimumHeight = context.dp(if (value.isNullOrEmpty()) 56 else 72)
        }

    init {
        orientation = HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        setPaddingRelative(context.dp(16), context.dp(8), context.dp(16), context.dp(8))
        context.withStyledAttributes(attrs = intArrayOf(android.R.attr.selectableItemBackground)) {
            background = getDrawable(0)
        }
        context.withStyledAttributes(attrs, R.styleable.ProfileSwitchRow) {
            binding.profileRowIcon.setImageResource(getResourceId(R.styleable.ProfileSwitchRow_profileRowIcon, 0))
            binding.profileRowTitle.text = getString(R.styleable.ProfileSwitchRow_profileRowTitle)
            subtitle = getString(R.styleable.ProfileSwitchRow_profileRowSubtitle)
        }
        isClickable = true
        isFocusable = true
        setOnClickListener {
            toggle()
            onToggled?.invoke(isChecked)
        }
    }

    override fun isChecked(): Boolean = binding.profileRowSwitch.isChecked

    override fun setChecked(checked: Boolean) {
        binding.profileRowSwitch.isChecked = checked
    }

    override fun toggle() {
        isChecked = !isChecked
    }

    override fun setEnabled(enabled: Boolean) {
        super.setEnabled(enabled)
        binding.profileRowSwitch.isEnabled = enabled
        val alpha = if (enabled) 1f else DISABLED_ALPHA
        binding.profileRowIcon.alpha = alpha
        binding.profileRowTitle.alpha = alpha
        binding.profileRowSubtitle.alpha = alpha
    }

    override fun getAccessibilityClassName(): CharSequence = "android.widget.Switch"

    override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        AccessibilityNodeInfoCompat.wrap(info).apply {
            isCheckable = true
            setChecked(
                if (this@SwitchRowView.isChecked) {
                    AccessibilityNodeInfoCompat.CHECKED_STATE_TRUE
                } else {
                    AccessibilityNodeInfoCompat.CHECKED_STATE_FALSE
                },
            )
        }
    }

    // Every row holds views with the same IDs, so the row saves its state itself, under its own ID.
    override fun dispatchSaveInstanceState(container: SparseArray<Parcelable>) = dispatchFreezeSelfOnly(container)

    override fun dispatchRestoreInstanceState(container: SparseArray<Parcelable>) = dispatchThawSelfOnly(container)

    override fun onSaveInstanceState(): Parcelable = Bundle().apply {
        putParcelable(STATE_SUPER, super.onSaveInstanceState())
        putBoolean(STATE_CHECKED, isChecked)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        if (state !is Bundle) {
            super.onRestoreInstanceState(state)
            return
        }
        super.onRestoreInstanceState(BundleCompat.getParcelable(state, STATE_SUPER, Parcelable::class.java))
        isChecked = state.getBoolean(STATE_CHECKED)
    }

    private companion object {
        const val STATE_SUPER = "super"
        const val STATE_CHECKED = "checked"
        const val DISABLED_ALPHA = 0.38f
    }
}
