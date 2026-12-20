package io.rrmobile.demo.views.shop.signup

import android.os.Bundle
import android.view.View
import android.widget.CompoundButton
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.widget.doAfterTextChanged
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.withStarted
import com.google.android.material.checkbox.MaterialCheckBox
import com.google.android.material.datepicker.CalendarConstraints
import com.google.android.material.datepicker.MaterialDatePicker
import com.google.android.material.datepicker.MaterialPickerOnPositiveButtonClickListener
import com.google.android.material.textfield.TextInputLayout
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopSignupBinding
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * SHP-02: sign-up, the same screen as SignUpScreen in the Compose shop.
 *
 * A demo screen: nothing is sent anywhere. It has outlined text fields with different keyboards,
 * two password fields (one shows the character just typed for a moment, the other never does), a
 * field that grows and counts its characters, Material's date picker in a dialog, checkboxes in
 * every state, and progress bars.
 *
 * Nothing is checked until "Create account" is pressed once. From then on the errors follow
 * what is typed.
 */
class SignUpFragment : ShopFragment(R.layout.views_shop_signup) {

    override val screenName: String get() = "sign-up"

    /** The screen's views, while it has them. */
    private var binding: ViewsShopSignupBinding? = null

    // What the views do not save themselves. Text, the checkboxes and whether the password
    // shows are saved by the views.
    private var birthDateMillis: Long? = null
    private var showErrors = false

