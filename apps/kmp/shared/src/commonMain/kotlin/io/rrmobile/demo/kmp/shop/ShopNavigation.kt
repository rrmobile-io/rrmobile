package io.rrmobile.demo.kmp.shop

import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.SharedTransitionScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.mutableStateSetOf
import androidx.compose.runtime.retain.retain
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.navigation3.runtime.NavBackStack
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.LocalNavAnimatedContentScope
import androidx.navigation3.ui.NavDisplay
import androidx.savedstate.serialization.SavedStateConfiguration
import io.rrmobile.demo.kmp.platform.epochMillis
import io.rrmobile.demo.kmp.platform.shortDate
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.demo.kmp.shop.bag.BagScreen
import io.rrmobile.demo.kmp.shop.checkout.CheckoutScreen
import io.rrmobile.demo.kmp.shop.data.Order
import io.rrmobile.demo.kmp.shop.data.OrderStatus
import io.rrmobile.demo.kmp.shop.data.Product
import io.rrmobile.demo.kmp.shop.data.PromoCode
import io.rrmobile.demo.kmp.shop.data.ShopData
import io.rrmobile.demo.kmp.shop.details.ProductDetailsScreen
import io.rrmobile.demo.kmp.shop.forgot.ForgotPasswordScreen
import io.rrmobile.demo.kmp.shop.home.ShopHomeScreen
import io.rrmobile.demo.kmp.shop.listing.ProductListingScreen
import io.rrmobile.demo.kmp.shop.login.LoginScreen
import io.rrmobile.demo.kmp.shop.profile.ProfileScreen
import io.rrmobile.demo.kmp.shop.search.PhotoSearchScreen
import io.rrmobile.demo.kmp.shop.search.SearchScreen
import io.rrmobile.demo.kmp.shop.signup.SignUpScreen
import io.rrmobile.demo.kmp.shop.stores.StoreLocatorScreen
import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.Serializable
import kotlinx.serialization.modules.SerializersModule
import kotlinx.serialization.modules.polymorphic

/**
 * The shop's screens, as Navigation 3 keys.
 *
 * The rest of the app uses Navigation Compose. The shop uses Navigation 3 on purpose, so a
 * recorder is tested against both libraries (decision 12). Keys are saved with the back stack,
 * so they are @Serializable.
 */
@Serializable
sealed interface ShopKey : NavKey {
    @Serializable
    data object Login : ShopKey

    @Serializable
    data object SignUp : ShopKey

    @Serializable
    data object ForgotPassword : ShopKey

    @Serializable
    data object Home : ShopKey

    /** All products when [categoryId] is null. */
    @Serializable
    data class Listing(val categoryId: String? = null) : ShopKey

    /**
     * [from] names the image the user tapped, such as "home-grid". The product photo moves from
     * that image into the details screen (ANI-07), and each source needs its own shared key.
     */
    @Serializable
    data class Details(val productNumber: Int, val from: String) : ShopKey

    /** [expand] opens the full-screen search right away, as the search button on the home screen does. */
    @Serializable
    data class Search(val expand: Boolean = false) : ShopKey

    @Serializable
    data object PhotoSearch : ShopKey

    @Serializable
    data object Bag : ShopKey

    @Serializable
    data object Checkout : ShopKey

    @Serializable
    data object Profile : ShopKey

    /** [choosing] is true when the checkout asks for a pick-up store. */
    @Serializable
    data class StoreLocator(val choosing: Boolean = false) : ShopKey
}

/**
 * How the shop's back stack is saved. Only Android can find a key's serializer from its class by
 * itself, so the keys are named here: every kind of ShopKey can be in a list of NavKey.
 */
@OptIn(ExperimentalSerializationApi::class)
private val ShopKeys = SavedStateConfiguration {
    serializersModule = SerializersModule {
        polymorphic(NavKey::class) { subclassesOfSealed<ShopKey>() }
    }
}

/** The four destinations of the shop's bottom navigation bar (NAV-06). */
enum class ShopTab { Home, Search, Bag, Profile }

