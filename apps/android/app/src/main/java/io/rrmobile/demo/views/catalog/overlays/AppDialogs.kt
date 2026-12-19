package io.rrmobile.demo.views.catalog.overlays

import android.app.Dialog
import android.content.DialogInterface
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.widget.ImageButton
import androidx.activity.ComponentDialog
import androidx.appcompat.app.AppCompatDialog
import androidx.appcompat.app.AppCompatDialogFragment
import androidx.core.graphics.ColorUtils
import androidx.core.view.WindowCompat
import androidx.core.view.children
import com.google.android.material.materialswitch.MaterialSwitch
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvl02CardBinding
import io.rrmobile.demo.databinding.ViewsCatOvl02DirectBinding
import io.rrmobile.demo.databinding.ViewsCatOvl02FullBinding
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.min

/*
 * OVL-02: dialogs whose content is a layout of the app. Two are fragments; two are dialogs made
 * directly, which close with their activity and are opened again by the page.
 */

// Whether gift wrap was switched on in the card dialog. The next one starts from it.
private const val KEY_GIFT = "ovl_02_gift"

// Which dialog made directly is open, if one is.
private const val KEY_DIRECT = "ovl_02_direct"
private const val DIRECT_APPCOMPAT = "appcompat"
private const val DIRECT_COMPONENT = "component"

private const val TAG_CARD = "ovl_02_card"
private const val TAG_FULL = "ovl_02_full"

/** OVL-02: the buttons that open a dialog with a layout of the app. */
internal fun OverlayRows.setUpAppDialogs() {
    val row = binding.ovl02
    row.ovl02OpenCard.setOnClickListener {
        if (dialogs.isStateSaved || dialogs.findFragmentByTag(TAG_CARD) != null) return@setOnClickListener
        DeliveryOptionsDialogFragment()
            .apply { arguments = Bundle().apply { putBoolean(KEY_GIFT, state.getBoolean(KEY_GIFT)) } }
            .show(dialogs, TAG_CARD)
    }
    row.ovl02OpenFull.setOnClickListener {
        if (dialogs.isStateSaved || dialogs.findFragmentByTag(TAG_FULL) != null) return@setOnClickListener
        ReviewDialogFragment().show(dialogs, TAG_FULL)
    }
    row.ovl02OpenAppcompat.setOnClickListener { if (!state.containsKey(KEY_DIRECT)) showDirectDialog(DIRECT_APPCOMPAT) }
    row.ovl02OpenComponent.setOnClickListener { if (!state.containsKey(KEY_DIRECT)) showDirectDialog(DIRECT_COMPONENT) }
    // A dialog made directly went away with the page it was opened from. It is opened again.
    state.getString(KEY_DIRECT)?.let(::showDirectDialog)
}

/**
 * An AppCompatDialog or a ComponentDialog made and shown by the page itself, with no fragment
 * around it. Nothing keeps such a dialog when the activity is made again: the page closes it
 * with its view and remembers that it was open.
 */
private fun OverlayRows.showDirectDialog(kind: String) {
    val line = binding.ovl02.ovl02Result
    val name = if (kind == DIRECT_APPCOMPAT) "AppCompatDialog" else "ComponentDialog"
    val dialog: ComponentDialog = if (kind == DIRECT_APPCOMPAT) {
        AppCompatDialog(context).apply { supportRequestWindowFeature(Window.FEATURE_NO_TITLE) }
    } else {
        ComponentDialog(context).apply { requestWindowFeature(Window.FEATURE_NO_TITLE) }
    }
    val content = ViewsCatOvl02DirectBinding.inflate(LayoutInflater.from(context))
    content.ovl02DirectTitle.text = name
    content.ovl02DirectText.text = if (kind == DIRECT_APPCOMPAT) {
        "A dialog of AppCompat made directly, with no fragment and no builder. Its content is a layout of the app."
    } else {
        "The dialog of androidx.activity made directly: the platform's Dialog with a lifecycle and a back dispatcher."
    }
    dialog.setContentView(content.root)
    // A width of its own: left to itself the window is as narrow as its longest word allows.
    val screen = context.resources.displayMetrics
    dialog.window?.setLayout(min(screen.widthPixels - context.dp(48), context.dp(400)), ViewGroup.LayoutParams.WRAP_CONTENT)

    var back = false
    content.ovl02DirectClose.setOnClickListener {
        state.remove(KEY_DIRECT)
        result(line, "$name: Got it")
        dialog.dismiss()
    }
    dialog.onBack {
        back = true
        dialog.cancel()
    }
    dialog.setOnCancelListener {
        state.remove(KEY_DIRECT)
        result(line, "$name: ${closedWithoutAnswer(back)}")
    }
    state.putString(KEY_DIRECT, kind)
    dialog.show()
    closeWithPage("direct-dialog") {
        dialog.setOnCancelListener(null)
        dialog.dismiss()
    }
}

