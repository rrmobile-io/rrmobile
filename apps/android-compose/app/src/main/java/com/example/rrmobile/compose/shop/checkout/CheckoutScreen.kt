package com.example.rrmobile.compose.shop.checkout

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.LocalShopState
import com.example.rrmobile.compose.shop.bag.TotalsTable
import com.example.rrmobile.compose.shop.bag.totals
import com.example.rrmobile.compose.shop.data.Address
import com.example.rrmobile.compose.shop.data.DeliveryOption
import com.example.rrmobile.compose.shop.data.ShopAccount
import com.example.rrmobile.compose.shop.data.formatPrice
import com.example.rrmobile.rrMask
import kotlinx.coroutines.delay

private enum class Step(val title: String, val next: String) {
    Address("Address", "Continue to delivery"),
    Delivery("Delivery", "Continue to payment"),
    Payment("Payment", "Review order"),
    Review("Review", "Place order"),
}

private val emptyAddress = Address("", "", "", "", "", "", "United States", "")

private val AddressSaver = listSaver<Address, String>(
    save = { listOf(it.fullName, it.street, it.apartment, it.city, it.region, it.postalCode, it.country, it.phone) },
    restore = { Address(it[0], it[1], it[2], it[3], it[4], it[5], it[6], it[7]) },
)

/** The address fields that must not be empty, by label. */
private fun Address.missing(): Set<String> = buildSet {
    if (fullName.isBlank()) add("Full name")
    if (street.isBlank()) add("Street address")
    if (city.isBlank()) add("City")
    if (region.isBlank()) add("State")
    if (postalCode.length < 5) add("ZIP code")
    if (phone.count(Char::isDigit) < 7) add("Phone")
}

/**
 * SHP-09: checkout in four steps: address, delivery, payment and review. The address form and the
 * card fields carry autofill content types (INP-09) and are the main masking test. Delivery is a
 * radio group (SEL-02). Payment is laid out with ConstraintLayout (LAY-15). Placing the order asks
 * in an alert dialog (OVL-01), then the confirmation plays a Lottie animation (PLC-07).
 */