/** The name the recorder gets for a shop screen, such as "shop/details". */
private val ShopKey.screenName: String
    get() = "shop/" + when (this) {
        ShopKey.Login -> "login"
        ShopKey.SignUp -> "sign-up"
        ShopKey.ForgotPassword -> "forgot-password"
        ShopKey.Home -> "home"
        is ShopKey.Listing -> "listing"
        is ShopKey.Details -> "details"
        is ShopKey.Search -> "search"
        ShopKey.PhotoSearch -> "photo-search"
        ShopKey.Bag -> "bag"
        ShopKey.Checkout -> "checkout"
        ShopKey.Profile -> "profile"
        is ShopKey.StoreLocator -> "store-locator"
    }

/** One row of the bag: a product in one colour and size. */
@Immutable
data class BagLine(
    val id: Int,
    val productNumber: Int,
    val color: String,
    val size: String,
    val quantity: Int,
) {
    val product: Product get() = ShopData.product(productNumber)
    val total: Int get() = product.price * quantity
}

/**
 * What the shop remembers while the app runs: the bag, the wishlist, orders placed in this run and
 * recent searches. Memory only, kept across rotation with `retain`, so every launch starts the same.
 */
@Stable
class ShopState {
    val bag = mutableStateListOf<BagLine>()
    val favorites = mutableStateSetOf<Int>()

    /** Orders the signed-in customer placed while the app runs, newest first. Past orders are in ShopAccount. */
    val orders = mutableStateListOf<Order>()

    /** The order placed last, signed in or not, for the checkout's confirmation. */
    var lastOrder by mutableStateOf<Order?>(null)
    val recentSearches = mutableStateListOf("linen dress", "tote")
    var promoCode by mutableStateOf<PromoCode?>(null)

    /** What a photo search found, waiting for the search screen to show it. */
    var photoSearchQuery by mutableStateOf<String?>(null)

    /** The store the checkout's pick-up option uses, chosen on the store locator. */
    var pickUpStoreId by mutableStateOf<String?>(null)

    /** False for a guest. A signed-in customer is always the demo customer in ShopAccount. */
    var signedIn by mutableStateOf(false)

    private var nextLineId = 1
    private var ordersPlaced = 0

    init {
        // The bag is not empty on the first visit: a signed-in customer left two things in it.
        addToBag(productNumber = 3, color = ShopData.product(3).colors.first().name, size = "M", quantity = 1)
        addToBag(productNumber = 19, color = ShopData.product(19).colors.first().name, size = "One size", quantity = 1)
    }

    val bagCount: Int get() = bag.sumOf { it.quantity }
    val subtotal: Int get() = bag.sumOf { it.total }

    fun toggleFavorite(productNumber: Int) {
        if (!favorites.remove(productNumber)) favorites.add(productNumber)
    }

    /** Adds to the bag, joining a row with the same product, colour and size. Returns the row's id. */
    fun addToBag(productNumber: Int, color: String, size: String, quantity: Int): Int {
        val index = bag.indexOfFirst { it.productNumber == productNumber && it.color == color && it.size == size }
        if (index >= 0) {
            val line = bag[index]
            bag[index] = line.copy(quantity = (line.quantity + quantity).coerceAtMost(MAX_QUANTITY))
            return line.id
        }
        val line = BagLine(nextLineId++, productNumber, color, size, quantity)
        bag.add(line)
        return line.id
    }

    /** Undoes [addToBag]: takes [quantity] off the row, and removes the row when nothing is left. */
    fun takeFromBag(lineId: Int, quantity: Int) {
        val index = bag.indexOfFirst { it.id == lineId }
        if (index < 0) return
        val left = bag[index].quantity - quantity
        if (left > 0) bag[index] = bag[index].copy(quantity = left) else bag.removeAt(index)
    }

    fun setQuantity(lineId: Int, quantity: Int) {
        val index = bag.indexOfFirst { it.id == lineId }
        if (index >= 0) bag[index] = bag[index].copy(quantity = quantity.coerceIn(1, MAX_QUANTITY))
    }

    /** Removes a row and returns where it was, so the caller can offer Undo. */
    fun removeFromBag(lineId: Int): Pair<Int, BagLine>? {
        val index = bag.indexOfFirst { it.id == lineId }
        if (index < 0) return null
        return index to bag.removeAt(index)
    }

    /**
     * Puts a removed row back. It gets a new id: the list keeps each row's saved swipe state by id,
     * so the old id would bring the row back already swiped away.
     */
    fun restoreToBag(index: Int, line: BagLine) {
        bag.add(index.coerceIn(0, bag.size), line.copy(id = nextLineId++))
    }

