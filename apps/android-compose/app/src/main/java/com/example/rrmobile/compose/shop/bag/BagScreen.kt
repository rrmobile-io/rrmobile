package com.example.rrmobile.compose.shop.bag

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Surface
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TextField
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.rememberSwipeToDismissBoxState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.BagLine
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.ShopTab
import com.example.rrmobile.compose.shop.components.QuantityStepper
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.components.ShopTabBar
import com.example.rrmobile.compose.shop.data.DemoImages
import com.example.rrmobile.compose.shop.data.ShopAccount
import com.example.rrmobile.compose.shop.data.formatPrice
import com.example.rrmobile.rrUnmask
import kotlinx.coroutines.launch

/**
 * SHP-08: the bag. Rows swipe away in both directions (SCR-11): to the end to save for later, to
 * the start to remove. Rows animate as they come and go (SCR-02). A promo code field (INP-01),
 * totals whose discount row slides in (ANI-01), a checkout button and an empty state.
 */
@Composable
fun BagScreen(
    onBack: () -> Unit,
    onOpenProduct: (Int, String) -> Unit,
    onCheckout: () -> Unit,
    onStartShopping: () -> Unit,
    onOpenTab: (ShopTab) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val totals = shopState.totals()

    // Removes a row, then offers Undo. "saved" also puts the product in the wishlist.
    val takeOut: (BagLine, Boolean) -> Unit = { line, saved ->
        val removed = shopState.removeFromBag(line.id)
        val wasFavorite = line.productNumber in shopState.favorites
        if (saved) shopState.favorites.add(line.productNumber)
        if (removed != null) {
            scope.launch {
                snackbarHostState.currentSnackbarData?.dismiss()
                val result = snackbarHostState.showSnackbar(
                    message = if (saved) "Saved ${line.product.name} for later." else "Removed ${line.product.name}.",
                    actionLabel = "Undo",
                    duration = SnackbarDuration.Long,
                )
                if (result == SnackbarResult.ActionPerformed) {
                    shopState.restoreToBag(removed.first, removed.second)
                    if (saved && !wasFavorite) shopState.favorites.remove(line.productNumber)
                }
            }
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text(text = "Bag")
                        if (shopState.bagCount > 0) {
                            Text(
                                text = if (shopState.bagCount == 1) "1 item" else "${shopState.bagCount} items",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(R.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = MaterialTheme.colorScheme.background),
            )
        },
        bottomBar = {
            Column {
                AnimatedVisibility(visible = shopState.bag.isNotEmpty(), enter = fadeIn(), exit = fadeOut()) {
                    CheckoutBar(total = totals.total, onCheckout = onCheckout)
                }
                ShopTabBar(selected = ShopTab.Bag, onSelect = onOpenTab)
            }
        },
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        AnimatedContent(
            targetState = shopState.bag.isEmpty(),
            transitionSpec = { fadeIn() togetherWith fadeOut() },
            label = "bag",
            modifier = Modifier.padding(padding),
        ) { empty ->
            if (empty) {
                EmptyBag(onStartShopping = onStartShopping)
            } else {
                LazyColumn(
                    contentPadding = PaddingValues(vertical = 8.dp),
                    modifier = Modifier
                        .fillMaxSize()
                        .testTag("SHP-08-list"),
                ) {
                    items(shopState.bag, key = { it.id }) { line ->
                        SwipeableBagRow(
                            line = line,
                            onOpen = { onOpenProduct(line.productNumber, "bag-${line.id}") },
                            onQuantityChange = { shopState.setQuantity(line.id, it) },
                            onSaveForLater = { takeOut(line, true) },
                            onRemove = { takeOut(line, false) },
                            modifier = Modifier.animateItem(),
                        )
                    }
                    item(key = "free-delivery") {
                        FreeDeliveryHint(subtotal = totals.subtotal - totals.discount, modifier = Modifier.animateItem())
                    }
                    item(key = "promo") {
                        PromoCodeField(modifier = Modifier.animateItem())
                    }
                    item(key = "totals") {
                        TotalsTable(
                            totals = totals,
                            discountLabel = shopState.promoCode?.code,
                            tag = "SHP-08-totals",
                            modifier = Modifier
                                .padding(horizontal = 16.dp, vertical = 16.dp)
                                .animateItem(),
                        )
                    }
                }
            }
        }
    }
}

/** SCR-11: a row that swipes away. The colour behind it and its icon tell which way does what. */
@Composable
private fun SwipeableBagRow(
    line: BagLine,
    onOpen: () -> Unit,
    onQuantityChange: (Int) -> Unit,
    onSaveForLater: () -> Unit,
    onRemove: () -> Unit,
    modifier: Modifier = Modifier,
) {
    // A row goes only after 40% of its width, so a small drag does not remove it.
    val state = rememberSwipeToDismissBoxState(positionalThreshold = { width -> width * 0.4f })
    SwipeToDismissBox(
        state = state,
        backgroundContent = {
            val direction = state.dismissDirection
            val save = direction == SwipeToDismissBoxValue.StartToEnd
            val color by animateColorAsState(
                targetValue = when (direction) {
                    SwipeToDismissBoxValue.StartToEnd -> MaterialTheme.colorScheme.tertiaryContainer
                    SwipeToDismissBoxValue.EndToStart -> MaterialTheme.colorScheme.error
                    SwipeToDismissBoxValue.Settled -> MaterialTheme.colorScheme.background
                },
                label = "swipe background",
            )
            val contentColor = if (save) MaterialTheme.colorScheme.onTertiaryContainer else MaterialTheme.colorScheme.onError
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = if (save) Arrangement.Start else Arrangement.End,
                modifier = Modifier
                    .fillMaxSize()
                    .background(color)
                    .padding(horizontal = 24.dp),
            ) {
                if (direction != SwipeToDismissBoxValue.Settled) {
                    Icon(
                        painter = painterResource(if (save) R.drawable.ic_favorite else R.drawable.ic_delete),
                        contentDescription = null,
                        tint = contentColor,
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(text = if (save) "Save for later" else "Remove", style = MaterialTheme.typography.labelLarge, color = contentColor)
                }
            }
        },
        onDismiss = { value ->
            when (value) {
                SwipeToDismissBoxValue.StartToEnd -> onSaveForLater()
                SwipeToDismissBoxValue.EndToStart -> onRemove()
                SwipeToDismissBoxValue.Settled -> Unit
            }
        },
        modifier = modifier.testTag("SHP-08-row-${line.id}"),
    ) {
        BagRow(line = line, onOpen = onOpen, onQuantityChange = onQuantityChange, onRemove = onRemove)
    }
}

/** SRF-03 in spirit: a list row with a picture, three lines of text and controls at the end. */
@Composable
private fun BagRow(line: BagLine, onOpen: () -> Unit, onQuantityChange: (Int) -> Unit, onRemove: () -> Unit) {
    val product = line.product
    Surface(color = MaterialTheme.colorScheme.background) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
        ) {
            ShopImage(
                url = DemoImages.product(product.number),
                contentDescription = product.name,
                modifier = Modifier
                    .size(88.dp)
                    .clip(MaterialTheme.shapes.medium)
                    .clickable(onClick = onOpen),
            )
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(text = product.brand.uppercase(), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text(text = product.name, style = MaterialTheme.typography.titleSmall, maxLines = 1)
                Text(
                    text = "${line.color} · ${line.size}",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                )
                Spacer(Modifier.height(4.dp))
                Text(text = formatPrice(line.total), style = MaterialTheme.typography.titleSmall, modifier = Modifier.testTag("SHP-08-row-${line.id}-total"))
            }
            Column(horizontalAlignment = Alignment.End) {
                IconButton(onClick = onRemove, modifier = Modifier.testTag("SHP-08-row-${line.id}-remove")) {
                    Icon(painter = painterResource(R.drawable.ic_delete), contentDescription = "Remove ${product.name}")
                }
                QuantityStepper(quantity = line.quantity, onChange = onQuantityChange, tag = "SHP-08-row-${line.id}-quantity")
            }
        }
    }
}