@Composable
fun CheckoutScreen(
    onBack: () -> Unit,
    onChooseStore: () -> Unit,
    onContinueShopping: () -> Unit,
    onViewOrders: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    var step by rememberSaveable { mutableStateOf(Step.Address) }
    var address by rememberSaveable(stateSaver = AddressSaver) { mutableStateOf(emptyAddress) }
    var delivery by rememberSaveable { mutableStateOf(DeliveryOption.Standard) }
    var cardNumber by rememberSaveable { mutableStateOf("") }
    val cardExpiry = rememberTextFieldState()
    val cardCvv = rememberTextFieldState()
    var cardName by rememberSaveable { mutableStateOf("") }
    var saveCard by rememberSaveable { mutableStateOf(false) }
    var showErrors by rememberSaveable { mutableStateOf(false) }
    var confirming by rememberSaveable { mutableStateOf(false) }
    var placing by rememberSaveable { mutableStateOf(false) }
    var placedOrderNumber by rememberSaveable { mutableStateOf<String?>(null) }

    val card = CardForm(cardNumber, cardExpiry, cardCvv, cardName, saveCard)
    val totals = shopState.totals(delivery)
    val pickUpStore = ShopAccount.stores.firstOrNull { it.id == shopState.pickUpStoreId }
    val placedOrder = shopState.lastOrder?.takeIf { it.number == placedOrderNumber }

    val stepIsValid = when (step) {
        Step.Address -> address.missing().isEmpty()
        Step.Delivery -> delivery != DeliveryOption.PickUp || pickUpStore != null
        Step.Payment -> card.isComplete
        Step.Review -> true
    }
    val goBack: () -> Unit = {
        when {
            placedOrder != null -> onContinueShopping()
            step != Step.Address -> {
                step = Step.entries[step.ordinal - 1]
                showErrors = false
            }
            else -> onBack()
        }
    }
    val goForward: () -> Unit = {
        if (!stepIsValid) {
            showErrors = true
        } else if (step == Step.Review) {
            confirming = true
        } else {
            step = Step.entries[step.ordinal + 1]
            showErrors = false
        }
    }

    // Back goes one step back, not out of the checkout.
    BackHandler(enabled = placedOrder != null || step != Step.Address, onBack = goBack)

    LaunchedEffect(placing) {
        if (placing) {
            delay(1200)
            placedOrderNumber = shopState.placeOrder(totals.total).number
            placing = false
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = if (placedOrder != null) "Order placed" else "Checkout") },
                navigationIcon = {
                    IconButton(onClick = goBack, modifier = Modifier.testTag("SHP-09-back")) {
                        Icon(
                            painter = painterResource(if (placedOrder != null) R.drawable.ic_close else R.drawable.ic_arrow_back),
                            contentDescription = if (placedOrder != null) "Close" else "Back",
                        )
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
            if (placedOrder == null && shopState.bag.isNotEmpty()) {
                Surface(tonalElevation = 3.dp, shadowElevation = 6.dp) {
                    Button(
                        onClick = goForward,
                        enabled = !placing,
                        modifier = Modifier
                            .fillMaxWidth()
                            .navigationBarsPadding()
                            .padding(horizontal = 16.dp, vertical = 12.dp)
                            .height(52.dp)
                            .testTag("SHP-09-continue"),
                    ) {
                        Text(text = if (step == Step.Review) "${step.next} · ${formatPrice(totals.total)}" else step.next)
                    }
                }
            }
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Box(modifier = Modifier.padding(padding).fillMaxSize().imePadding()) {
            when {
                placedOrder != null -> OrderConfirmation(
                    order = placedOrder,
                    onContinueShopping = onContinueShopping,
                    onViewOrders = onViewOrders,
                )
                shopState.bag.isEmpty() -> EmptyCheckout(onBack = onBack)
                else -> Column {
                    StepIndicator(current = step, onPick = { if (it < step) step = it })
                    AnimatedContent(
                        targetState = step,
                        transitionSpec = {
                            val forward = targetState > initialState
                            (slideInHorizontally { if (forward) it else -it } + fadeIn()) togetherWith
                                (slideOutHorizontally { if (forward) -it else it } + fadeOut())
                        },
                        label = "checkout step",
                    ) { shown ->
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .verticalScroll(rememberScrollState())
                                .padding(16.dp),
                        ) {
                            when (shown) {
                                Step.Address -> AddressStep(
                                    address = address,
                                    showErrors = showErrors,
                                    savedAddress = if (shopState.signedIn) ShopAccount.customer.address else null,
                                    onChange = { address = it },
                                )
                                Step.Delivery -> DeliveryStep(
                                    selected = delivery,
                                    standardPrice = shopState.totals(DeliveryOption.Standard).delivery,
                                    storeName = pickUpStore?.name,
                                    showErrors = showErrors,
                                    onSelect = { delivery = it },
                                    onChooseStore = onChooseStore,
                                )
                                Step.Payment -> PaymentStep(
                                    form = card,
                                    showErrors = showErrors,
                                    onNumberChange = { cardNumber = it },
                                    onNameChange = { cardName = it },
                                    onSaveChange = { saveCard = it },
                                )
                                Step.Review -> ReviewStep(
                                    address = address,
                                    delivery = delivery,
                                    storeName = pickUpStore?.name,
                                    card = card,
                                    onEdit = { step = it },
                                )
                            }
                            if (shown == Step.Review) {
                                Spacer(Modifier.height(16.dp))
                                TotalsTable(totals = totals, discountLabel = shopState.promoCode?.code, tag = "SHP-09-totals")
                            }
                        }
                    }
                }
            }
            if (placing) {
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier
                        .fillMaxSize()
                        .background(MaterialTheme.colorScheme.scrim.copy(alpha = 0.4f))
                        .clickable(enabled = true, onClick = {}),
                ) {
                    Surface(shape = MaterialTheme.shapes.large) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(24.dp)) {
                            CircularProgressIndicator(modifier = Modifier.size(28.dp))
                            Spacer(Modifier.width(16.dp))
                            Text(text = "Placing your order…", style = MaterialTheme.typography.bodyLarge)
                        }
                    }
                }
            }
        }
    }

    if (confirming) {
        // OVL-01: a second window with a scrim, an icon, a title, text and two buttons.
        AlertDialog(
            onDismissRequest = { confirming = false },
            icon = { Icon(painter = painterResource(R.drawable.ic_lock), contentDescription = null) },
            title = { Text(text = "Place your order?") },
            text = {
                Text(
                    text = "You will pay ${formatPrice(totals.total)} with the card ending in ${card.last4}. " +
                        "This is a demo: nothing is charged.",
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        confirming = false
                        placing = true
                    },
                    modifier = Modifier.testTag("SHP-09-confirm"),
                ) { Text(text = "Place order") }
            },
            dismissButton = {
                TextButton(onClick = { confirming = false }, modifier = Modifier.testTag("SHP-09-not-yet")) { Text(text = "Not yet") }
            },
            modifier = Modifier.testTag("SHP-09-dialog"),
        )
    }
}

