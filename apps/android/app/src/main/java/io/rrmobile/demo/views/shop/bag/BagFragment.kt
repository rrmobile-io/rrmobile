package io.rrmobile.demo.views.shop.bag

import android.os.Bundle
import android.view.View
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.recyclerview.widget.ConcatAdapter
import androidx.recyclerview.widget.ItemTouchHelper
import androidx.recyclerview.widget.LinearLayoutManager
import com.google.android.material.snackbar.Snackbar
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopBagBinding
import io.rrmobile.demo.shop.BagLine
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.components.ShopTabs
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar

/**
 * SHP-08: the bag. Rows swipe away in both directions (SCR-11): to the end to save for later, to
 * the start to remove. Rows animate as they come and go (SCR-02). A promo code field (INP-01),
 * totals whose discount row slides in (ANI-01), a checkout button and an empty state.
 */
class BagFragment : ShopFragment(R.layout.views_shop_bag) {

    override val screenName: String get() = "bag"

    // What is typed in the promo code field and what is wrong with it. The field is an item of
    // the list, which does not keep the state of its items, so the screen keeps it.
    private var promoText = ""
    private var promoError: String? = null

    private var binding: ViewsShopBagBinding? = null
    private var footer: BagFooterAdapter? = null
    private var snackbar: Snackbar? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        promoText = savedInstanceState?.getString(STATE_PROMO_TEXT).orEmpty()
        promoError = savedInstanceState?.getString(STATE_PROMO_ERROR)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(STATE_PROMO_TEXT, promoText)
        outState.putString(STATE_PROMO_ERROR, promoError)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopBagBinding.bind(view)
        this.binding = binding
        setUpTopBar(binding.topBar, "Bag", onBack = navigator::back)
        // The tab bar keeps itself clear of the navigation bar and the keyboard.
        applyWindowInsets(view, top = binding.topBar.root, bottom = null)
        ShopTabs.bind(binding.shpTabs.root, ShopTab.Bag, this)

        val rows = BagRowsAdapter(
            onOpen = { line -> navigator.open(ShopScreen.Details(line.productNumber, "bag")) },
            onQuantityChange = { line, quantity -> store.setQuantity(line.id, quantity) },
            onRemove = { line -> takeOut(line, saved = false) },
        )
        val footer = BagFooterAdapter(
            onPromoTextChange = { text ->
                if (text != promoText) {
                    promoText = text
                    promoError = null
                    showFooter()
                }
            },
            onApplyPromo = ::applyPromo,
            onRemovePromo = { store.setPromoCode(null) },
        )
        this.footer = footer
        binding.shp08List.layoutManager = LinearLayoutManager(requireContext())
        binding.shp08List.adapter = ConcatAdapter(rows, footer)
        ItemTouchHelper(
            BagSwipe(
                onSaveForLater = { line -> takeOut(line, saved = true) },
                onRemove = { line -> takeOut(line, saved = false) },
            ),
        ).attachToRecyclerView(binding.shp08List)

        binding.shp08Checkout.setOnClickListener { navigator.open(ShopScreen.Checkout) }
        binding.shp08StartShopping.setOnClickListener { navigator.showTab(ShopTab.Home) }

        var first = true
        store.bag.observe(viewLifecycleOwner) { lines ->
            rows.submitList(lines)
            showBag(animate = !first)
            first = false
        }
        store.promoCode.observe(viewLifecycleOwner) { showBag(animate = true) }
    }

    override fun onDestroyView() {
        snackbar?.dismiss()
        snackbar = null
        footer = null
        binding = null
        super.onDestroyView()
    }

    /** Everything that follows from the bag and the promo code, apart from the rows. */
    private fun showBag(animate: Boolean) {
        val binding = binding ?: return
        val count = store.bagCount
        val empty = store.bagLines.isEmpty()
        binding.topBar.viewsToolbar.subtitle = when (count) {
            0 -> null
            1 -> "1 item"
            else -> "$count items"
        }
        binding.shp08List.fade(visible = !empty, animate)
        binding.shp08Empty.fade(visible = empty, animate)
        binding.shp08Bar.fade(visible = !empty, animate)
        binding.shp08BarTotal.text = formatPrice(store.totals().total)
        showFooter()
    }

    private fun showFooter() {
        footer?.show(BagFooterAdapter.Content(store.totals(), store.currentPromoCode, promoText, promoError))
    }

    /** Takes the typed code if it is one the shop knows and the bag is big enough for it. */
    private fun applyPromo() {
        val code = promoText
        val match = ShopAccount.promoCode(code)
        when {
            code.isBlank() -> promoError = "Enter a code first."
            match == null -> promoError = "“${code.trim()}” is not a valid code."
            match.discount(store.subtotal) == 0 -> promoError = "${match.code} needs a bigger bag: ${match.label}."
            else -> {
                promoError = null
                promoText = ""
                hideKeyboard()
                store.setPromoCode(match)
                return
            }
        }
        showFooter()
    }

    private fun hideKeyboard() {
        val view = view ?: return
        view.findFocus()?.clearFocus()
        WindowCompat.getInsetsController(requireActivity().window, view).hide(WindowInsetsCompat.Type.ime())
    }

    /** Removes a row, then offers Undo. [saved] also puts the product in the wishlist. */
    private fun takeOut(line: BagLine, saved: Boolean) {
        val binding = binding ?: return
        val removed = store.removeFromBag(line.id) ?: return
        val wasFavorite = store.isFavorite(line.productNumber)
        if (saved && !wasFavorite) store.toggleFavorite(line.productNumber)
        snackbar?.dismiss()
        val message = if (saved) "Saved ${line.product.name} for later." else "Removed ${line.product.name}."
        snackbar = Snackbar.make(binding.shp08Content, message, UNDO_MILLIS)
            // Above the checkout bar and the tabs, whatever is under the list's own bottom edge.
            .setAnchorView(binding.shp08Bottom)
            .setAction("Undo") {
                store.restoreToBag(removed.first, removed.second)
                if (saved && !wasFavorite && store.isFavorite(line.productNumber)) {
                    store.toggleFavorite(line.productNumber)
                }
            }
            .also { it.show() }
    }

    /** Shows or hides a part of the screen with a short fade. */
    private fun View.fade(visible: Boolean, animate: Boolean) {
        animate().cancel()
        when {
            !animate -> {
                alpha = 1f
                isVisible = visible
            }
            visible -> {
                if (!isVisible) {
                    alpha = 0f
                    isVisible = true
                }
                animate().alpha(1f).setDuration(FADE_MILLIS).withEndAction(null)
            }
            isVisible -> animate().alpha(0f).setDuration(FADE_MILLIS).withEndAction {
                isVisible = false
                alpha = 1f
            }
        }
    }

    private companion object {
        const val STATE_PROMO_TEXT = "promoText"
        const val STATE_PROMO_ERROR = "promoError"
        const val FADE_MILLIS = 200L

        // As long as the Compose shop offers Undo: Snackbar.LENGTH_LONG is under three seconds.
        const val UNDO_MILLIS = 10_000
    }
}