/** How far the bag is from free delivery, as a bar that fills up. */
@Composable
private fun FreeDeliveryHint(subtotal: Int, modifier: Modifier = Modifier) {
    val missing = ShopAccount.FREE_DELIVERY_FROM - subtotal
    Column(
        verticalArrangement = Arrangement.spacedBy(8.dp),
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(painter = painterResource(R.drawable.ic_local_shipping), contentDescription = null)
            Spacer(Modifier.width(8.dp))
            Text(
                text = if (missing > 0) "Add ${formatPrice(missing)} more for free delivery" else "Your delivery is free",
                style = MaterialTheme.typography.bodyMedium,
            )
        }
        LinearProgressIndicator(
            progress = { (subtotal.toFloat() / ShopAccount.FREE_DELIVERY_FROM).coerceIn(0f, 1f) },
            modifier = Modifier.fillMaxWidth(),
        )
    }
}

/**
 * INP-01: a filled text field for a promo code, with an Apply button at its end.
 *
 * Unmasked on purpose (decision 16): a promo code is not private, so this field is the place to
 * try the SDK's per-field unmask API. The field carries rrUnmask, so what is typed is recorded as it is.
 */
@Composable
private fun PromoCodeField(modifier: Modifier = Modifier) {
    val shopState = LocalShopState.current
    val focusManager = LocalFocusManager.current
    var code by rememberSaveable { mutableStateOf("") }
    var error by rememberSaveable { mutableStateOf<String?>(null) }
    val applied = shopState.promoCode

    val apply: () -> Unit = {
        val match = ShopAccount.promoCode(code)
        when {
            code.isBlank() -> error = "Enter a code first."
            match == null -> error = "“${code.trim()}” is not a valid code."
            match.discount(shopState.subtotal) == 0 -> error = "${match.code} needs a bigger bag: ${match.label}."
            else -> {
                shopState.promoCode = match
                error = null
                code = ""
                focusManager.clearFocus()
            }
        }
    }

    Column(modifier = modifier.padding(horizontal = 16.dp, vertical = 8.dp)) {
        if (applied != null) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(MaterialTheme.shapes.medium)
                    .background(MaterialTheme.colorScheme.tertiaryContainer)
                    .padding(start = 16.dp, top = 4.dp, bottom = 4.dp)
                    .testTag("SHP-08-promo-applied"),
            ) {
                Icon(painter = painterResource(R.drawable.ic_local_offer), contentDescription = null, tint = MaterialTheme.colorScheme.onTertiaryContainer)
                Spacer(Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(text = applied.code, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.onTertiaryContainer)
                    Text(text = applied.label, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onTertiaryContainer)
                }
                TextButton(onClick = { shopState.promoCode = null }, modifier = Modifier.testTag("SHP-08-promo-remove")) {
                    Text(text = "Remove")
                }
            }
        } else {
            TextField(
                value = code,
                onValueChange = {
                    code = it.uppercase().filter { char -> char.isLetterOrDigit() }.take(16)
                    error = null
                },
                label = { Text(text = "Promo code") },
                leadingIcon = { Icon(painter = painterResource(R.drawable.ic_local_offer), contentDescription = null) },
                trailingIcon = {
                    TextButton(onClick = apply, modifier = Modifier.testTag("SHP-08-promo-apply")) { Text(text = "Apply") }
                },
                supportingText = { Text(text = error ?: "Try ${ShopAccount.promoCodes.first().code}.") },
                isError = error != null,
                singleLine = true,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, imeAction = ImeAction.Done),
                keyboardActions = KeyboardActions(onDone = { apply() }),
                modifier = Modifier
                    .fillMaxWidth()
                    .rrUnmask()
                    .testTag("SHP-08-promo"),
            )
        }
    }
}