/** Numbered circles for the four steps. A finished step shows a check and can be tapped to go back. */
@Composable
private fun StepIndicator(current: Step, onPick: (Step) -> Unit) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp)
            .testTag("SHP-09-steps"),
    ) {
        Step.entries.forEach { step ->
            val done = step < current
            val active = step == current
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .weight(1f)
                    .clip(MaterialTheme.shapes.small)
                    .clickable(enabled = done, onClick = { onPick(step) })
                    .padding(vertical = 4.dp),
            ) {
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier
                        .size(24.dp)
                        .clip(CircleShape)
                        .background(
                            when {
                                done || active -> MaterialTheme.colorScheme.primary
                                else -> MaterialTheme.colorScheme.surfaceVariant
                            },
                        ),
                ) {
                    if (done) {
                        Icon(
                            painter = painterResource(R.drawable.ic_check),
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.onPrimary,
                            modifier = Modifier.size(16.dp),
                        )
                    } else {
                        Text(
                            text = (step.ordinal + 1).toString(),
                            style = MaterialTheme.typography.labelMedium,
                            color = if (active) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
                Spacer(Modifier.width(6.dp))
                Text(
                    text = step.title,
                    style = MaterialTheme.typography.labelMedium,
                    color = if (active) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                )
            }
        }
    }
}

/** The address form. Every field has an autofill content type (INP-09). */
@Composable
private fun AddressStep(address: Address, showErrors: Boolean, savedAddress: Address?, onChange: (Address) -> Unit) {
    val missing = if (showErrors) address.missing() else emptySet()
    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.testTag("SHP-09-address")) {
        Text(text = "Where should it go?", style = MaterialTheme.typography.titleLarge)
        // Only a signed-in customer has a saved address; a guest types it.
        if (savedAddress != null) {
            FilledTonalButton(
                onClick = { onChange(savedAddress) },
                modifier = Modifier.testTag("SHP-09-saved-address"),
            ) {
                Icon(painter = painterResource(R.drawable.ic_location_on), contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text(text = "Use my saved address")
            }
        }
        AddressField("Full name", address.fullName, missing, ContentType.PersonFullName, "name") { onChange(address.copy(fullName = it)) }
        AddressField("Street address", address.street, missing, ContentType.AddressStreet, "street") { onChange(address.copy(street = it)) }
        AddressField(
            "Apartment, suite (optional)",
            address.apartment,
            missing,
            ContentType.AddressAuxiliaryDetails,
            "apartment",
        ) { onChange(address.copy(apartment = it)) }
        AddressField("City", address.city, missing, ContentType.AddressLocality, "city") { onChange(address.copy(city = it)) }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            AddressField(
                "State",
                address.region,
                missing,
                ContentType.AddressRegion,
                "state",
                capitalization = KeyboardCapitalization.Characters,
                modifier = Modifier.weight(1f),
            ) { onChange(address.copy(region = it.take(2).uppercase())) }
            AddressField(
                "ZIP code",
                address.postalCode,
                missing,
                ContentType.PostalCode,
                "zip",
                keyboardType = KeyboardType.Number,
                modifier = Modifier.weight(1f),
            ) { onChange(address.copy(postalCode = it.filter(Char::isDigit).take(5))) }
        }
        AddressField("Country", address.country, missing, ContentType.AddressCountry, "country") { onChange(address.copy(country = it)) }
        AddressField(
            "Phone",
            address.phone,
            missing,
            ContentType.PhoneNumber,
            "phone",
            keyboardType = KeyboardType.Phone,
            imeAction = ImeAction.Done,
        ) { onChange(address.copy(phone = it.filter { c -> c.isDigit() || c in "+ ()-" }.take(20))) }
    }
}

@Composable
private fun AddressField(
    label: String,
    value: String,
    missing: Set<String>,
    contentType: ContentType,
    tag: String,
    modifier: Modifier = Modifier.fillMaxWidth(),
    keyboardType: KeyboardType = KeyboardType.Text,
    capitalization: KeyboardCapitalization = KeyboardCapitalization.Words,
    imeAction: ImeAction = ImeAction.Next,
    onValueChange: (String) -> Unit,
) {
    val error = label in missing
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        label = { Text(text = label) },
        singleLine = true,
        isError = error,
        supportingText = if (error) {
            { Text(text = "Required") }
        } else {
            null
        },
        keyboardOptions = KeyboardOptions(capitalization = capitalization, keyboardType = keyboardType, imeAction = imeAction),
        modifier = modifier
            .testTag("SHP-09-address-$tag")
            .semantics { this.contentType = contentType },
    )
}

