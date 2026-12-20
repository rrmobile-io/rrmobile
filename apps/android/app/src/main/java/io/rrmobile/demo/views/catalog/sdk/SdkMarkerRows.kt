package io.rrmobile.demo.views.catalog.sdk

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.widget.FrameLayout
import com.google.android.material.chip.ChipGroup
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSdk02BodyBinding
import io.rrmobile.demo.databinding.ViewsCatSdkBinding
import io.rrmobile.demo.databinding.ViewsCatSdkV01NoneBinding
import io.rrmobile.demo.databinding.ViewsCatSdkV02NoneBinding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.loadImage

private const val KEY_MASK_CHOICE = "sdk_02_choice"
private const val KEY_NOTE = "sdk_02_note"
private const val KEY_BLOCK_CHOICE = "sdk_v01_choice"
private const val KEY_TRACKED = "sdk_v01_tracked"
private const val KEY_IGNORE_CHOICE = "sdk_v02_choice"
private const val KEY_GIFT = "sdk_v02_field"
private const val KEY_TIP = "sdk_v02_slider"
private const val KEY_DOOR = "sdk_v02_switch"

/**
 * SDK-02, SDK-V01 and SDK-V02: a chip chooses the marker of a view. The marker is the view's tag,
 * written in the layout, so each choice is a layout of its own with the same views and IDs: the
 * row's host shows the one chosen. What the user typed or set is carried over to the next copy.
 */
internal class SdkMarkerRows(binding: ViewsCatSdkBinding, savedInstanceState: Bundle?) {

    private var binding: ViewsCatSdkBinding? = binding

    private var maskChoice = savedInstanceState?.getInt(KEY_MASK_CHOICE) ?: 0
    private var note: String? = savedInstanceState?.getString(KEY_NOTE)
    private var blockChoice = savedInstanceState?.getInt(KEY_BLOCK_CHOICE) ?: 0
    private var tracked = savedInstanceState?.getInt(KEY_TRACKED) ?: 0
    private var ignoreChoice = savedInstanceState?.getInt(KEY_IGNORE_CHOICE) ?: 0
    private var gift: String? = savedInstanceState?.getString(KEY_GIFT)
    private var tip: Float? = savedInstanceState?.takeIf { it.containsKey(KEY_TIP) }?.getFloat(KEY_TIP)
    private var door: Boolean? = savedInstanceState?.takeIf { it.containsKey(KEY_DOOR) }?.getBoolean(KEY_DOOR)

    init {
        choose(binding.sdk02.sdk02Marker, binding.sdk02.sdk02Host, maskChoice, MASK_LAYOUTS, ::keepNote) { choice, view ->
            maskChoice = choice
            val body = ViewsCatSdk02BodyBinding.bind(view)
            note?.let { body.sdk02Note.setText(it) }
        }
        showTracked()
        choose(binding.sdkV01.sdkV01Marker, binding.sdkV01.sdkV01Host, blockChoice, BLOCK_LAYOUTS, {}) { choice, view ->
            blockChoice = choice
            // Both layouts have the same views and IDs, so one binding class reads either.
            val body = ViewsCatSdkV01NoneBinding.bind(view).sdkV01Body
            body.sdkV01Photo.loadImage(DemoImages.product(7))
            body.sdkV01Button.setOnClickListener {
                tracked += 1
                showTracked()
            }
        }
        choose(binding.sdkV02.sdkV02Marker, binding.sdkV02.sdkV02Host, ignoreChoice, IGNORE_LAYOUTS, ::keepControls) { choice, view ->
            ignoreChoice = choice
            // Both layouts have the same views and IDs, so one binding class reads either.
            val controls = ViewsCatSdkV02NoneBinding.bind(view)
            gift?.let { controls.sdkV02Field.setText(it) }
            tip?.let { controls.sdkV02Slider.value = it }
            door?.let { controls.sdkV02Switch.isChecked = it }
        }
    }

    /**
     * Makes [group]'s chips put the layout of the chosen marker in [host]. [keep] reads the values
     * of the copy that goes, [show] sets up the copy that comes.
     */
    private fun choose(
        group: ChipGroup,
        host: FrameLayout,
        selected: Int,
        layouts: List<Int>,
        keep: (View) -> Unit,
        show: (Int, View) -> Unit,
    ) {
        var shown = -1
        group.choices(selected) { choice ->
            if (choice == shown) return@choices
            host.getChildAt(0)?.let(keep)
            host.removeAllViews()
            val view = LayoutInflater.from(host.context).inflate(layouts[choice], host, false)
            host.addView(view)
            shown = choice
            show(choice, view)
        }
    }

    private fun keepNote(view: View) {
        note = ViewsCatSdk02BodyBinding.bind(view).sdk02Note.text?.toString()
    }

    private fun keepControls(view: View) {
        val controls = ViewsCatSdkV02NoneBinding.bind(view)
        gift = controls.sdkV02Field.text?.toString()
        tip = controls.sdkV02Slider.value
        door = controls.sdkV02Switch.isChecked
    }

    private fun showTracked() {
        binding?.sdkV01?.sdkV01Result?.text = "Taps on Track order: $tracked"
    }

    fun save(outState: Bundle) {
        val binding = binding
        if (binding != null) {
            binding.sdk02.sdk02Host.getChildAt(0)?.let(::keepNote)
            binding.sdkV02.sdkV02Host.getChildAt(0)?.let(::keepControls)
        }
        outState.putInt(KEY_MASK_CHOICE, maskChoice)
        note?.let { outState.putString(KEY_NOTE, it) }
        outState.putInt(KEY_BLOCK_CHOICE, blockChoice)
        outState.putInt(KEY_TRACKED, tracked)
        outState.putInt(KEY_IGNORE_CHOICE, ignoreChoice)
        gift?.let { outState.putString(KEY_GIFT, it) }
        tip?.let { outState.putFloat(KEY_TIP, it) }
        door?.let { outState.putBoolean(KEY_DOOR, it) }
    }

    fun destroyView() {
        binding = null
    }

    private companion object {
        val MASK_LAYOUTS = listOf(R.layout.views_cat_sdk_02_none, R.layout.views_cat_sdk_02_mask, R.layout.views_cat_sdk_02_unmask)

        val BLOCK_LAYOUTS = listOf(R.layout.views_cat_sdk_v01_none, R.layout.views_cat_sdk_v01_block)

        val IGNORE_LAYOUTS = listOf(R.layout.views_cat_sdk_v02_none, R.layout.views_cat_sdk_v02_ignore)
    }
}