    fun recordSearch(query: String) {
        val clean = query.trim().lowercase()
        if (clean.isEmpty()) return
        recentSearches.remove(clean)
        recentSearches.add(0, clean)
        while (recentSearches.size > MAX_RECENT_SEARCHES) recentSearches.removeAt(recentSearches.lastIndex)
    }

    /** Turns the bag into an order with today's date, then empties the bag. */
    fun placeOrder(total: Int): Order {
        val order = Order(
            number = "RR-" + (10500 + ++ordersPlaced),
            date = shortDate(epochMillis()),
            status = OrderStatus.Processing,
            itemCount = bagCount,
            total = total,
        )
        // A guest's order is not kept in the account's order list.
        if (signedIn) orders.add(0, order)
        lastOrder = order
        Recording.event("order-placed", mapOf("order" to order.number, "items" to order.itemCount, "total" to total))
        bag.clear()
        promoCode = null
        return order
    }

    companion object {
        const val MAX_QUANTITY = 9
        private const val MAX_RECENT_SEARCHES = 5
    }
}

val LocalShopState = staticCompositionLocalOf { ShopState() }

/** Null outside the shop, for example in a preview. Images then skip the shared transition. */
val LocalShopSharedTransitionScope = staticCompositionLocalOf<SharedTransitionScope?> { null }

/** The key that ties a product photo in a list to the same photo on the details screen. */
fun sharedPhotoKey(productNumber: Int, from: String) = "product-$productNumber-photo-$from"

/**
 * A modifier that makes a product photo a shared element (ANI-07) between two shop screens.
 * Returns [Modifier] unchanged outside the shop's NavDisplay.
 */
@Composable
fun sharedPhotoModifier(productNumber: Int, from: String): Modifier {
    val sharedScope = LocalShopSharedTransitionScope.current ?: return Modifier
    val animatedScope = LocalNavAnimatedContentScope.current
    return with(sharedScope) {
        Modifier.sharedElement(
            sharedContentState = rememberSharedContentState(key = sharedPhotoKey(productNumber, from)),
            animatedVisibilityScope = animatedScope,
        )
    }
}

/**
 * The whole shop flow: one Navigation Compose destination that hosts a Navigation 3 NavDisplay.
 * Back on the first shop screen leaves the shop.
 */
