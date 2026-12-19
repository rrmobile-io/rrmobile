package io.rrmobile.demo.views.shop.checkout

import android.content.res.ColorStateList
import android.os.Bundle
import android.view.View
import android.widget.ImageButton
import androidx.activity.OnBackPressedCallback
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.children
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.lifecycle.lifecycleScope
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopCheckoutBinding
import io.rrmobile.demo.databinding.ViewsShopCheckoutStepBinding
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.shop.data.DeliveryOption
import io.rrmobile.demo.shop.data.Order
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import androidx.appcompat.R as AppCompatR
import com.google.android.material.R as MaterialR

/**
 * SHP-09: checkout in four steps: address, delivery, payment and review. The address form and the
 * card fields carry autofill hints (INP-09) and are the main masking test. Delivery is a radio
 * group (SEL-02). Payment is laid out with ConstraintLayout (LAY-15). Placing the order asks in
 * an alert dialog (OVL-01), then the confirmation plays a Lottie animation (PLC-07).
 *
 * The text fields keep what is typed in them. The screen keeps the rest: the step, the delivery
 * option and how far placing the order has got.
 */
class CheckoutFragment : ShopFragment(R.layout.views_shop_checkout) {

    override val screenName: String get() = "checkout"

    private var step = CheckoutStep.Address
    private var delivery = DeliveryOption.Standard

    /** True after the button was pressed on a step that is not filled in, until the step changes. */
    private var showErrors = false

    /** True while the order is "sent": a short wait under a scrim. */
    private var placing = false

    /** The number of the order placed here. With it, the screen shows the confirmation. */
    private var placedOrderNumber: String? = null

    private var parts: Parts? = null
    private var placingJob: Job? = null

