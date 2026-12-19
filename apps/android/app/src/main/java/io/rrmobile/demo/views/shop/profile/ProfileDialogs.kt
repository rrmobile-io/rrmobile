package io.rrmobile.demo.views.shop.profile

import android.app.Dialog
import android.content.Context
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.annotation.DrawableRes
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.content.res.AppCompatResources
import androidx.fragment.app.DialogFragment
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopProfileLanguageBinding
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.shop.ShopNavigator
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/*
 * The two dialogs of the profile screen (OVL-01). Each is a DialogFragment, so it is still open
 * after the activity is made again. Both have their icon above a centered title, as the Compose
 * shop's dialogs do.
 */

/** A choice of two languages. The text stays English; Arabic turns the layout right to left (THM-04). */
class LanguageDialogFragment : DialogFragment() {

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val builder = MaterialAlertDialogBuilder(
            requireContext(),
            MaterialR.style.ThemeOverlay_Material3_MaterialAlertDialog_Centered,
        )
        val binding = ViewsShopProfileLanguageBinding.inflate(LayoutInflater.from(builder.context))
        val rightToLeft = AppSettingsHolder.state.settings.rightToLeft
        binding.shp10LanguageChoices.check(if (rightToLeft) R.id.shp_10_language_ar else R.id.shp_10_language_en)
        // A press on either choice closes the dialog, the one that is chosen already too.
        binding.shp10LanguageEn.setOnClickListener { choose(rightToLeft = false) }
        binding.shp10LanguageAr.setOnClickListener { choose(rightToLeft = true) }
        return builder
            .setIcon(dialogIcon(builder.context, R.drawable.ic_language))
            .setTitle("Language")
            .setView(binding.root)
            .setPositiveButton("Close", null)
            .create()
    }

    private fun choose(rightToLeft: Boolean) {
        val state = AppSettingsHolder.state
        val changed = state.settings.rightToLeft != rightToLeft
        if (changed) state.settings = state.settings.copy(rightToLeft = rightToLeft)
        val activity = activity as? ViewsBaseActivity
        dismiss()
        // The activity is made again with the new direction.
        if (changed) activity?.settingsChanged()
    }
}

/** Asks before logging out. */
class LogOutDialogFragment : DialogFragment() {

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val builder = MaterialAlertDialogBuilder(
            requireContext(),
            MaterialR.style.ThemeOverlay_Material3_MaterialAlertDialog_Centered,
        )
        return builder
            .setIcon(dialogIcon(builder.context, R.drawable.ic_logout))
            .setTitle("Log out?")
            .setMessage("Your bag stays on this phone. You can log in again at any time.")
            .setPositiveButton("Log out") { _, _ -> (requireActivity() as ShopNavigator).logOut() }
            .setNegativeButton("Cancel", null)
            .create()
    }

    override fun onStart() {
        super.onStart()
        // The builder makes the dialog's panel and its buttons, so they get their IDs here.
        val dialog = requireDialog() as AlertDialog
        dialog.findViewById<ViewGroup>(android.R.id.content)?.getChildAt(0)?.id = R.id.shp_10_logout_dialog
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).id = R.id.shp_10_logout_confirm
    }
}

/** One of the app's icons in the color a dialog's icon has. The icons are black with no tint of their own. */
private fun dialogIcon(context: Context, @DrawableRes icon: Int): Drawable? =
    AppCompatResources.getDrawable(context, icon)?.mutate()?.apply {
        setTint(context.themeColor(MaterialR.attr.colorSecondary))
    }
