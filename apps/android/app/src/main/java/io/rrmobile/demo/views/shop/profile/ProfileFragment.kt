package io.rrmobile.demo.views.shop.profile

import android.os.Build
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.core.view.isVisible
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopProfileBinding
import io.rrmobile.demo.databinding.ViewsShopProfileOrderBinding
import io.rrmobile.demo.settings.AppSettings
import io.rrmobile.demo.settings.AppSettingsHolder
import io.rrmobile.demo.settings.ThemeMode
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.Order
import io.rrmobile.demo.shop.data.OrderStatus
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.ViewsEnvironment
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.components.ShopTabs
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SHP-10: profile and settings. The avatar is a network image (GFX-03). Personal details are plain
 * text rows (SRF-03), not input, so only keyword and pattern masking can hide them. The theme
 * switches (SEL-03) change every colour at once (THM-02): the activity is made again with the new
 * setting, and the page comes back where it was. Logging out asks in a dialog (OVL-01).
 */
class ProfileFragment : ShopFragment(R.layout.views_shop_profile) {

    override val screenName: String get() = "profile"

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopProfileBinding.bind(view)
        setUpTopBar(binding.topBar, "Profile", onBack = navigator::back)
        // The bottom bar keeps itself clear of the navigation bar.
        applyWindowInsets(view, top = binding.topBar.root, bottom = null)
        ShopTabs.bind(binding.shpTabs.root, ShopTab.Profile, this)

        val signedIn = store.signedIn
        showAccount(binding, signedIn)
        showOrders(binding, signedIn)
        store.favorites.observe(viewLifecycleOwner) { favorites ->
            val count = favorites.size
            binding.shp10WishlistCount.text = if (count == 1) "1 saved item" else "$count saved items"
        }
        showPreferences(binding)