@Composable
fun ShopFlow(
    onExit: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    val backStack = rememberNavBackStack(ShopKeys, ShopKey.Login)
    // The recorder cannot see Navigation 3 either: the key on top names the screen.
    val top = backStack.lastOrNull()
    LaunchedEffect(top) {
        if (top is ShopKey) Recording.screen(top.screenName)
    }
    // retain, not remember: the bag must survive rotation, but not a new launch.
    val shopState = retain { ShopState() }

    // Back from the top bar: one screen back, or out of the shop from its first screen.
    val goBack: () -> Unit = {
        if (backStack.size > 1) backStack.removeAt(backStack.lastIndex) else onExit()
    }
    val enter: (Boolean) -> Unit = { signedIn ->
        shopState.signedIn = signedIn
        backStack.replaceAllWith(ShopKey.Home)
    }
    val logIn: () -> Unit = { enter(true) }
    val openProduct: (Int, String) -> Unit = { number, from -> backStack.add(ShopKey.Details(number, from)) }
    val openListing: (String?) -> Unit = { categoryId -> backStack.add(ShopKey.Listing(categoryId)) }
    val openTab: (ShopTab) -> Unit = { tab -> backStack.showTab(tab) }
    val openBag: () -> Unit = { if (backStack.lastOrNull() != ShopKey.Bag) backStack.add(ShopKey.Bag) }
    val logOut: () -> Unit = {
        shopState.signedIn = false
        backStack.replaceAllWith(ShopKey.Login)
    }

    SharedTransitionLayout {
        CompositionLocalProvider(
            LocalShopState provides shopState,
            LocalShopSharedTransitionScope provides this,
        ) {
            NavDisplay(
                backStack = backStack,
                onBack = { backStack.removeLastOrNull() },
                entryDecorators = listOf(rememberSaveableStateHolderNavEntryDecorator()),
                sharedTransitionScope = this,
                entryProvider = entryProvider {
                    entry<ShopKey.Login> {
                        LoginScreen(
                            onBack = goBack,
                            onLoggedIn = logIn,
                            onContinueAsGuest = { enter(false) },
                            onSignUp = { backStack.add(ShopKey.SignUp) },
                            onForgotPassword = { backStack.add(ShopKey.ForgotPassword) },
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.SignUp> {
                        SignUpScreen(
                            onBack = goBack,
                            onSignedUp = logIn,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.ForgotPassword> {
                        ForgotPasswordScreen(
                            onBack = goBack,
                            onDone = goBack,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Home> {
                        ShopHomeScreen(
                            onBack = goBack,
                            onOpenProduct = openProduct,
                            onOpenListing = openListing,
                            onOpenSearch = { backStack.showTab(ShopTab.Search, expand = true) },
                            onOpenBag = openBag,
                            onOpenTab = openTab,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Listing> { key ->
                        ProductListingScreen(
                            categoryId = key.categoryId,
                            onBack = goBack,
                            onOpenProduct = openProduct,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Details> { key ->
                        ProductDetailsScreen(
                            productNumber = key.productNumber,
                            from = key.from,
                            onBack = goBack,
                            onOpenProduct = openProduct,
                            onOpenBag = openBag,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Search> { key ->
                        SearchScreen(
                            expandAtStart = key.expand,
                            onBack = goBack,
                            onOpenProduct = openProduct,
                            onSearchByPhoto = { backStack.add(ShopKey.PhotoSearch) },
                            onOpenTab = openTab,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.PhotoSearch> {
                        PhotoSearchScreen(
                            onBack = goBack,
                            onResults = { query ->
                                shopState.recordSearch(query)
                                shopState.photoSearchQuery = query
                                goBack()
                            },
                        )
                    }
                    entry<ShopKey.Bag> {
                        BagScreen(
                            onBack = goBack,
                            onOpenProduct = openProduct,
                            onCheckout = { backStack.add(ShopKey.Checkout) },
                            onStartShopping = { openTab(ShopTab.Home) },
                            onOpenTab = openTab,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Checkout> {
                        CheckoutScreen(
                            onBack = goBack,
                            onChooseStore = { backStack.add(ShopKey.StoreLocator(choosing = true)) },
                            onContinueShopping = { openTab(ShopTab.Home) },
                            onViewOrders = { openTab(ShopTab.Profile) },
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.Profile> {
                        ProfileScreen(
                            onBack = goBack,
                            onOpenStores = { backStack.add(ShopKey.StoreLocator()) },
                            onLogOut = logOut,
                            onOpenTab = openTab,
                            onOpenSettings = onOpenSettings,
                        )
                    }
                    entry<ShopKey.StoreLocator> { key ->
                        StoreLocatorScreen(
                            choosing = key.choosing,
                            onBack = goBack,
                            onChosen = { storeId ->
                                shopState.pickUpStoreId = storeId
                                goBack()
                            },
                            onOpenSettings = onOpenSettings,
                        )
                    }
                },
            )
        }
    }
}

/**
 * Shows a bottom-bar tab. Tabs sit right above Home: whatever was opened on top of Home goes, so
 * back from any tab returns to Home, and back from Home leaves the shop.
 */
private fun NavBackStack<NavKey>.showTab(tab: ShopTab, expand: Boolean = false) {
    val home = indexOf(ShopKey.Home)
    if (home < 0) return
    val key: NavKey = when (tab) {
        ShopTab.Home -> ShopKey.Home
        ShopTab.Search -> ShopKey.Search(expand)
        ShopTab.Bag -> ShopKey.Bag
        ShopTab.Profile -> ShopKey.Profile
    }
    if (key == ShopKey.Home) {
        while (size > home + 1) removeAt(lastIndex)
        return
    }
    if (size == home + 2 && this[home + 1]::class == key::class) return
    // Add first and then trim, so NavDisplay sees one change and animates it forward.
    add(key)
    while (size > home + 2) removeAt(home + 1)
}

/** Replaces the whole back stack in one step, so NavDisplay never sees it empty. */
private fun NavBackStack<NavKey>.replaceAllWith(key: NavKey) {
    add(key)
    removeAll { it != key }
}