    /** True while the screen itself changes a checkbox, so the change is not answered again. */
    private var settingChecks = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            birthDateMillis = savedInstanceState.getLong(STATE_BIRTH_DATE, NO_DATE).takeIf { it != NO_DATE }
            showErrors = savedInstanceState.getBoolean(STATE_SHOW_ERRORS)
        }
        // A date picker that was open comes back with the activity, without its listeners.
        (childFragmentManager.findFragmentByTag(DATE_PICKER_TAG) as? MaterialDatePicker<*>)?.let(::listenTo)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopSignupBinding.bind(view)
        this.binding = binding
        setUpTopBar(binding.topBar, "", onBack = navigator::back)
        // The bottom inset goes on the root, not on the scrolling form: the form gets shorter
        // when the keyboard opens, and so scrolls the field in use into view.
        applyWindowInsets(view, top = binding.topBar.root, bottom = view)

        // TextInputLayout makes the eye button itself, under an ID of Material's. It gets the
        // screen's own ID, the one the Compose screen's button has.
        binding.shp02PasswordLayout
            .findViewById<View>(com.google.android.material.R.id.text_input_end_icon)
            .id = R.id.shp_02_password_toggle
        binding.shp02Confirm.transformationMethod = HiddenPasswordTransformationMethod

        binding.shp02Name.doAfterTextChanged { showState() }
        binding.shp02Email.doAfterTextChanged { showState() }
        binding.shp02Password.doAfterTextChanged { showState() }
        binding.shp02Confirm.doAfterTextChanged { showState() }

        binding.shp02BirthDate.setOnClickListener { openDatePicker() }
        binding.shp02BirthDateLayout.setEndIconOnClickListener { openDatePicker() }

        // "Agree to all" turns both boxes under it on or off, and shows a dash when they differ.
        binding.shp02AgreeAll.addOnCheckedStateChangedListener { _, state ->
            if (settingChecks || state == MaterialCheckBox.STATE_INDETERMINATE) return@addOnCheckedStateChangedListener
            settingChecks = true
            binding.shp02Terms.isChecked = state == MaterialCheckBox.STATE_CHECKED
            binding.shp02News.isChecked = state == MaterialCheckBox.STATE_CHECKED
            settingChecks = false
            showState()
        }
        val onBoxChanged = CompoundButton.OnCheckedChangeListener { _, _ ->
            if (!settingChecks) {
                settingChecks = true
                val terms = binding.shp02Terms.isChecked
                val news = binding.shp02News.isChecked
                binding.shp02AgreeAll.checkedState = when {
                    terms && news -> MaterialCheckBox.STATE_CHECKED
                    terms || news -> MaterialCheckBox.STATE_INDETERMINATE
                    else -> MaterialCheckBox.STATE_UNCHECKED
                }
                settingChecks = false
            }
            showState()
        }
        binding.shp02Terms.setOnCheckedChangeListener(onBoxChanged)
        binding.shp02News.setOnCheckedChangeListener(onBoxChanged)

        binding.shp02Submit.setOnClickListener { submit() }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        showState()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putLong(STATE_BIRTH_DATE, birthDateMillis ?: NO_DATE)
        outState.putBoolean(STATE_SHOW_ERRORS, showErrors)
    }

    override fun onDestroyView() {
        binding = null
        super.onDestroyView()
    }

    /**
     * Shows everything that follows from the form's content: the date, the password's strength
     * and, once "Create account" was pressed, the errors. Returns true when the form is valid.
     */
    private fun showState(): Boolean {
        val binding = binding ?: return false
        val password = binding.shp02Password.text?.toString().orEmpty()
        val date = birthDateMillis

        val dateText = date?.let(::formatDate).orEmpty()
        if (binding.shp02BirthDate.text?.toString() != dateText) binding.shp02BirthDate.setText(dateText)
        showStrength(binding, password)

        val nameError = if (binding.shp02Name.text.isNullOrBlank()) "Enter your name" else null
        val emailError = if (binding.shp02Email.text?.contains("@") == true) null else "Enter a valid email address"
        val passwordError = if (password.length >= 8) null else "Use at least 8 characters"
        val confirmError = if (binding.shp02Confirm.text?.toString().orEmpty() == password) null else "The passwords do not match"
        val birthDateError = if (date == null) "Choose your date of birth" else null
        val termsAccepted = binding.shp02Terms.isChecked

        binding.shp02NameLayout.showError(nameError)
        binding.shp02EmailLayout.showError(emailError)
        binding.shp02PasswordLayout.showError(passwordError)
        binding.shp02ConfirmLayout.showError(confirmError)
        binding.shp02BirthDateLayout.showError(birthDateError)
        binding.shp02TermsError.isVisible = showErrors && !termsAccepted

        return termsAccepted &&
            listOf(nameError, emailError, passwordError, confirmError, birthDateError).all { it == null }
    }

    /**
     * Shows [message] under the field when errors are shown at all; otherwise takes the error
     * away with the line it stood on. An error that shows already is left alone, so it does not
     * animate again at every key.
     */
    private fun TextInputLayout.showError(message: String?) {
        val shown = message.takeIf { showErrors }
        if (shown == null) {
            if (isErrorEnabled) isErrorEnabled = false
        } else if (error?.toString() != shown) {
            error = shown
        }
    }

    /** One point each for length, a digit, both cases and a symbol. */
    private fun showStrength(binding: ViewsShopSignupBinding, password: String) {
        val score = listOf(
            password.length >= 8,
            password.any { it.isDigit() },
            password.any { it.isUpperCase() } && password.any { it.isLowerCase() },
            password.any { !it.isLetterOrDigit() },
        ).count { it }
        val (label, color) = when {
            password.isEmpty() -> "" to androidx.appcompat.R.attr.colorPrimary
            score <= 1 -> "Weak" to androidx.appcompat.R.attr.colorError
            score == 2 -> "Fair" to com.google.android.material.R.attr.colorTertiary
            score == 3 -> "Good" to androidx.appcompat.R.attr.colorPrimary
            else -> "Strong" to androidx.appcompat.R.attr.colorPrimary
        }
        binding.shp02Strength.setIndicatorColor(requireContext().themeColor(color))
        binding.shp02Strength.setProgressCompat(if (password.isEmpty()) 0 else score, true)
        binding.shp02StrengthLabel.text = label
    }

    /**
     * Material's date picker in a dialog. It opens on the date chosen before, or on the year
     * 2000, and offers the years 1926 to 2012. Its mode button switches to typing the date.
     */
    private fun openDatePicker() {
        if (childFragmentManager.findFragmentByTag(DATE_PICKER_TAG) != null) return
        val constraints = CalendarConstraints.Builder()
            .setStart(firstOfMonth(1926, Calendar.JANUARY))
            .setEnd(firstOfMonth(2012, Calendar.DECEMBER))
            .setOpenAt(birthDateMillis ?: firstOfMonth(2000, Calendar.JANUARY))
            .build()
        val picker = MaterialDatePicker.Builder.datePicker()
            .setTitleText("Select date")
            .setSelection(birthDateMillis)
            .setCalendarConstraints(constraints)
            .build()
        listenTo(picker)
        picker.show(childFragmentManager, DATE_PICKER_TAG)
    }

    private fun listenTo(picker: MaterialDatePicker<*>) {
        picker.addOnPositiveButtonClickListener(
            MaterialPickerOnPositiveButtonClickListener<Any?> { selection ->
                if (selection is Long) birthDateMillis = selection
                showState()
            },
        )
        // The picker makes its own view. It gets the ID the Compose screen's picker has.
        picker.viewLifecycleOwnerLiveData.observe(picker) { owner ->
            if (owner != null) picker.view?.id = R.id.shp_02_date_picker
        }
    }

    /** Checks the form, then "creates the account": a short wait, and the shop opens. */
    private fun submit() {
        val binding = binding ?: return
        if (!binding.shp02Submit.isEnabled) return
        binding.root.findFocus()?.clearFocus()
        WindowCompat.getInsetsController(requireActivity().window, binding.root)
            .hide(WindowInsetsCompat.Type.ime())
        showErrors = true
        if (!showState()) return

        showLoading(binding, true)
        viewLifecycleOwner.lifecycleScope.launch {
            delay(1200)
            // Screens change only while the app is in front.
            viewLifecycleOwner.withStarted {
                showLoading(binding, false)
                navigator.enter(signedIn = true)
            }
        }
    }

    /** While loading, a bar runs under the top bar and a spinner stands in for "Create account". */
    private fun showLoading(binding: ViewsShopSignupBinding, loading: Boolean) {
        binding.shp02Progress.isVisible = loading
        binding.shp02Submit.isEnabled = !loading
        binding.shp02Submit.text = if (loading) "" else "Create account"
        binding.shp02SubmitProgress.isVisible = loading
    }

    private companion object {
        const val STATE_BIRTH_DATE = "birthDate"
        const val STATE_SHOW_ERRORS = "showErrors"
        const val NO_DATE = Long.MIN_VALUE
        const val DATE_PICKER_TAG = "birth-date"

        private val utc: TimeZone = TimeZone.getTimeZone("UTC")

        /** The date picker's values are midnight UTC, so they are made and formatted in UTC. */
        fun firstOfMonth(year: Int, month: Int): Long =
            Calendar.getInstance(utc).apply {
                clear()
                set(year, month, 1)
            }.timeInMillis

        fun formatDate(millis: Long): String =
            SimpleDateFormat("d MMMM yyyy", Locale.US).apply { timeZone = utc }.format(Date(millis))
    }
}
