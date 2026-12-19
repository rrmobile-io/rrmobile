package io.rrmobile.demo.views.shop.forgot

import android.os.Bundle
import android.text.method.PasswordTransformationMethod
import android.view.View
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.widget.doAfterTextChanged
import androidx.lifecycle.lifecycleScope
import androidx.transition.Transition
import androidx.transition.TransitionManager
import com.google.android.material.textfield.TextInputLayout
import com.google.android.material.transition.MaterialFadeThrough
import com.google.android.material.transition.MaterialSharedAxis
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopForgotBinding
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * SHP-03: forgot password, the same screen as ForgotPasswordScreen in the Compose shop: three
 * steps and a success state.
 *
 * A demo screen: no email is sent, and any six digits are accepted as the code. The steps are
 * four layouts in one frame. One shows at a time, and Material's shared axis transition slides
 * from one to the next (ANI-02); the success state fades and grows in.
 *
 * The code is one EditText with a number keyboard that lies unseen over six boxes, and the new
 * password is an EditText with a look of its own, outside TextInputLayout.
 */
class ForgotPasswordFragment : ShopFragment(R.layout.views_shop_forgot) {

    override val screenName: String get() = "forgot-password"

    private enum class Step(val number: Int) { Email(1), Code(2), NewPassword(3), Done(4) }

    /** The screen's views, while it has them. */
    private var binding: ViewsShopForgotBinding? = null

    // What the views do not save themselves. Text and the email's error are saved by the views.
    private var step = Step.Email
    private var secondsLeft = RESEND_SECONDS
    private var passwordShown = false

