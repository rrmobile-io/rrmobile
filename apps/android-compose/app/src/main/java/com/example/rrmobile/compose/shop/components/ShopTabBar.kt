package com.example.rrmobile.compose.shop.components

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.ShopState
import com.example.rrmobile.compose.shop.ShopTab

/**
 * NAV-06: the shop's four destinations, with a number badge on the bag and a dot on the profile
 * while the wishlist has something in it (SRF-07). Every tab screen shows the same bar.
 */
@Composable
fun ShopTabBar(selected: ShopTab, onSelect: (ShopTab) -> Unit) {
    val shopState = LocalShopState.current
    val bagCount = shopState.bagCount
    val wishlistCount = shopState.favorites.size
    NavigationBar(modifier = Modifier.testTag("SHP-tabs")) {
        NavigationBarItem(
            selected = selected == ShopTab.Home,
            onClick = { onSelect(ShopTab.Home) },
            icon = { Icon(painter = painterResource(R.drawable.ic_home), contentDescription = null) },
            label = { Text(text = "Home") },
            modifier = Modifier.testTag("SHP-tab-home"),
        )
        NavigationBarItem(
            selected = selected == ShopTab.Search,
            onClick = { onSelect(ShopTab.Search) },
            icon = { Icon(painter = painterResource(R.drawable.ic_search), contentDescription = null) },
            label = { Text(text = "Search") },
            modifier = Modifier.testTag("SHP-tab-search"),
        )
        NavigationBarItem(
            selected = selected == ShopTab.Bag,
            onClick = { onSelect(ShopTab.Bag) },
            icon = {
                BadgedBox(
                    badge = {
                        if (bagCount > 0) Badge(containerColor = MaterialTheme.colorScheme.tertiary) { Text(text = bagCount.toString()) }
                    },
                ) {
                    Icon(painter = painterResource(R.drawable.ic_shopping_bag), contentDescription = null)
                }
            },
            label = { Text(text = "Bag") },
            modifier = Modifier.testTag("SHP-tab-bag"),
        )
        NavigationBarItem(
            selected = selected == ShopTab.Profile,
            onClick = { onSelect(ShopTab.Profile) },
            icon = {
                BadgedBox(badge = { if (wishlistCount > 0) Badge(containerColor = MaterialTheme.colorScheme.tertiary) }) {
                    Icon(painter = painterResource(R.drawable.ic_person), contentDescription = null)
                }
            },
            label = { Text(text = "Profile") },
            modifier = Modifier.testTag("SHP-tab-profile"),
        )
    }
}

/**
 * A minus, number and plus stepper. The number slides up or down as it changes (ANI-02).
 * [tag] prefixes the test tags of its three parts.
 */
@Composable
fun QuantityStepper(
    quantity: Int,
    onChange: (Int) -> Unit,
    tag: String,
    modifier: Modifier = Modifier,
    max: Int = ShopState.MAX_QUANTITY,
) {
    Row(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        IconButton(onClick = { onChange(quantity - 1) }, enabled = quantity > 1, modifier = Modifier.testTag("$tag-minus")) {
            Icon(painter = painterResource(R.drawable.ic_remove), contentDescription = "One less")
        }
        AnimatedContent(
            targetState = quantity,
            transitionSpec = {
                if (targetState > initialState) {
                    (slideInVertically { it } + fadeIn()) togetherWith (slideOutVertically { -it } + fadeOut())
                } else {
                    (slideInVertically { -it } + fadeIn()) togetherWith (slideOutVertically { it } + fadeOut())
                }
            },
            label = "quantity",
            modifier = Modifier.testTag("$tag-value"),
        ) { value ->
            Text(
                text = value.toString(),
                style = MaterialTheme.typography.titleMedium,
                textAlign = TextAlign.Center,
                modifier = Modifier.widthIn(min = 24.dp),
            )
        }
        IconButton(onClick = { onChange(quantity + 1) }, enabled = quantity < max, modifier = Modifier.testTag("$tag-plus")) {
            Icon(painter = painterResource(R.drawable.ic_add), contentDescription = "One more")
        }
    }
}