/**
 * The DialogFragment with a layout of the app, shown as a card: a switch and a button. The
 * same as the plain Dialog of the Compose catalog.
 */
internal class DeliveryOptionsDialogFragment : AppCompatDialogFragment() {

    private var back = false

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val dialog = super.onCreateDialog(savedInstanceState)
        dialog.onBack {
            back = true
            dialog.cancel()
        }
        return dialog
    }

    // A dialog's theme has colors of its own for a floating window. The card is laid out with
    // the activity's theme instead, so it has the colors of the page under it.
    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        inflater.cloneInContext(requireActivity()).inflate(R.layout.views_cat_ovl_02_card, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatOvl02CardBinding.bind(view)
        // The switch keeps its own state when the dialog is made again.
        if (savedInstanceState == null) binding.ovl02Gift.isChecked = requireArguments().getBoolean(KEY_GIFT)
        binding.ovl02Done.setOnClickListener {
            report("Done")
            dismiss()
        }
    }

    override fun onStart() {
        super.onStart()
        // The card's own rounded corners, with nothing of the window behind them.
        val screen = resources.displayMetrics
        val context = requireContext()
        dialog?.window?.apply {
            setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
            setLayout(min(screen.widthPixels - context.dp(48), context.dp(400)), ViewGroup.LayoutParams.WRAP_CONTENT)
        }
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        report(if (back) "closed with Back" else "closed by a tap outside")
    }

    private fun report(what: String) {
        val gift = view?.findViewById<MaterialSwitch>(R.id.ovl_02_gift)?.isChecked == true
        reportOverlay(
            LINE_APP_DIALOG,
            "Dialog: $what. Gift wrap is ${if (gift) "on" else "off"}",
            Bundle().apply { putBoolean(KEY_GIFT, gift) },
        )
    }
}

/**
 * The dialog that fills the screen: a toolbar with a close button and Save, and a field. It is
 * still a second window; the page is behind it.
 */
internal class ReviewDialogFragment : AppCompatDialogFragment() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setStyle(STYLE_NORMAL, R.style.ThemeOverlay_Rrmobile_Ovl_FullScreenDialog)
    }

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val dialog = super.onCreateDialog(savedInstanceState)
        dialog.onBack { close("closed with back") }
        return dialog
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        inflater.cloneInContext(requireActivity()).inflate(R.layout.views_cat_ovl_02_full, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatOvl02FullBinding.bind(view)
        val toolbar = binding.ovl02FullToolbar
        toolbar.setNavigationOnClickListener { close("closed with its close button") }
        // The toolbar makes its navigation button itself: it gets its ID here.
        toolbar.children.filterIsInstance<ImageButton>().firstOrNull()?.id = R.id.ovl_02_full_close
        toolbar.setOnMenuItemClickListener { item ->
            if (item.itemId == R.id.ovl_02_full_save) close("Save")
            true
        }
        // The window reaches under the system bars, as the activity's does.
        applyWindowInsets(view, top = binding.ovl02FullBar, bottom = binding.ovl02FullScroll)
    }

    override fun onStart() {
        super.onStart()
        val window = dialog?.window ?: return
        window.setLayout(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        // Dark icons in the system bars over a light page, as in the activity.
        val light = ColorUtils.calculateLuminance(requireActivity().themeColor(android.R.attr.colorBackground)) >= 0.5
        WindowCompat.getInsetsController(window, window.decorView).apply {
            isAppearanceLightStatusBars = light
            isAppearanceLightNavigationBars = light
        }
    }

    private fun close(how: String) {
        reportOverlay(LINE_APP_DIALOG, "Full-screen dialog: $how")
        dismiss()
    }
}
