package com.example.rrmobile.compose.shop.bag

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.shop.ShopState
import com.example.rrmobile.compose.shop.data.DeliveryOption
import com.example.rrmobile.compose.shop.data.ShopAccount
import com.example.rrmobile.compose.shop.data.formatPrice

/** The money in the bag, in cents. */
@Immutable
data class Totals(val subtotal: Int, val discount: Int, val delivery: Int) {
    val total: Int get() = subtotal - discount + delivery
}

/** Works out the totals for a delivery option. Standard delivery is free from a set amount. */
fun ShopState.totals(option: DeliveryOption = DeliveryOption.Standard): Totals {
    val subtotal = subtotal
    val discount = promoCode?.discount?.invoke(subtotal) ?: 0
    val delivery = when (option) {
        DeliveryOption.Standard -> if (subtotal - discount >= ShopAccount.FREE_DELIVERY_FROM) 0 else ShopAccount.STANDARD_FEE
        DeliveryOption.Express -> option.price
        DeliveryOption.PickUp -> 0
    }
    return Totals(subtotal, discount, delivery)
}

/** Subtotal, discount, delivery and total. The discount row slides in and out (ANI-01). */
@Composable
fun TotalsTable(totals: Totals, discountLabel: String?, tag: String, modifier: Modifier = Modifier) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = modifier.testTag(tag)) {
        TotalsRow(label = "Subtotal", value = formatPrice(totals.subtotal))
        AnimatedVisibility(
            visible = totals.discount > 0,
            enter = expandVertically() + fadeIn(),
            exit = shrinkVertically() + fadeOut(),
        ) {
            TotalsRow(
                label = "Discount" + (discountLabel?.let { " ($it)" } ?: ""),
                value = "−" + formatPrice(totals.discount),
                color = MaterialTheme.colorScheme.tertiary,
                modifier = Modifier.testTag("$tag-discount"),
            )
        }
        TotalsRow(label = "Delivery", value = if (totals.delivery == 0) "Free" else formatPrice(totals.delivery))
        HorizontalDivider()
        TotalsRow(
            label = "Total",
            value = formatPrice(totals.total),
            style = MaterialTheme.typography.titleLarge,
            modifier = Modifier.testTag("$tag-total"),
        )
    }
}

@Composable
private fun TotalsRow(
    label: String,
    value: String,
    modifier: Modifier = Modifier,
    style: TextStyle = MaterialTheme.typography.bodyLarge,
    color: Color = Color.Unspecified,
) {
    Row(modifier = modifier) {
        Text(text = label, style = style, color = color, modifier = Modifier.weight(1f))
        Text(text = value, style = style, color = color)
    }
}