    /** Counts [secondsLeft] down while the code step shows. */
    private var countdown: Job? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            step = Step.entries[savedInstanceState.getInt(STATE_STEP)]
            secondsLeft = savedInstanceState.getInt(STATE_SECONDS_LEFT)
            passwordShown = savedInstanceState.getBoolean(STATE_PASSWORD_SHOWN)
        }
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopForgotBinding.bind(view)
        this.binding = binding
        setUpTopBar(binding.topBar, "", onBack = navigator::back)
        // The bottom inset goes on the root, not on the scrolling steps: they get shorter when
        // the keyboard opens, and so scroll the field in use into view.
        applyWindowInsets(view, top = binding.topBar.root, bottom = view)

        val email = binding.shp03StepEmail
        email.shp03Send.setOnClickListener {
            if (email.shp03Email.text?.contains("@") == true) {
                goTo(Step.Code)
            } else {
                email.shp03EmailLayout.showError("Enter a valid email address")
            }
        }

        val code = binding.shp03StepCode
        code.shp03Code.doAfterTextChanged { showCode() }
        code.shp03Resend.setOnClickListener {
            secondsLeft = RESEND_SECONDS
            startCountdown()
        }
        code.shp03ChangeEmail.setOnClickListener { goTo(Step.Email) }
        code.shp03Verify.setOnClickListener { goTo(Step.NewPassword) }

        val password = binding.shp03StepPassword
        password.shp03NewPassword.doAfterTextChanged { showNewPassword() }
        password.shp03PasswordToggle.setOnClickListener {
            passwordShown = !passwordShown
            showNewPassword()
        }
        password.shp03Save.setOnClickListener { goTo(Step.Done) }

        binding.shp03Done.shp03BackToLogin.setOnClickListener { navigator.back() }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        val binding = binding ?: return
        // Typing in the email field takes its error away. The field is listened to from here
        // on, after it got its saved text back: that change is not the user's, and the saved
        // error stays.
        val email = binding.shp03StepEmail
        email.shp03Email.doAfterTextChanged { email.shp03EmailLayout.showError(null) }
        showStep()
        showCode()
        showNewPassword()
        if (step == Step.Code) startCountdown()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(STATE_STEP, step.ordinal)
        outState.putInt(STATE_SECONDS_LEFT, secondsLeft)
        outState.putBoolean(STATE_PASSWORD_SHOWN, passwordShown)
    }

    override fun onDestroyView() {
        countdown = null
        binding = null
        super.onDestroyView()
    }

    /** Moves to [next] with a transition: along the steps' axis, or a fade into the success state. */
    private fun goTo(next: Step) {
        val binding = binding ?: return
        binding.root.findFocus()?.clearFocus()
        WindowCompat.getInsetsController(requireActivity().window, binding.root)
            .hide(WindowInsetsCompat.Type.ime())

        val transition: Transition = if (next == Step.Done) {
            MaterialFadeThrough()
        } else {
            MaterialSharedAxis(MaterialSharedAxis.X, next.number > step.number)
        }
        TransitionManager.beginDelayedTransition(binding.shp03Steps, transition)
        step = next
        showStep()

        // The wait before "Resend code" starts over each time the code step opens.
        countdown?.cancel()
        if (next == Step.Code) {
            secondsLeft = RESEND_SECONDS
            startCountdown()
        }
    }

    /** Shows the layout of [step] and how far along it is. */
    private fun showStep() {
        val binding = binding ?: return
        binding.shp03StepEmail.root.isVisible = step == Step.Email
        binding.shp03StepCode.root.isVisible = step == Step.Code
        binding.shp03StepPassword.root.isVisible = step == Step.NewPassword
        binding.shp03Done.root.isVisible = step == Step.Done
        binding.shp03Progress.isVisible = step != Step.Done
        binding.shp03Progress.setProgressCompat(step.number, true)
        binding.shp03StepCode.shp03CodeSent.text =
            "We sent a code to ${binding.shp03StepEmail.shp03Email.text}. Demo screen: any six digits work."
        binding.shp03.scrollTo(0, 0)
    }

    /** Writes the digits typed so far into the boxes, and marks the box the next one goes in. */
    private fun showCode() {
        val code = binding?.shp03StepCode ?: return
        val digits = code.shp03Code.text
        val boxes = listOf(
            code.shp03CodeDigit1,
            code.shp03CodeDigit2,
            code.shp03CodeDigit3,
            code.shp03CodeDigit4,
            code.shp03CodeDigit5,
            code.shp03CodeDigit6,
        )
        boxes.forEachIndexed { index, box ->
            box.text = digits.getOrNull(index)?.toString().orEmpty()
            box.isSelected = index == digits.length
        }
        code.shp03Verify.isEnabled = digits.length == CODE_LENGTH
    }

    /** The new password, shown or hidden, with what follows from its length. */
    private fun showNewPassword() {
        val password = binding?.shp03StepPassword ?: return
        val field = password.shp03NewPassword
        if (passwordShown != (field.transformationMethod == null)) {
            val cursor = field.selectionEnd
            field.transformationMethod = if (passwordShown) null else PasswordTransformationMethod.getInstance()
            if (cursor >= 0) field.setSelection(cursor)
        }
        password.shp03PasswordToggle.setIconResource(if (passwordShown) R.drawable.ic_visibility_off else R.drawable.ic_visibility)
        password.shp03PasswordToggle.contentDescription = if (passwordShown) "Hide password" else "Show password"

        val longEnough = field.length() >= MIN_PASSWORD_LENGTH
        password.shp03NewPasswordLine.setBackgroundColor(
            requireContext().themeColor(
                if (longEnough) com.google.android.material.R.attr.colorTertiary else com.google.android.material.R.attr.colorOutline,
            ),
        )
        password.shp03NewPasswordCount.text = "${field.length()} characters"
        password.shp03Save.isEnabled = longEnough
    }

    /** Shows [message] under the field, or takes the error away with the line it stood on. */
    private fun TextInputLayout.showError(message: String?) {
        if (message == null) isErrorEnabled = false else error = message
    }

    /** Counts the seconds down to zero, when "Resend code" can be pressed. */
    private fun startCountdown() {
        countdown?.cancel()
        countdown = viewLifecycleOwner.lifecycleScope.launch {
            showResend()
            while (secondsLeft > 0) {
                delay(1000)
                secondsLeft -= 1
                showResend()
            }
        }
    }

    private fun showResend() {
        val resend = binding?.shp03StepCode?.shp03Resend ?: return
        resend.isEnabled = secondsLeft == 0
        resend.text = if (secondsLeft == 0) "Resend code" else "Resend in 0:" + secondsLeft.toString().padStart(2, '0')
    }

    private companion object {
        const val STATE_STEP = "step"
        const val STATE_SECONDS_LEFT = "secondsLeft"
        const val STATE_PASSWORD_SHOWN = "passwordShown"
        const val CODE_LENGTH = 6
        const val MIN_PASSWORD_LENGTH = 8
        const val RESEND_SECONDS = 30
    }
}