@Composable
private fun CheckoutBar(total: Int, onCheckout: () -> Unit) {
    Surface(tonalElevation = 3.dp, shadowElevation = 6.dp) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 12.dp),
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(text = "Total", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text(text = formatPrice(total), style = MaterialTheme.typography.titleLarge, modifier = Modifier.testTag("SHP-08-bar-total"))
            }
            Button(onClick = onCheckout, modifier = Modifier.height(52.dp).testTag("SHP-08-checkout")) {
                Icon(painter = painterResource(R.drawable.ic_lock), contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text(text = "Check out")
            }
        }
    }
}

@Composable
private fun EmptyBag(onStartShopping: () -> Unit) {
    Box(contentAlignment = Alignment.Center, modifier = Modifier.fillMaxSize().testTag("SHP-08-empty")) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(32.dp)) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size(96.dp)
                    .clip(MaterialTheme.shapes.extraLarge)
                    .background(MaterialTheme.colorScheme.surfaceVariant),
            ) {
                Icon(painter = painterResource(R.drawable.ic_shopping_bag), contentDescription = null, modifier = Modifier.size(44.dp))
            }
            Spacer(Modifier.height(20.dp))
            Text(text = "Your bag is empty", style = MaterialTheme.typography.headlineSmall)
            Spacer(Modifier.height(8.dp))
            Text(
                text = "Things you add to your bag show up here.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Spacer(Modifier.height(24.dp))
            Button(onClick = onStartShopping, modifier = Modifier.testTag("SHP-08-start-shopping")) { Text(text = "Start shopping") }
        }
    }
}
