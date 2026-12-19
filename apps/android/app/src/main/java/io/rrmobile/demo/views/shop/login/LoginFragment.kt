package io.rrmobile.demo.views.shop.login

import android.os.Bundle
import android.view.View
import android.view.inputmethod.EditorInfo
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.widget.doAfterTextChanged
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.withStarted
import com.google.android.material.textfield.TextInputLayout
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopLoginBinding
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * SHP-01: shop log-in, the same screen as LoginScreen in the Compose shop.
 *
 * A demo screen: any email and a password of six characters or more "logs in". Nothing is sent
 * anywhere. What matters to a recorder here is masking: the password is a password field, with
 * the eye button of TextInputLayout to show it, and the email is typed input.
 */
class LoginFragment : ShopFragment(R.layout.views_shop_login) {

    override val screenName: String get() = "login"

    /**
     * The screen's views, while it has them. They save all there is to save themselves: what
     * was typed, the checkbox, each field's error and whether the password shows.
     */
    private var binding: ViewsShopLoginBinding? = null

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopLoginBinding.bind(view)
        this.binding = binding
        setUpTopBar(binding.topBar, "", onBack = navigator::back)
        // The bottom inset goes on the root, not on the scrolling form: the form gets shorter
        // when the keyboard opens, and so scrolls the field in use into view.
        applyWindowInsets(view, top = binding.topBar.root, bottom = view)

        // TextInputLayout makes the eye button itself, under an ID of Material's. It gets the
        // screen's own ID, the one the Compose screen's button has.
        binding.shp01PasswordLayout
            .findViewById<View>(com.google.android.material.R.id.text_input_end_icon)
            .id = R.id.shp_01_password_toggle

        binding.shp01Password.setOnEditorActionListener { _, action, _ ->
            if (action == EditorInfo.IME_ACTION_DONE) submit()
            action == EditorInfo.IME_ACTION_DONE
        }

        binding.shp01Submit.setOnClickListener { submit() }
        binding.shp01Guest.setOnClickListener { navigator.enter(signedIn = false) }
        binding.shp01Forgot.setOnClickListener { navigator.open(ShopScreen.ForgotPassword) }
        binding.shp01SignUp.setOnClickListener { navigator.open(ShopScreen.SignUp) }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        val binding = binding ?: return
        // Typing in a field takes its error away. The fields are listened to from here on,
        // after they got their saved text back: that change is not the user's, and the saved
        // error stays.
        binding.shp01Email.doAfterTextChanged { binding.shp01EmailLayout.showError(null) }
        // The eye button sets the password field's text again, unchanged. That is not typing
        // either.
        var password = binding.shp01Password.text.toString()
        binding.shp01Password.doAfterTextChanged { text ->
            if (text.toString() != password) {
                password = text.toString()
                binding.shp01PasswordLayout.showError(null)
            }
        }
    }

    override fun onDestroyView() {
        binding = null
        super.onDestroyView()
    }

    /** Checks the two fields, then "logs in": a short wait, and the shop opens. */
    private fun submit() {
        val binding = binding ?: return
        if (!binding.shp01Submit.isEnabled) return
        hideKeyboard(binding)
        val emailError = if (binding.shp01Email.text.toString().contains("@")) null else "Enter a valid email address"
        val passwordError = if (binding.shp01Password.length() >= 6) null else "Use at least 6 characters"
        binding.shp01EmailLayout.showError(emailError)
        binding.shp01PasswordLayout.showError(passwordError)
        if (emailError != null || passwordError != null) return

        showLoading(binding, true)
        viewLifecycleOwner.lifecycleScope.launch {
            delay(900)
            // Screens change only while the app is in front.
            viewLifecycleOwner.withStarted {
                showLoading(binding, false)
                navigator.enter(signedIn = true)
            }
        }
    }

    /** While loading, the two main buttons are off and a spinner stands in for "Log in". */
    private fun showLoading(binding: ViewsShopLoginBinding, loading: Boolean) {
        binding.shp01Submit.isEnabled = !loading
        binding.shp01Guest.isEnabled = !loading
        binding.shp01Submit.text = if (loading) "" else "Log in"
        binding.shp01SubmitProgress.isVisible = loading
    }

    /** Shows [message] under the field, or takes the error away with the line it stood on. */
    private fun TextInputLayout.showError(message: String?) {
        if (message == null) isErrorEnabled = false else error = message
    }

    private fun hideKeyboard(binding: ViewsShopLoginBinding) {
        binding.root.findFocus()?.clearFocus()
        WindowCompat.getInsetsController(requireActivity().window, binding.root)
            .hide(WindowInsetsCompat.Type.ime())
    }
}
