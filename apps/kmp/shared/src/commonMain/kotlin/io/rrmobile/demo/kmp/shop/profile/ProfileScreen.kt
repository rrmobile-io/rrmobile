package io.rrmobile.demo.kmp.shop.profile

import io.rrmobile.demo.kmp.resources.*
import io.rrmobile.demo.kmp.platform.dynamicColorAvailable
import org.jetbrains.compose.resources.DrawableResource
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.settings.LocalAppSettings
import io.rrmobile.demo.kmp.settings.ThemeMode
import io.rrmobile.demo.kmp.shop.LocalShopState
import io.rrmobile.demo.kmp.shop.ShopTab
import io.rrmobile.demo.kmp.shop.components.ShopImage
import io.rrmobile.demo.kmp.shop.components.ShopTabBar
import io.rrmobile.demo.kmp.shop.components.Tag
import io.rrmobile.demo.kmp.shop.data.DemoImages
import io.rrmobile.demo.kmp.shop.data.Order
import io.rrmobile.demo.kmp.shop.data.OrderStatus
import io.rrmobile.demo.kmp.shop.data.ShopAccount
import io.rrmobile.demo.kmp.shop.data.formatPrice

/**
 * SHP-10: profile and settings. The avatar is a network image (GFX-03). Personal details are plain
 * text rows (SRF-03), not input, so only keyword and pattern masking can hide them. The theme
 * switches (SEL-03) change every colour at once (THM-02). Logging out asks in a dialog (OVL-01).
 */
