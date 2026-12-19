package io.rrmobile.demo.views.catalog.overlays

import android.app.Dialog
import android.content.Context
import android.content.DialogInterface
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatDialogFragment
import androidx.fragment.app.FragmentManager
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvlV01InputBinding
import io.rrmobile.demo.databinding.ViewsCatOvlV01RowBinding
import io.rrmobile.demo.shop.data.ShopAccount
import com.google.android.material.R as MaterialR

/*
 * OVL-01 and OVL-V01: alert dialogs. Every one is built in AlertDialogFragment, so an open
 * dialog is still open, with what was chosen in it, after the activity is made again.
 */

// OVL-01: which alert dialog.
private const val KIND_ALERT = "alert"
private const val KIND_CENTERED = "centered"
private const val KIND_THREE = "three"
private const val KIND_PLAIN = "plain"

// OVL-V01: which list dialog.
private const val KIND_ITEMS = "items"
private const val KIND_SINGLE = "single"
private const val KIND_MULTI = "multi"
private const val KIND_INPUT = "input"
private const val KIND_ADAPTER = "adapter"

// What the list dialogs remember for the next time one opens.
private const val KEY_DELIVERY = "ovl_v01_delivery"
private const val KEY_NOTICES = "ovl_v01_notices"
private const val KEY_LIST_NAME = "ovl_v01_list_name"

private val Deliveries = arrayOf("Standard, 3 to 5 days", "Express, next day", "Pick up in a store")
private val Notices = arrayOf("Price drops", "Back in stock", "New arrivals")

/** OVL-01: the buttons that open an alert dialog. */
internal fun OverlayRows.setUpAlertDialogs() {
    val row = binding.ovl01
    row.ovl01OpenAlert.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_ALERT) }
    row.ovl01OpenCentered.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_CENTERED) }
    row.ovl01OpenThree.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_THREE) }
    row.ovl01OpenPlain.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_PLAIN) }
}

/** OVL-V01: the buttons that open a dialog with a list or a field inside. */
internal fun OverlayRows.setUpListDialogs() {
    val row = binding.ovlV01
    row.ovlV01OpenItems.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_ITEMS) }
    row.ovlV01OpenSingle.setOnClickListener {
        AlertDialogFragment.show(dialogs, KIND_SINGLE, Bundle().apply { putInt(KEY_DELIVERY, state.getInt(KEY_DELIVERY)) })
    }
    row.ovlV01OpenMulti.setOnClickListener {
        AlertDialogFragment.show(dialogs, KIND_MULTI, Bundle().apply { putBooleanArray(KEY_NOTICES, state.getBooleanArray(KEY_NOTICES)) })
    }
    row.ovlV01OpenInput.setOnClickListener {
        AlertDialogFragment.show(dialogs, KIND_INPUT, Bundle().apply { putString(KEY_LIST_NAME, state.getString(KEY_LIST_NAME)) })
    }
    row.ovlV01OpenAdapter.setOnClickListener { AlertDialogFragment.show(dialogs, KIND_ADAPTER) }
}

/**
 * One alert dialog of OVL-01 or OVL-V01. Which one is in its arguments.
 *
 * The dialog tells the section which button or row was pressed, or that it was closed with
 * nothing pressed and how: with Back, or by a tap outside it.
 */
internal class AlertDialogFragment : AppCompatDialogFragment() {

    private val kind: String get() = requireArguments().getString(ARG_KIND).orEmpty()

    // Back was pressed: the dialog is canceled next, as it is by a tap outside.
    private var back = false

