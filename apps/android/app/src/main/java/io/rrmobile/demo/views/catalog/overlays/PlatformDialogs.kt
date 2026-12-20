package io.rrmobile.demo.views.catalog.overlays

import android.app.DatePickerDialog
import android.app.Dialog
import android.app.ProgressDialog
import android.app.TimePickerDialog
import android.content.DialogInterface
import android.os.Bundle
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentManager
import java.util.Calendar

/*
 * OVL-V02: the dialogs of android.app, with the platform's own look and views. Old apps and
 * apps without Material Components show these.
 */

private const val KIND_ALERT = "alert"
private const val KIND_DATE = "date"
private const val KIND_TIME = "time"
private const val KIND_SPINNER = "spinner"
private const val KIND_BAR = "bar"

/** OVL-V02: the buttons that open a dialog of the platform. */
internal fun OverlayRows.setUpPlatformDialogs() {
    val row = binding.ovlV02
    row.ovlV02OpenAlert.setOnClickListener { PlatformDialogFragment.show(dialogs, KIND_ALERT) }
    row.ovlV02OpenDate.setOnClickListener { PlatformDialogFragment.show(dialogs, KIND_DATE) }
    row.ovlV02OpenTime.setOnClickListener { PlatformDialogFragment.show(dialogs, KIND_TIME) }
    row.ovlV02OpenSpinner.setOnClickListener { PlatformDialogFragment.show(dialogs, KIND_SPINNER) }
    row.ovlV02OpenBar.setOnClickListener { PlatformDialogFragment.show(dialogs, KIND_BAR) }
}

/**
 * One dialog of the platform. Which one is in its arguments. The fragment around it keeps it
 * open when the activity is made again; the dialog itself is the platform's alone.
 */
internal class PlatformDialogFragment : DialogFragment() {

    private val kind: String get() = requireArguments().getString(ARG_KIND).orEmpty()

    private var back = false

    // ProgressDialog is deprecated, and shown on purpose: old apps still use it.
    @Suppress("DEPRECATION")
    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val context = requireContext()
        val dialog: Dialog = when (kind) {
            KIND_DATE -> DatePickerDialog(
                context,
                { _, year, month, day -> report(formatDate(year, month, day)) },
                2026,
                Calendar.DECEMBER,
                24,
            ).apply {
                // The dialog's own Cancel button cancels it, as a tap outside does. This one
                // says that it was the button.
                setButton(DialogInterface.BUTTON_NEGATIVE, "Cancel") { _, _ -> report("Cancel") }
            }

            KIND_TIME -> TimePickerDialog(
                context,
                { _, hour, minute -> report(formatTime(hour, minute, is24Hour = false)) },
                9,
                30,
                false,
            ).apply {
                setButton(DialogInterface.BUTTON_NEGATIVE, "Cancel") { _, _ -> report("Cancel") }
            }

            // The spinner turns for as long as the dialog is open.
            KIND_SPINNER -> ProgressDialog(context).apply {
                setProgressStyle(ProgressDialog.STYLE_SPINNER)
                setTitle("Placing your order")
                setMessage("One moment")
                setButton(DialogInterface.BUTTON_NEGATIVE, "Stop") { _, _ -> report("Stop") }
            }

            KIND_BAR -> ProgressDialog(context).apply {
                setProgressStyle(ProgressDialog.STYLE_HORIZONTAL)
                setTitle("Sending your photos")
                setMessage("2 of 5 sent")
                max = 5
                setButton(DialogInterface.BUTTON_POSITIVE, "Close") { _, _ -> report("Close") }
            }

            else -> android.app.AlertDialog.Builder(context)
                .setTitle("Clear your bag?")
                .setMessage("All three items leave your bag.")
                .setPositiveButton("Clear") { _, _ -> report("Clear") }
                .setNegativeButton("Keep") { _, _ -> report("Keep") }
                .create()
        }
        dialog.onBack {
            back = true
            dialog.cancel()
        }
        return dialog
    }

    @Suppress("DEPRECATION")
    override fun onStart() {
        super.onStart()
        // A ProgressDialog takes its progress only once it is shown.
        if (kind == KIND_BAR) (dialog as? ProgressDialog)?.progress = 2
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        report(closedWithoutAnswer(back))
    }

    private fun report(what: String) {
        val name = when (kind) {
            KIND_DATE -> "DatePickerDialog"
            KIND_TIME -> "TimePickerDialog"
            KIND_SPINNER -> "ProgressDialog with a spinner"
            KIND_BAR -> "ProgressDialog with a bar"
            else -> "android.app.AlertDialog"
        }
        reportOverlay(LINE_PLATFORM_DIALOG, "$name: $what")
    }

    companion object {
        private const val ARG_KIND = "kind"
        private const val TAG = "ovl_platform"

        /** Shows the dialog [kind], unless one is open already. */
        fun show(manager: FragmentManager, kind: String) {
            if (manager.isStateSaved || manager.findFragmentByTag(TAG) != null) return
            PlatformDialogFragment()
                .apply { arguments = Bundle().apply { putString(ARG_KIND, kind) } }
                .show(manager, TAG)
        }
    }
}