@Composable
fun ProfileScreen(
    onBack: () -> Unit,
    onOpenStores: () -> Unit,
    /** Logs out, or for a guest goes to the login screen. */
    onLogOut: () -> Unit,
    onOpenTab: (ShopTab) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    val appSettings = LocalAppSettings.current
    val settings = appSettings.settings
    val customer = ShopAccount.customer
    val systemDark = isSystemInDarkTheme()
    var orderUpdates by rememberSaveable { mutableStateOf(true) }
    var newArrivals by rememberSaveable { mutableStateOf(false) }
    var offersByEmail by rememberSaveable { mutableStateOf(false) }
    var showLanguage by rememberSaveable { mutableStateOf(false) }
    var confirmLogOut by rememberSaveable { mutableStateOf(false) }
    val signedIn = shopState.signedIn
    // Orders belong to the account, so a guest sees none.
    val orders: List<Order> = if (signedIn) shopState.orders + ShopAccount.pastOrders else emptyList()

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = "Profile") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(Res.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(Res.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = MaterialTheme.colorScheme.background),
            )
        },
        bottomBar = { ShopTabBar(selected = ShopTab.Profile, onSelect = onOpenTab) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        LazyColumn(
            contentPadding = PaddingValues(top = padding.calculateTopPadding(), bottom = padding.calculateBottomPadding() + 24.dp),
            modifier = Modifier
                .fillMaxSize()
                .testTag("SHP-10-list"),
        ) {
            if (!signedIn) {
                item(key = "guest") { GuestHeader(onLogIn = onLogOut) }
            }
            if (signedIn) item(key = "header") {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp)
                        .testTag("SHP-10-header"),
                ) {
                    ShopImage(
                        url = DemoImages.url(customer.avatarSlot),
                        contentDescription = "Profile picture",
                        imagePadding = 0.dp,
                        modifier = Modifier
                            .size(72.dp)
                            .clip(CircleShape),
                    )
                    Spacer(Modifier.width(16.dp))
                    Column {
                        Text(text = customer.fullName, style = MaterialTheme.typography.headlineSmall)
                        Text(
                            text = "Member since ${customer.memberSince}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
            }

            if (signedIn) item(key = "details-title") { SectionTitle("Personal details") }
            if (signedIn) item(key = "details") {
                Column(modifier = Modifier.testTag("SHP-10-details")) {
                    DetailRow(label = "Full name", value = customer.fullName)
                    DetailRow(label = "Email", value = customer.email)
                    DetailRow(label = "Phone", value = customer.address.phone)
                    DetailRow(label = "Date of birth", value = customer.birthDate)
                    DetailRow(label = "Address", value = customer.address.lines.joinToString("\n"))
                    DetailRow(label = "Password", value = "Last changed 2 Sep 2026")
                }
            }

            if (orders.isNotEmpty()) item(key = "orders-title") { SectionTitle("Orders") }
            items(orders, key = { it.number }) { order -> OrderRow(order = order, modifier = Modifier.animateItem()) }

            item(key = "wishlist") {
                ListItem(
                    leadingContent = { Icon(painter = painterResource(Res.drawable.ic_favorite_border), contentDescription = null) },
                    supportingContent = {
                        val count = shopState.favorites.size
                        Text(text = if (count == 1) "1 saved item" else "$count saved items")
                    },
                    modifier = Modifier.testTag("SHP-10-wishlist"),
                ) { Text(text = "Wishlist") }
            }

            item(key = "prefs-title") { SectionTitle("Preferences") }
            item(key = "prefs") {
                Column(modifier = Modifier.testTag("SHP-10-preferences")) {
                    val dark = when (settings.themeMode) {
                        ThemeMode.System -> systemDark
                        ThemeMode.Dark -> true
                        ThemeMode.Light -> false
                    }
                    SwitchRow(
                        icon = Res.drawable.ic_dark_mode,
                        title = "Dark theme",
                        subtitle = if (settings.themeMode == ThemeMode.System) "Following the phone" else null,
                        checked = dark,
                        onCheckedChange = { on ->
                            appSettings.settings = settings.copy(themeMode = if (on) ThemeMode.Dark else ThemeMode.Light)
                        },
                        tag = "SHP-10-dark",
                    )
                    val dynamicAvailable = dynamicColorAvailable
                    SwitchRow(
                        icon = Res.drawable.ic_tune,
                        title = "Colours from my wallpaper",
                        subtitle = if (dynamicAvailable) null else "Needs Android 12 or newer",
                        checked = settings.dynamicColor && dynamicAvailable,
                        enabled = dynamicAvailable,
                        onCheckedChange = { appSettings.settings = settings.copy(dynamicColor = it) },
                        tag = "SHP-10-dynamic",
                    )
                    ListItem(
                        onClick = { showLanguage = true },
                        leadingContent = { Icon(painter = painterResource(Res.drawable.ic_language), contentDescription = null) },
                        supportingContent = { Text(text = if (settings.rightToLeft) "العربية, right to left" else "English") },
                        modifier = Modifier.testTag("SHP-10-language"),
                    ) { Text(text = "Language") }
                    HorizontalDivider(modifier = Modifier.padding(horizontal = 16.dp))
                    SwitchRow(
                        icon = Res.drawable.ic_notifications,
                        title = "Order updates",
                        checked = orderUpdates,
                        onCheckedChange = { orderUpdates = it },
                        tag = "SHP-10-notify-orders",
                    )
                    SwitchRow(
                        icon = Res.drawable.ic_notifications,
                        title = "New arrivals",
                        checked = newArrivals,
                        onCheckedChange = { newArrivals = it },
                        tag = "SHP-10-notify-new",
                    )
                    SwitchRow(
                        icon = Res.drawable.ic_local_offer,
                        title = "Offers by email",
                        subtitle = customer.email,
                        checked = offersByEmail,
                        onCheckedChange = { offersByEmail = it },
                        tag = "SHP-10-notify-offers",
                    )
                }
            }

            item(key = "stores") {
                ListItem(
                    onClick = onOpenStores,
                    leadingContent = { Icon(painter = painterResource(Res.drawable.ic_store), contentDescription = null) },
                    trailingContent = { Icon(painter = painterResource(Res.drawable.ic_chevron_right), contentDescription = null) },
                    supportingContent = { Text(text = "${ShopAccount.stores.size} stores, opening hours, directions") },
                    modifier = Modifier.testTag("SHP-10-stores"),
                ) { Text(text = "Find a store") }
            }

            if (signedIn) item(key = "logout") {
                OutlinedButton(
                    onClick = { confirmLogOut = true },
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = MaterialTheme.colorScheme.error),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp)
                        .height(52.dp)
                        .testTag("SHP-10-logout"),
                ) {
                    Icon(painter = painterResource(Res.drawable.ic_logout), contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(text = "Log out")
                }
            }
        }
    }

    if (showLanguage) {
        LanguageDialog(
            rightToLeft = settings.rightToLeft,
            onChoose = { rtl ->
                appSettings.settings = settings.copy(rightToLeft = rtl)
                showLanguage = false
            },
            onDismiss = { showLanguage = false },
        )
    }

    if (confirmLogOut) {
        AlertDialog(
            onDismissRequest = { confirmLogOut = false },
            icon = { Icon(painter = painterResource(Res.drawable.ic_logout), contentDescription = null) },
            title = { Text(text = "Log out?") },
            text = { Text(text = "Your bag stays on this phone. You can log in again at any time.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        confirmLogOut = false
                        onLogOut()
                    },
                    modifier = Modifier.testTag("SHP-10-logout-confirm"),
                ) { Text(text = "Log out") }
            },
            dismissButton = { TextButton(onClick = { confirmLogOut = false }) { Text(text = "Cancel") } },
            modifier = Modifier.testTag("SHP-10-logout-dialog"),
        )
    }
}

