package io.rrmobile.demo.views.shop.checkout

import android.app.Dialog
import android.os.Bundle
import android.view.LayoutInflater
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.FragmentManager
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import io.rrmobile.demo.databinding.ViewsShopCheckoutDialogBinding
import io.rrmobile.demo.shop.data.formatPrice

/**
 * OVL-01: asks before the order is placed, in a second window with a scrim. It tells the
 * checkout that the user said yes with a fragment result named [RESULT].
 */
class PlaceOrderDialog : DialogFragment() {

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val builder = MaterialAlertDialogBuilder(requireContext())
        val binding = ViewsShopCheckoutDialogBinding.inflate(LayoutInflater.from(builder.context))
        val arguments = requireArguments()
        binding.shp09DialogText.text =
            "You will pay ${formatPrice(arguments.getInt(TOTAL))} with the card ending in ${arguments.getString(LAST4)}. " +
            "This is a demo: nothing is charged."
        binding.shp09NotYet.setOnClickListener { dismiss() }
        binding.shp09Confirm.setOnClickListener {
            parentFragmentManager.setFragmentResult(RESULT, Bundle.EMPTY)
            dismiss()
        }
        return builder.setView(binding.root).create()
    }

    companion object {
        /** The fragment result that says the order is to be placed. */
        const val RESULT = "place-order"

        private const val TAG = "place-order"
        private const val TOTAL = "total"
        private const val LAST4 = "last4"

        /** Shows the dialog, unless it is showing already. [total] is in cents. */
        fun show(fragments: FragmentManager, total: Int, last4: String) {
            if (fragments.findFragmentByTag(TAG) != null) return
            PlaceOrderDialog().apply {
                arguments = Bundle().apply {
                    putInt(TOTAL, total)
                    putString(LAST4, last4)
                }
            }.show(fragments, TAG)
        }
    }
}