    // The row chosen in the single-choice list, and the rows checked in the multiple-choice one.
    private var delivery = 0
    private var notices = BooleanArray(Notices.size)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val from = savedInstanceState ?: requireArguments()
        delivery = from.getInt(KEY_DELIVERY)
        from.getBooleanArray(KEY_NOTICES)?.let { notices = it.copyOf(Notices.size) }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_DELIVERY, delivery)
        outState.putBooleanArray(KEY_NOTICES, notices)
    }

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val context = requireContext()
        val dialog = when (kind) {
            KIND_CENTERED -> MaterialAlertDialogBuilder(context, MaterialR.style.ThemeOverlay_Material3_MaterialAlertDialog_Centered)
                .setIcon(dialogIcon(context, R.drawable.ic_favorite_border))
                .setTitle("Move to your wishlist?")
                .setMessage("The linen shirt leaves your bag and waits in your wishlist.")
                .setPositiveButton("Move") { _, _ -> report("Move") }
                .setNegativeButton("Cancel") { _, _ -> report("Cancel") }
                .create()

            KIND_THREE -> MaterialAlertDialogBuilder(context)
                .setTitle("Save this address?")
                .setMessage("You can use it again at the next checkout.")
                .setPositiveButton("Save") { _, _ -> report("Save") }
                .setNegativeButton("Not now") { _, _ -> report("Not now") }
                .setNeutralButton("Never ask") { _, _ -> report("Never ask") }
                .create()

            // AppCompat's own builder: the same dialog class without Material's background and
            // insets.
            KIND_PLAIN -> AlertDialog.Builder(context)
                .setTitle("Leave the checkout?")
                .setMessage("Your bag is kept. You can come back to it at any time.")
                .setPositiveButton("Leave") { _, _ -> report("Leave") }
                .setNegativeButton("Stay") { _, _ -> report("Stay") }
                .create()

            KIND_ITEMS -> MaterialAlertDialogBuilder(context)
                .setTitle("Sort by")
                .setItems(R.array.views_cat_ovl_sorts) { _, which ->
                    report(resources.getStringArray(R.array.views_cat_ovl_sorts)[which])
                }
                .create()

            KIND_SINGLE -> MaterialAlertDialogBuilder(context)
                .setTitle("Delivery")
                .setSingleChoiceItems(Deliveries, delivery) { _, which -> delivery = which }
                .setPositiveButton("OK") { _, _ -> report(Deliveries[delivery], Bundle().apply { putInt(KEY_DELIVERY, delivery) }) }
                .setNegativeButton("Cancel") { _, _ -> report("Cancel") }
                .create()

            KIND_MULTI -> MaterialAlertDialogBuilder(context)
                .setTitle("Notify me about")
                .setMultiChoiceItems(Notices, notices) { _, which, checked -> notices[which] = checked }
                .setPositiveButton("OK") { _, _ ->
                    val chosen = Notices.filterIndexed { index, _ -> notices[index] }
                    report(if (chosen.isEmpty()) "nothing" else chosen.joinToString(), Bundle().apply { putBooleanArray(KEY_NOTICES, notices) })
                }
                .setNegativeButton("Cancel") { _, _ -> report("Cancel") }
                .create()

            KIND_INPUT -> {
                val builder = MaterialAlertDialogBuilder(context)
                val field = ViewsCatOvlV01InputBinding.inflate(LayoutInflater.from(builder.context))
                // The field keeps its own text when the dialog is made again.
                if (savedInstanceState == null) field.ovlV01Input.setText(requireArguments().getString(KEY_LIST_NAME))
                builder
                    .setTitle("Name this list")
                    .setView(field.root)
                    .setPositiveButton("Save") { _, _ ->
                        val name = field.ovlV01Input.text?.toString()?.trim().orEmpty()
                        report(if (name.isEmpty()) "Save, with no name" else "Save, as $name", Bundle().apply { putString(KEY_LIST_NAME, name) })
                    }
                    .setNegativeButton("Cancel") { _, _ -> report("Cancel") }
                    .create()
            }

            KIND_ADAPTER -> {
                val builder = MaterialAlertDialogBuilder(context)
                val stores = ShopAccount.stores.take(4)
                builder
                    .setTitle("Pick a store")
                    .setAdapter(StoreAdapter(builder.context, stores.map { it.name to "${it.street}, ${it.distance}" })) { _, which ->
                        report(stores[which].name)
                    }
                    .create()
            }

            else -> MaterialAlertDialogBuilder(context)
                .setIcon(dialogIcon(context, R.drawable.ic_delete))
                .setTitle("Remove this item?")
                .setMessage("The linen shirt leaves your bag. You can add it again from the shop.")
                .setPositiveButton("Remove") { _, _ -> report("Remove") }
                .setNegativeButton("Keep") { _, _ -> report("Keep") }
                .create()
        }
        dialog.onBack {
            back = true
            dialog.cancel()
        }
        return dialog
    }

    override fun onStart() {
        super.onStart()
        // The builder makes the buttons, so the first dialog's get their IDs here.
        if (kind != KIND_ALERT) return
        val dialog = requireDialog() as AlertDialog
        dialog.getButton(AlertDialog.BUTTON_POSITIVE)?.id = R.id.ovl_01_confirm
        dialog.getButton(AlertDialog.BUTTON_NEGATIVE)?.id = R.id.ovl_01_dismiss
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        report(closedWithoutAnswer(back))
    }

    private fun report(what: String, remember: Bundle? = null) {
        val (line, name) = when (kind) {
            KIND_ALERT -> LINE_ALERT to "AlertDialog"
            KIND_CENTERED -> LINE_ALERT to "Centered AlertDialog"
            KIND_THREE -> LINE_ALERT to "AlertDialog with three buttons"
            KIND_PLAIN -> LINE_ALERT to "AlertDialog.Builder"
            KIND_ITEMS -> LINE_LIST_DIALOG to "Items"
            KIND_SINGLE -> LINE_LIST_DIALOG to "Single choice"
            KIND_MULTI -> LINE_LIST_DIALOG to "Multiple choice"
            KIND_INPUT -> LINE_LIST_DIALOG to "Field"
            else -> LINE_LIST_DIALOG to "Adapter"
        }
        reportOverlay(line, "$name: $what", remember)
    }

    companion object {
        private const val ARG_KIND = "kind"
        private const val TAG = "ovl_alert"

        /** Shows the dialog [kind], unless one is open already. [arguments] has what it starts from. */
        fun show(manager: FragmentManager, kind: String, arguments: Bundle = Bundle()) {
            if (manager.isStateSaved || manager.findFragmentByTag(TAG) != null) return
            arguments.putString(ARG_KIND, kind)
            AlertDialogFragment().apply { this.arguments = arguments }.show(manager, TAG)
        }
    }
}

/** OVL-V01: the rows of the dialog that gets them from an adapter: a store and where it is. */
private class StoreAdapter(
    private val context: Context,
    private val stores: List<Pair<String, String>>,
) : BaseAdapter() {

    override fun getCount(): Int = stores.size

    override fun getItem(position: Int): Any = stores[position]

    override fun getItemId(position: Int): Long = position.toLong()

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val row = if (convertView != null) {
            ViewsCatOvlV01RowBinding.bind(convertView)
        } else {
            ViewsCatOvlV01RowBinding.inflate(LayoutInflater.from(context), parent, false)
        }
        row.ovlV01RowTitle.text = stores[position].first
        row.ovlV01RowNote.text = stores[position].second
        return row.root
    }
}