/** What a guest sees in place of the account header. */
@Composable
private fun GuestHeader(onLogIn: () -> Unit) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .padding(16.dp)
            .testTag("SHP-10-guest"),
    ) {
        Icon(
            painter = painterResource(Res.drawable.ic_person),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier
                .size(72.dp)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.surfaceVariant)
                .padding(16.dp),
        )
        Spacer(Modifier.width(16.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(text = "Guest", style = MaterialTheme.typography.headlineSmall)
            Text(
                text = "Log in to see your orders and details.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        Button(onClick = onLogIn, modifier = Modifier.testTag("SHP-10-login")) { Text(text = "Log in") }
    }
}

@Composable
private fun SectionTitle(text: String) {
    Text(
        text = text,
        style = MaterialTheme.typography.titleMedium,
        modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 24.dp, bottom = 4.dp),
    )
}

/** A label over a value, both plain text. The value is what keyword masking has to find. */
@Composable
private fun DetailRow(label: String, value: String) {
    ListItem(
        overlineContent = { Text(text = label) },
        modifier = Modifier.testTag("SHP-10-detail-${label.lowercase().replace(' ', '-')}"),
    ) { Text(text = value) }
}

@Composable
private fun OrderRow(order: Order, modifier: Modifier = Modifier) {
    ListItem(
        leadingContent = { Icon(painter = painterResource(Res.drawable.ic_receipt), contentDescription = null) },
        supportingContent = { Text(text = "${order.date} · ${if (order.itemCount == 1) "1 item" else "${order.itemCount} items"}") },
        trailingContent = {
            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(text = formatPrice(order.total), style = MaterialTheme.typography.titleSmall)
                Tag(text = order.status.label, accent = order.status == OrderStatus.Processing)
            }
        },
        modifier = modifier.testTag("SHP-10-order-${order.number}"),
    ) { Text(text = order.number) }
}

@Composable
private fun SwitchRow(
    icon: DrawableResource,
    title: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    tag: String,
    subtitle: String? = null,
    enabled: Boolean = true,
) {
    // The whole row toggles the switch. The checkable ListItem overload is not used because it
    // tints the row while checked, which looks uneven in a list of settings.
    ListItem(
        enabled = enabled,
        leadingContent = { Icon(painter = painterResource(icon), contentDescription = null) },
        trailingContent = { Switch(checked = checked, onCheckedChange = null, enabled = enabled) },
        supportingContent = subtitle?.let { { Text(text = it) } },
        modifier = Modifier
            .toggleable(value = checked, enabled = enabled, role = Role.Switch, onValueChange = onCheckedChange)
            .testTag(tag),
    ) { Text(text = title) }
}

/** A choice of two languages. The text stays English; Arabic turns the layout right to left (THM-04). */
@Composable
private fun LanguageDialog(rightToLeft: Boolean, onChoose: (Boolean) -> Unit, onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        icon = { Icon(painter = painterResource(Res.drawable.ic_language), contentDescription = null) },
        title = { Text(text = "Language") },
        text = {
            Column(modifier = Modifier.selectableGroup()) {
                listOf(false to "English", true to "العربية").forEach { (rtl, label) ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(MaterialTheme.shapes.small)
                            .selectable(selected = rightToLeft == rtl, onClick = { onChoose(rtl) }, role = Role.RadioButton)
                            .padding(vertical = 8.dp)
                            .testTag(if (rtl) "SHP-10-language-ar" else "SHP-10-language-en"),
                    ) {
                        RadioButton(selected = rightToLeft == rtl, onClick = null)
                        Spacer(Modifier.width(12.dp))
                        Text(text = label, style = MaterialTheme.typography.bodyLarge)
                    }
                }
                Spacer(Modifier.height(8.dp))
                Text(
                    text = "The demo's text is English only. Arabic turns the layout right to left.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text(text = "Close") } },
    )
}
