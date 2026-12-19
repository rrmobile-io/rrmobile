package io.rrmobile.demo.views.shop.checkout

import android.text.Editable
import android.text.Selection
import android.text.TextWatcher
import android.widget.EditText
import androidx.core.widget.doAfterTextChanged
import io.rrmobile.demo.databinding.ViewsShopCheckoutPaymentBinding
import io.rrmobile.demo.shop.data.ShopAccount

/**
 * The payment step of the checkout. The number is shown in groups of four (INP-08) and the
 * expiry as "12/34" (INP-03) while they are typed. The drawn card above the fields fills in as
 * the user types. The values this class gives are the digits alone.
 */
internal class CardForm(private val binding: ViewsShopCheckoutPaymentBinding) {

    /** Marks the fields that are not filled in. The marks follow the typing while this is on. */
    var showErrors = false
        set(value) {
            field = value
            showInvalid()
        }

    val number: String get() = binding.shp09CardNumber.value.filter(Char::isDigit)

    /** "1234" for 12/34. */
    val expiry: String get() = binding.shp09CardExpiry.value.filter(Char::isDigit)
    val cvv: String get() = binding.shp09CardCvv.value
    val name: String get() = binding.shp09CardName.value

    val last4: String get() = number.takeLast(4)

    /** "12/34". */
    val expiryText: String get() = withSlash(expiry)

    val isComplete: Boolean
        get() = number.length == NUMBER_DIGITS && expiry.length == EXPIRY_DIGITS && cvv.length >= MIN_CVV_DIGITS && name.isNotBlank()

    init {
        binding.shp09CardNumber.addTextChangedListener(
            DigitsPattern(NUMBER_DIGITS) { digits -> digits.chunked(4).joinToString(" ") },
        )
        binding.shp09CardExpiry.addTextChangedListener(DigitsPattern(EXPIRY_DIGITS, ::withSlash))
        listOf(binding.shp09CardNumber, binding.shp09CardExpiry, binding.shp09CardCvv, binding.shp09CardName).forEach { field ->
            field.doAfterTextChanged {
                showPreview()
                if (showErrors) showInvalid()
            }
        }
        // The card number that payment providers publish for testing, never a real card.
        binding.shp09TestCard.setOnClickListener {
            binding.shp09CardNumber.type(ShopAccount.TEST_CARD_NUMBER)
            binding.shp09CardExpiry.type(ShopAccount.TEST_CARD_EXPIRY)
            binding.shp09CardCvv.type(ShopAccount.TEST_CARD_CVV)
            binding.shp09CardName.type(ShopAccount.customer.fullName)
        }
        showPreview()
    }

    private fun showPreview() {
        binding.shp09CardPreviewNumber.text = number.padEnd(NUMBER_DIGITS, '•').chunked(4).joinToString(" ")
        binding.shp09CardPreviewName.text = name.ifBlank { "Your name" }
        binding.shp09CardPreviewExpiry.text = expiryText.ifBlank { "MM/YY" }
    }

    private fun showInvalid() {
        val show = showErrors
        binding.shp09CardNumberLayout.showError("Enter all 16 digits.".takeIf { show && number.length != NUMBER_DIGITS })
        binding.shp09CardExpiryLayout.showError("Enter MM/YY.".takeIf { show && expiry.length != EXPIRY_DIGITS })
        binding.shp09CardCvvLayout.showError("Enter 3 or 4 digits.".takeIf { show && cvv.length < MIN_CVV_DIGITS })
        binding.shp09CardNameLayout.showError("Required".takeIf { show && name.isBlank() })
    }

    private fun withSlash(digits: String): String =
        if (digits.length > 2) digits.take(2) + "/" + digits.drop(2) else digits

    private fun EditText.type(text: String) {
        setText(text)
        setSelection(length())
    }

    private companion object {
        const val NUMBER_DIGITS = 16
        const val EXPIRY_DIGITS = 4
        const val MIN_CVV_DIGITS = 3
    }
}

/**
 * Keeps a field to digits in a pattern while it is typed in: at most [maxDigits] of them, shown
 * the way [format] writes them, such as "4242 4242" or "12/34". The cursor stays after the digit
 * it was after.
 */
private class DigitsPattern(
    private val maxDigits: Int,
    private val format: (String) -> String,
) : TextWatcher {
    private var formatting = false

    override fun beforeTextChanged(text: CharSequence, start: Int, count: Int, after: Int) = Unit

    override fun onTextChanged(text: CharSequence, start: Int, before: Int, count: Int) = Unit

    override fun afterTextChanged(text: Editable) {
        if (formatting) return
        val formatted = format(text.filter(Char::isDigit).take(maxDigits).toString())
        if (text.toString() == formatted) return
        val cursor = Selection.getSelectionEnd(text).coerceIn(0, text.length)
        val digitsBeforeCursor = text.subSequence(0, cursor).count(Char::isDigit)
        formatting = true
        text.replace(0, text.length, formatted)
        formatting = false
        var position = 0
        var digits = 0
        while (position < formatted.length && digits < digitsBeforeCursor) {
            if (formatted[position].isDigit()) digits++
            position++
        }
        Selection.setSelection(text, position)
    }
}
