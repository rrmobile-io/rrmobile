package io.rrmobile.demo.kmp.shop.checkout

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.alexzhirkevich.compottie.ExperimentalCompottieApi
import io.github.alexzhirkevich.compottie.LottieCompositionSpec
import io.github.alexzhirkevich.compottie.animateLottieCompositionAsState
import io.github.alexzhirkevich.compottie.dynamic.rememberLottieDynamicProperties
import io.github.alexzhirkevich.compottie.rememberLottieComposition
import io.github.alexzhirkevich.compottie.rememberLottiePainter
import io.rrmobile.demo.kmp.resources.Res
import io.rrmobile.demo.kmp.shop.LocalShopState
import io.rrmobile.demo.kmp.shop.data.Order
import io.rrmobile.demo.kmp.shop.data.ShopAccount
import io.rrmobile.demo.kmp.shop.data.formatPrice

/**
 * The last part of SHP-09. A Lottie animation (PLC-07) draws a check mark once; a recorder must
 * show it as a placeholder. The animation file was made for this app (files/order_confirmed.json)
 * and is recoloured from the theme at run time. Compottie plays it, the same way on every target.
 */
// Compottie marks changing a file's colors as experimental.
@OptIn(ExperimentalCompottieApi::class)
@Composable
fun OrderConfirmation(order: Order, onContinueShopping: () -> Unit, onViewOrders: () -> Unit) {
    val composition by rememberLottieComposition {
        LottieCompositionSpec.JsonString(Res.readBytes("files/order_confirmed.json").decodeToString())
    }
    val progress by animateLottieCompositionAsState(composition = composition, iterations = 1)
    val accent = MaterialTheme.colorScheme.primary
    val onAccent = MaterialTheme.colorScheme.onPrimary
    val dynamicProperties = rememberLottieDynamicProperties(accent, onAccent) {
        shapeLayer("circle") { fill("**") { color { accent } } }
        shapeLayer("ring") { stroke("**") { color { accent } } }
        shapeLayer("check") { stroke("**") { color { onAccent } } }
    }
    val customer = ShopAccount.customer
    val signedIn = LocalShopState.current.signedIn

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(32.dp)
            .testTag("SHP-09-confirmation"),
    ) {
        Image(
            painter = rememberLottiePainter(
                composition = composition,
                progress = { progress },
                dynamicProperties = dynamicProperties,
            ),
            contentDescription = null,
            modifier = Modifier
                .size(180.dp)
                .testTag("SHP-09-animation"),
        )
        Spacer(Modifier.height(16.dp))
        Text(text = if (signedIn) "Thank you, ${customer.firstName}" else "Thank you", style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
        Spacer(Modifier.height(8.dp))
        Text(
            text = "Order ${order.number} is confirmed: ${order.itemCount} items, ${formatPrice(order.total)}.",
            style = MaterialTheme.typography.bodyLarge,
            textAlign = TextAlign.Center,
            modifier = Modifier.testTag("SHP-09-order-number"),
        )
        Spacer(Modifier.height(4.dp))
        // Plain text holding an email address: a case for pattern masking (INP-10).
        Text(
            text = if (signedIn) "A receipt is on its way to ${customer.email}." else "Keep the order number to track it.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(32.dp))
        Button(
            onClick = onContinueShopping,
            modifier = Modifier
                .fillMaxWidth()
                .height(52.dp)
                .testTag("SHP-09-continue-shopping"),
        ) { Text(text = "Continue shopping") }
        // A guest has no account to keep orders in.
        if (signedIn) {
            Spacer(Modifier.height(8.dp))
            OutlinedButton(
                onClick = onViewOrders,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .testTag("SHP-09-view-orders"),
            ) { Text(text = "See your orders") }
        }
    }
}