    // Back goes one step back, not out of the checkout.
    private val backCallback = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() = goBack()
    }

    /** The views of the screen and the classes that run its parts. They live as long as the view. */
    private class Parts(
        val binding: ViewsShopCheckoutBinding,
        val address: AddressForm,
        val delivery: DeliveryOptions,
        val card: CardForm,
        val review: OrderReview,
        val confirmation: OrderConfirmation,
    ) {
        val steps: Map<CheckoutStep, ViewsShopCheckoutStepBinding> = mapOf(
            CheckoutStep.Address to binding.shp09StepAddress,
            CheckoutStep.Delivery to binding.shp09StepDelivery,
            CheckoutStep.Payment to binding.shp09StepPayment,
            CheckoutStep.Review to binding.shp09StepReview,
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            step = CheckoutStep.entries[savedInstanceState.getInt(STATE_STEP)]
            delivery = DeliveryOption.entries[savedInstanceState.getInt(STATE_DELIVERY)]
            showErrors = savedInstanceState.getBoolean(STATE_SHOW_ERRORS)
            placing = savedInstanceState.getBoolean(STATE_PLACING)
            placedOrderNumber = savedInstanceState.getString(STATE_PLACED_ORDER)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(STATE_STEP, step.ordinal)
        outState.putInt(STATE_DELIVERY, delivery.ordinal)
        outState.putBoolean(STATE_SHOW_ERRORS, showErrors)
        outState.putBoolean(STATE_PLACING, placing)
        outState.putString(STATE_PLACED_ORDER, placedOrderNumber)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopCheckoutBinding.bind(view)
        setUpTopBar(binding.topBar, "Checkout", onBack = ::goBack)
        // The toolbar makes its back button itself, so it has no ID until it gets one here.
        binding.topBar.viewsToolbar.children.firstOrNull { it is ImageButton }?.id = R.id.shp_09_back
        // The button bar moves up with the keyboard. The two parts without it keep clear of the
        // navigation bar themselves.
        applyWindowInsets(view, top = binding.topBar.root, bottom = binding.shp09Bottom)
        keepAboveNavigationBar(binding.shp09Confirmation.root)
        keepAboveNavigationBar(binding.shp09Empty)

        parts = Parts(
            binding = binding,
            address = AddressForm(binding.shp09Address, ShopAccount.customer.address.takeIf { store.signedIn }),
            delivery = DeliveryOptions(
                binding.shp09DeliveryStep,
                onSelect = { option ->
                    delivery = option
                    show()
                },
                onChooseStore = { navigator.open(ShopScreen.StoreLocator(choosing = true)) },
            ),
            card = CardForm(binding.shp09Payment),
            review = OrderReview(binding.shp09Review, onEdit = ::moveTo),
            confirmation = OrderConfirmation(
                binding.shp09Confirmation,
                onContinueShopping = { navigator.showTab(ShopTab.Home) },
                onViewOrders = { navigator.showTab(ShopTab.Profile) },
            ),
        ).also { parts ->
            parts.steps.forEach { (step, item) ->
                item.shp09StepNumber.text = (step.ordinal + 1).toString()
                item.shp09StepTitle.text = step.title
                item.root.setOnClickListener { if (step < this.step) moveTo(step) }
            }
        }

        binding.shp09Continue.setOnClickListener { goForward() }
        binding.shp09EmptyBack.setOnClickListener { navigator.back() }
        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, backCallback)
        childFragmentManager.setFragmentResultListener(PlaceOrderDialog.RESULT, viewLifecycleOwner) { _, _ ->
            placing = true
            show()
            placeOrderSoon()
        }
        store.bag.observe(viewLifecycleOwner) { show() }
        store.pickUpStoreId.observe(viewLifecycleOwner) { show() }
    }

    // The text fields have what was typed in them again by now, so the screen can show what
    // depends on them: the errors and the review.
    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        show()
        if (placing) placeOrderSoon()
    }

    override fun onDestroyView() {
        placingJob = null
        parts = null
        super.onDestroyView()
    }

    private fun placedOrder(): Order? = store.lastOrder?.takeIf { it.number == placedOrderNumber }

    private fun pickUpStoreName(): String? =
        ShopAccount.stores.firstOrNull { it.id == store.pickUpStoreId.value }?.name

    private fun stepIsValid(parts: Parts): Boolean = when (step) {
        CheckoutStep.Address -> parts.address.isComplete
        CheckoutStep.Delivery -> delivery != DeliveryOption.PickUp || pickUpStoreName() != null
        CheckoutStep.Payment -> parts.card.isComplete
        CheckoutStep.Review -> true
    }

    private fun goBack() {
        when {
            placing -> Unit
            placedOrder() != null -> navigator.showTab(ShopTab.Home)
            step != CheckoutStep.Address && store.bagLines.isNotEmpty() ->
                moveTo(CheckoutStep.entries[step.ordinal - 1])
            else -> navigator.back()
        }
    }

    private fun goForward() {
        val parts = parts ?: return
        when {
            !stepIsValid(parts) -> {
                showErrors = true
                show()
            }
            step == CheckoutStep.Review ->
                PlaceOrderDialog.show(childFragmentManager, store.totals(delivery).total, parts.card.last4)
            else -> moveTo(CheckoutStep.entries[step.ordinal + 1])
        }
    }

    private fun moveTo(target: CheckoutStep) {
        val from = step
        step = target
        showErrors = false
        hideKeyboard()
        show(from)
    }

    /** Waits a moment, as a shop that sends the order somewhere would, then places it. */
    private fun placeOrderSoon() {
        if (placingJob?.isActive == true) return
        placingJob = viewLifecycleOwner.lifecycleScope.launch {
            delay(PLACING_MILLIS)
            placedOrderNumber = store.placeOrder(store.totals(delivery).total).number
            placing = false
            show()
            parts?.confirmation?.play()
        }
    }

    /**
     * Shows everything from what the screen and the shop hold now. [from] is the step the user
     * just left: the new step then slides in from the side it is on.
     */
    private fun show(from: CheckoutStep? = null) {
        val parts = parts ?: return
        val binding = parts.binding
        val placedOrder = placedOrder()
        val empty = store.bagLines.isEmpty()

        binding.shp09Confirmation.root.isVisible = placedOrder != null
        binding.shp09Empty.isVisible = placedOrder == null && empty
        binding.shp09Flow.isVisible = placedOrder == null && !empty
        binding.shp09Placing.isVisible = placing
        backCallback.isEnabled = placedOrder != null || (!empty && step != CheckoutStep.Address)

        val toolbar = binding.topBar.viewsToolbar
        toolbar.title = if (placedOrder != null) "Order placed" else "Checkout"
        toolbar.setNavigationIcon(if (placedOrder != null) R.drawable.ic_close else R.drawable.ic_arrow_back)
        toolbar.navigationContentDescription = if (placedOrder != null) "Close" else "Back"

        if (placedOrder != null) {
            parts.confirmation.show(placedOrder, store.signedIn)
            return
        }
        if (empty) return

        showSteps(parts)
        showPage(binding, from)
        val totals = store.totals(delivery)
        val storeName = pickUpStoreName()
        parts.address.showErrors = showErrors && step == CheckoutStep.Address
        parts.card.showErrors = showErrors && step == CheckoutStep.Payment
        parts.delivery.show(
            selected = delivery,
            standardPrice = store.totals(DeliveryOption.Standard).delivery,
            storeName = storeName,
            showErrors = showErrors && step == CheckoutStep.Delivery,
        )
        if (step == CheckoutStep.Review) {
            parts.review.show(
                address = parts.address.address,
                delivery = delivery,
                storeName = storeName,
                card = parts.card,
                lines = store.bagLines,
                totals = totals,
                promoCode = store.currentPromoCode?.code,
            )
        }
        binding.shp09Continue.text =
            if (step == CheckoutStep.Review) "${step.next} · ${formatPrice(totals.total)}" else step.next
        binding.shp09Continue.isEnabled = !placing
    }

    /** Numbered circles for the four steps. A finished step shows a check and can be tapped to go back. */
    private fun showSteps(parts: Parts) {
        val context = requireContext()
        parts.steps.forEach { (step, item) ->
            val done = step < this.step
            val active = step == this.step
            item.root.isClickable = done
            item.shp09StepDot.backgroundTintList = ColorStateList.valueOf(
                context.themeColor(if (done || active) AppCompatR.attr.colorPrimary else MaterialR.attr.colorSurfaceVariant),
            )
            item.shp09StepNumber.isVisible = !done
            item.shp09StepNumber.setTextColor(
                context.themeColor(if (active) MaterialR.attr.colorOnPrimary else MaterialR.attr.colorOnSurfaceVariant),
            )
            item.shp09StepCheck.isVisible = done
            item.shp09StepTitle.setTextColor(
                context.themeColor(if (active) MaterialR.attr.colorOnSurface else MaterialR.attr.colorOnSurfaceVariant),
            )
        }
    }

    private fun showPage(binding: ViewsShopCheckoutBinding, from: CheckoutStep?) {
        val pages = binding.shp09Pages
        if (pages.displayedChild == step.ordinal) return
        val context = requireContext()
        when {
            from == null -> {
                pages.inAnimation = null
                pages.outAnimation = null
            }
            step > from -> {
                pages.setInAnimation(context, R.anim.views_shop_checkout_in_right)
                pages.setOutAnimation(context, R.anim.views_shop_checkout_out_left)
            }
            else -> {
                pages.setInAnimation(context, R.anim.views_shop_checkout_in_left)
                pages.setOutAnimation(context, R.anim.views_shop_checkout_out_right)
            }
        }
        pages.displayedChild = step.ordinal
        // A step starts at its top, wherever it was left.
        pages.getChildAt(step.ordinal).scrollTo(0, 0)
    }

    private fun hideKeyboard() {
        val view = view ?: return
        view.findFocus()?.clearFocus()
        WindowCompat.getInsetsController(requireActivity().window, view).hide(WindowInsetsCompat.Type.ime())
    }

    private fun keepAboveNavigationBar(scrolling: View) {
        val padding = scrolling.paddingBottom
        ViewCompat.setOnApplyWindowInsetsListener(scrolling) { _, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            scrolling.updatePadding(bottom = padding + bars.bottom)
            insets
        }
    }

    private companion object {
        const val STATE_STEP = "step"
        const val STATE_DELIVERY = "delivery"
        const val STATE_SHOW_ERRORS = "showErrors"
        const val STATE_PLACING = "placing"
        const val STATE_PLACED_ORDER = "placedOrder"
        const val PLACING_MILLIS = 1200L
    }
}