/** SEL-02: one of three delivery options, as a radio group. */
@Composable
private fun DeliveryStep(
    selected: DeliveryOption,
    standardPrice: Int,
    storeName: String?,
    showErrors: Boolean,
    onSelect: (DeliveryOption) -> Unit,
    onChooseStore: () -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(text = "How should it arrive?", style = MaterialTheme.typography.titleLarge)
        Column(verticalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.selectableGroup().testTag("SHP-09-delivery")) {
            DeliveryOption.entries.forEach { option ->
                val isSelected = option == selected
                val price = when (option) {
                    DeliveryOption.Standard -> standardPrice
                    else -> option.price
                }
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(MaterialTheme.shapes.medium)
                        .border(
                            BorderStroke(
                                if (isSelected) 2.dp else 1.dp,
                                if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                            ),
                            MaterialTheme.shapes.medium,
                        )
                        .selectable(selected = isSelected, onClick = { onSelect(option) }, role = Role.RadioButton)
                        .padding(12.dp)
                        .testTag("SHP-09-delivery-${option.name.lowercase()}"),
                ) {
                    RadioButton(selected = isSelected, onClick = null)
                    Spacer(Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(text = option.title, style = MaterialTheme.typography.titleMedium)
                        Text(
                            text = option.detail,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    Text(text = if (price == 0) "Free" else formatPrice(price), style = MaterialTheme.typography.titleSmall)
                }
            }
        }
        if (selected == DeliveryOption.PickUp) {
            OutlinedCard(modifier = Modifier.fillMaxWidth()) {
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(16.dp)) {
                    Icon(painter = painterResource(R.drawable.ic_store), contentDescription = null)
                    Spacer(Modifier.width(12.dp))
                    Text(
                        text = storeName ?: "No store chosen yet",
                        style = MaterialTheme.typography.bodyLarge,
                        color = if (storeName == null && showErrors) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface,
                        modifier = Modifier.weight(1f).testTag("SHP-09-store"),
                    )
                    TextButton(onClick = onChooseStore, modifier = Modifier.testTag("SHP-09-choose-store")) {
                        Text(text = if (storeName == null) "Choose" else "Change")
                    }
                }
            }
        }
    }
}

/** Everything chosen so far, each part with an Edit button that goes back to its step. */
@Composable
private fun ReviewStep(
    address: Address,
    delivery: DeliveryOption,
    storeName: String?,
    card: CardForm,
    onEdit: (Step) -> Unit,
) {
    val shopState = LocalShopState.current
    Column(verticalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.testTag("SHP-09-review")) {
        Text(text = "Check your order", style = MaterialTheme.typography.titleLarge)
        ReviewSection(
            title = if (delivery == DeliveryOption.PickUp) "Billing address" else "Ship to",
            onEdit = { onEdit(Step.Address) },
        ) {
            // Text is recorded as it is unless something says otherwise. A name, an address and
            // a phone number are what rrMask is for: the recording keeps their place and length.
            Column(modifier = Modifier.rrMask().testTag("SHP-09-review-address")) {
                Text(text = address.fullName, style = MaterialTheme.typography.bodyLarge)
                address.lines.forEach { Text(text = it, style = MaterialTheme.typography.bodyMedium) }
                Text(text = address.phone, style = MaterialTheme.typography.bodyMedium)
            }
        }
        ReviewSection(title = "Delivery", onEdit = { onEdit(Step.Delivery) }) {
            Text(text = delivery.title, style = MaterialTheme.typography.bodyLarge)
            Text(
                text = if (delivery == DeliveryOption.PickUp) storeName.orEmpty() else delivery.detail,
                style = MaterialTheme.typography.bodyMedium,
            )
        }
        ReviewSection(title = "Payment", onEdit = { onEdit(Step.Payment) }) {
            Column(modifier = Modifier.rrMask().testTag("SHP-09-review-card")) {
                Text(text = "Card ending in ${card.last4}", style = MaterialTheme.typography.bodyLarge)
                Text(text = "Expires ${card.expiryText} · ${card.name}", style = MaterialTheme.typography.bodyMedium)
            }
        }
        ReviewSection(title = "Items (${shopState.bagCount})", onEdit = null) {
            shopState.bag.forEach { line ->
                Row(modifier = Modifier.padding(vertical = 2.dp)) {
                    Text(
                        text = "${line.quantity} × ${line.product.name}, ${line.color}, ${line.size}",
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.weight(1f),
                    )
                    Text(text = formatPrice(line.total), style = MaterialTheme.typography.bodyMedium)
                }
            }
        }
    }
}

@Composable
private fun ReviewSection(title: String, onEdit: (() -> Unit)?, content: @Composable () -> Unit) {
    OutlinedCard(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(start = 16.dp, end = 8.dp, top = 8.dp, bottom = 16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = title,
                    style = MaterialTheme.typography.labelLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.weight(1f).padding(vertical = 12.dp),
                )
                if (onEdit != null) {
                    TextButton(onClick = onEdit) { Text(text = "Edit") }
                }
            }
            content()
        }
    }
}

@Composable
private fun EmptyCheckout(onBack: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .fillMaxSize()
            .padding(32.dp),
    ) {
        Text(text = "Nothing to check out", style = MaterialTheme.typography.headlineSmall)
        Spacer(Modifier.height(8.dp))
        Text(
            text = "Your bag is empty.",
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(24.dp))
        OutlinedButton(onClick = onBack) { Text(text = "Back") }
    }
}
