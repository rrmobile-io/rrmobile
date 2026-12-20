package io.rrmobile.demo.views.shop.checkout

import android.text.InputFilter
import android.widget.EditText
import androidx.core.view.isVisible
import androidx.core.widget.doAfterTextChanged
import com.google.android.material.textfield.TextInputLayout
import io.rrmobile.demo.databinding.ViewsShopCheckoutAddressBinding
import io.rrmobile.demo.shop.data.Address

/**
 * The address step of the checkout. The text fields keep what is typed themselves; this class
 * reads them as an [Address], fills them from the saved address and marks the ones that are
 * missing.
 */
internal class AddressForm(
    private val binding: ViewsShopCheckoutAddressBinding,
    savedAddress: Address?,
) {
    /** Marks the required fields that are empty. The marks follow the typing while this is on. */
    var showErrors = false
        set(value) {
            field = value
            showMissing()
        }

    val address: Address
        get() = Address(
            fullName = binding.shp09AddressName.value,
            street = binding.shp09AddressStreet.value,
            apartment = binding.shp09AddressApartment.value,
            city = binding.shp09AddressCity.value,
            region = binding.shp09AddressState.value,
            postalCode = binding.shp09AddressZip.value,
            country = binding.shp09AddressCountry.value,
            phone = binding.shp09AddressPhone.value,
        )

    val isComplete: Boolean get() = missing().isEmpty()

    private val required: List<TextInputLayout> = listOf(
        binding.shp09AddressNameLayout,
        binding.shp09AddressStreetLayout,
        binding.shp09AddressCityLayout,
        binding.shp09AddressStateLayout,
        binding.shp09AddressZipLayout,
        binding.shp09AddressPhoneLayout,
    )

    init {
        // Only a signed-in customer has a saved address; a guest types it.
        binding.shp09SavedAddress.isVisible = savedAddress != null
        binding.shp09SavedAddress.setOnClickListener { savedAddress?.let(::fill) }
        // Two capital letters, such as "CA".
        binding.shp09AddressState.filters += InputFilter.AllCaps()
        required.forEach { layout ->
            layout.editText?.doAfterTextChanged { if (showErrors) showMissing() }
        }
    }

    private fun fill(address: Address) {
        binding.shp09AddressName.setText(address.fullName)
        binding.shp09AddressStreet.setText(address.street)
        binding.shp09AddressApartment.setText(address.apartment)
        binding.shp09AddressCity.setText(address.city)
        binding.shp09AddressState.setText(address.region)
        binding.shp09AddressZip.setText(address.postalCode)
        binding.shp09AddressCountry.setText(address.country)
        binding.shp09AddressPhone.setText(address.phone)
    }

    /** The fields that must not be empty and are. */
    private fun missing(): Set<TextInputLayout> = buildSet {
        val address = address
        if (address.fullName.isBlank()) add(binding.shp09AddressNameLayout)
        if (address.street.isBlank()) add(binding.shp09AddressStreetLayout)
        if (address.city.isBlank()) add(binding.shp09AddressCityLayout)
        if (address.region.isBlank()) add(binding.shp09AddressStateLayout)
        if (address.postalCode.length < ZIP_LENGTH) add(binding.shp09AddressZipLayout)
        if (address.phone.count(Char::isDigit) < MIN_PHONE_DIGITS) add(binding.shp09AddressPhoneLayout)
    }

    private fun showMissing() {
        val missing = if (showErrors) missing() else emptySet()
        required.forEach { layout -> layout.showError(if (layout in missing) "Required" else null) }
    }

    private companion object {
        const val ZIP_LENGTH = 5
        const val MIN_PHONE_DIGITS = 7
    }
}

/** What is typed in a field. */
internal val EditText.value: String get() = text?.toString().orEmpty()

/** Shows [message] under the field in the error color, or takes the error and its room away. */
internal fun TextInputLayout.showError(message: String?) {
    if (message == error?.toString()) return
    error = message
    if (message == null) isErrorEnabled = false
}
