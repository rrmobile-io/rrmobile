package com.example.rrmobile.compose.shop

import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.SharedTransitionScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateSetOf
import androidx.compose.runtime.remember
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
import com.example.rrmobile.compose.shop.details.ProductDetailsScreen
import com.example.rrmobile.compose.shop.forgot.ForgotPasswordScreen
import com.example.rrmobile.compose.shop.home.ShopHomeScreen
import com.example.rrmobile.compose.shop.listing.ProductListingScreen
import com.example.rrmobile.compose.shop.login.LoginScreen
import com.example.rrmobile.compose.shop.signup.SignUpScreen
import kotlinx.serialization.Serializable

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
}

/** What the shop remembers while it is open: the bag count and the wishlist. Memory only. */
@Stable
class ShopState {
    var bagCount by mutableIntStateOf(0)
    val favorites = mutableStateSetOf<Int>()

    fun toggleFavorite(productNumber: Int) {
        if (!favorites.remove(productNumber)) favorites.add(productNumber)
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
    val backStack = rememberNavBackStack(ShopKey.Login)
    val shopState = remember { ShopState() }

    // Back from the top bar: one screen back, or out of the shop from its first screen.
    val goBack: () -> Unit = {
        if (backStack.size > 1) backStack.removeAt(backStack.lastIndex) else onExit()
    }
    val logIn: () -> Unit = { backStack.replaceAllWith(ShopKey.Home) }
    val openProduct: (Int, String) -> Unit = { number, from -> backStack.add(ShopKey.Details(number, from)) }
    val openListing: (String?) -> Unit = { categoryId -> backStack.add(ShopKey.Listing(categoryId)) }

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
                            onOpenSettings = onOpenSettings,
                        )
                    }
                },
            )
        }
    }
}

/** Replaces the whole back stack in one step, so NavDisplay never sees it empty. */
private fun NavBackStack<NavKey>.replaceAllWith(key: NavKey) {
    add(key)
    removeAll { it != key }
}