        binding.shp10StoresSummary.text = "${ShopAccount.stores.size} stores, opening hours, directions"
        binding.shp10Stores.setOnClickListener { navigator.open(ShopScreen.StoreLocator(choosing = false)) }
        binding.shp10Logout.setOnClickListener {
            if (childFragmentManager.findFragmentByTag(LOG_OUT_TAG) == null) {
                LogOutDialogFragment().show(childFragmentManager, LOG_OUT_TAG)
            }
        }
    }

    /** The account's header and details, or for a guest the invitation to log in. */
    private fun showAccount(binding: ViewsShopProfileBinding, signedIn: Boolean) {
        binding.shp10Guest.isVisible = !signedIn
        binding.shp10Header.isVisible = signedIn
        binding.profileDetailsTitle.isVisible = signedIn
        binding.shp10Details.isVisible = signedIn
        binding.shp10Logout.isVisible = signedIn
        // For a guest, logging out is the way back to the log-in screen.
        binding.shp10Login.setOnClickListener { navigator.logOut() }
        if (!signedIn) return

        val customer = ShopAccount.customer
        binding.shp10Avatar.loadImage(DemoImages.url(customer.avatarSlot))
        binding.shp10Name.text = customer.fullName
        binding.shp10MemberSince.text = "Member since ${customer.memberSince}"
        binding.shp10DetailFullNameValue.text = customer.fullName
        binding.shp10DetailEmailValue.text = customer.email
        binding.shp10DetailPhoneValue.text = customer.address.phone
        binding.shp10DetailDateOfBirthValue.text = customer.birthDate
        binding.shp10DetailAddressValue.text = customer.address.lines.joinToString("\n")
    }

    /** Orders belong to the account, so a guest sees none. New ones come in on top. */
    private fun showOrders(binding: ViewsShopProfileBinding, signedIn: Boolean) {
        val adapter = OrdersAdapter()
        binding.shp10Orders.layoutManager = LinearLayoutManager(requireContext())
        binding.shp10Orders.adapter = adapter
        store.orders.observe(viewLifecycleOwner) { placed ->
            val orders = if (signedIn) placed + ShopAccount.pastOrders else emptyList()
            binding.profileOrdersTitle.isVisible = orders.isNotEmpty()
            binding.shp10Orders.isVisible = orders.isNotEmpty()
            adapter.submitList(orders)
        }
    }

    /**
     * The theme switches and the language show the app's settings and change them, as the
     * settings sheet does. The three notification switches keep their own state.
     */
    private fun showPreferences(binding: ViewsShopProfileBinding) {
        val settings = AppSettingsHolder.state.settings

        binding.shp10Dark.isChecked = ViewsEnvironment.isDark(requireContext(), settings)
        binding.shp10Dark.subtitle = if (settings.themeMode == ThemeMode.System) "Following the phone" else null
        binding.shp10Dark.onToggled = { on ->
            changeSettings { it.copy(themeMode = if (on) ThemeMode.Dark else ThemeMode.Light) }
        }

        val dynamicAvailable = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        binding.shp10Dynamic.isChecked = settings.dynamicColor && dynamicAvailable
        binding.shp10Dynamic.isEnabled = dynamicAvailable
        binding.shp10Dynamic.subtitle = if (dynamicAvailable) null else "Needs Android 12 or newer"
        binding.shp10Dynamic.onToggled = { on -> changeSettings { it.copy(dynamicColor = on) } }

        binding.shp10LanguageValue.text = if (settings.rightToLeft) "العربية, right to left" else "English"
        binding.shp10Language.setOnClickListener {
            if (childFragmentManager.findFragmentByTag(LANGUAGE_TAG) == null) {
                LanguageDialogFragment().show(childFragmentManager, LANGUAGE_TAG)
            }
        }

        // Order updates start on. A view's saved state, if there is one, is restored after this.
        binding.shp10NotifyOrders.isChecked = true
        binding.shp10NotifyOffers.subtitle = ShopAccount.customer.email
    }

    /** Changes the app's settings. The activity is made again to take the new ones. */
    private fun changeSettings(update: (AppSettings) -> AppSettings) {
        val state = AppSettingsHolder.state
        val next = update(state.settings)
        if (next == state.settings) return
        state.settings = next
        (activity as? ViewsBaseActivity)?.settingsChanged()
    }

    /** The orders, newest first. An order that comes in or goes moves the others (the default item animator). */
    private class OrdersAdapter : ListAdapter<Order, OrdersAdapter.Holder>(OrderDiff) {

        class Holder(val binding: ViewsShopProfileOrderBinding) : RecyclerView.ViewHolder(binding.root)

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsShopProfileOrderBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val order = getItem(position)
            val binding = holder.binding
            val context = binding.root.context
            binding.shp10OrderNumber.text = order.number
            binding.shp10OrderSummary.text =
                "${order.date} · ${if (order.itemCount == 1) "1 item" else "${order.itemCount} items"}"
            binding.shp10OrderTotal.text = formatPrice(order.total)
            // An order that is still on its way stands out in the accent color.
            val accent = order.status == OrderStatus.Processing
            binding.shp10OrderStatus.text = order.status.label
            binding.shp10OrderStatus.setBackgroundResource(
                if (accent) R.drawable.views_bg_tag_accent else R.drawable.views_bg_code_chip,
            )
            binding.shp10OrderStatus.setTextColor(
                context.themeColor(if (accent) MaterialR.attr.colorOnTertiary else MaterialR.attr.colorOnPrimary),
            )
        }
    }

    private object OrderDiff : DiffUtil.ItemCallback<Order>() {
        override fun areItemsTheSame(oldItem: Order, newItem: Order): Boolean = oldItem.number == newItem.number
        override fun areContentsTheSame(oldItem: Order, newItem: Order): Boolean = oldItem == newItem
    }

    private companion object {
        const val LANGUAGE_TAG = "language"
        const val LOG_OUT_TAG = "log-out"
    }
}
