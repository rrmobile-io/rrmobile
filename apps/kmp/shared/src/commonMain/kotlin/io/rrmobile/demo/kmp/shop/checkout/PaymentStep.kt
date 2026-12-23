package io.rrmobile.demo.kmp.shop.checkout

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.InputTransformation
import androidx.compose.foundation.text.input.OutputTransformation
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.insert
import androidx.compose.foundation.text.input.maxLengthTrim
import androidx.compose.foundation.text.input.setTextAndPlaceCursorAtEnd
import androidx.compose.foundation.text.input.then
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedSecureTextField
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.OffsetMapping
import androidx.compose.ui.text.input.TransformedText
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.shop.data.ShopAccount

/** The card form's values. The card number is a plain string; expiry and CVV are field states. */
class CardForm(
    val number: String,
    val expiry: TextFieldState,
    val cvv: TextFieldState,
    val name: String,
    val save: Boolean,
) {
    val last4: String get() = number.takeLast(4)

    /** "12/34" from the stored "1234". */
    val expiryText: String get() = expiry.text.toString().let { if (it.length > 2) it.take(2) + "/" + it.drop(2) else it }

    val isComplete: Boolean
        get() = number.length == 16 && expiry.text.length == 4 && cvv.text.length >= 3 && name.isNotBlank()
}

/** Digits only, at most [max] of them. */
private fun digits(max: Int) = InputTransformation.maxLengthTrim(max).then {
    if (asCharSequence().any { !it.isDigit() }) revertAllChanges()
}

/** INP-03: the expiry is stored as "1234" and shown as "12/34". */
private val ExpirySlash = OutputTransformation {
    if (length > 2) insert(2, "/")
}

/**
 * INP-08: groups the card number in fours while the field stores digits only. The value-based
 * field and VisualTransformation are deprecated in Compose 1.13 and kept on purpose
 * (decision 2), because apps in the wild still use them. A recorder must never record the raw value.
 */
@Suppress("DEPRECATION")
private object CardNumberGrouping : VisualTransformation {
    override fun filter(text: AnnotatedString): TransformedText {
        val raw = text.text
        val grouped = raw.chunked(4).joinToString(" ")
        val mapping = object : OffsetMapping {
            override fun originalToTransformed(offset: Int): Int =
                (offset + (offset - 1).coerceAtLeast(0) / 4).coerceAtMost(grouped.length)

            override fun transformedToOriginal(offset: Int): Int = (offset - offset / 5).coerceIn(0, raw.length)
        }
        return TransformedText(AnnotatedString(grouped), mapping)
    }
}

/**
 * The payment step of SHP-09: a card preview on top, the number below it, expiry and CVV side by
 * side, each half the width, then the name and a switch. apps/android lays this out with
 * ConstraintLayout (LAY-15), an Android library; here the same picture is made of a column and
 * rows, so it is one layout on every target. Every field carries an autofill content type
 * (INP-09), and the card preview shows the number as plain text under a "Card number" label
 * (INP-10): the main masking test.
 */
@Suppress("DEPRECATION")
@Composable
fun PaymentStep(
    form: CardForm,
    showErrors: Boolean,
    onNumberChange: (String) -> Unit,
    onNameChange: (String) -> Unit,
    onSaveChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier = modifier.fillMaxWidth().testTag("SHP-09-payment")) {
        CardPreview(form = form, modifier = Modifier.fillMaxWidth())
        Spacer(Modifier.height(12.dp))
        FilledTonalButton(
            onClick = {
                onNumberChange(ShopAccount.TEST_CARD_NUMBER)
                form.expiry.setTextAndPlaceCursorAtEnd(ShopAccount.TEST_CARD_EXPIRY)
                form.cvv.setTextAndPlaceCursorAtEnd(ShopAccount.TEST_CARD_CVV)
                onNameChange(ShopAccount.customer.fullName)
            },
            modifier = Modifier.align(Alignment.End).testTag("SHP-09-test-card"),
        ) { Text(text = "Use the test card") }

        Spacer(Modifier.height(8.dp))
        OutlinedTextField(
            value = form.number,
            onValueChange = { onNumberChange(it.filter(Char::isDigit).take(16)) },
            label = { Text(text = "Card number") },
            leadingIcon = { Icon(painter = painterResource(Res.drawable.ic_credit_card), contentDescription = null) },
            visualTransformation = CardNumberGrouping,
            singleLine = true,
            isError = showErrors && form.number.length != 16,
            supportingText = if (showErrors && form.number.length != 16) {
                { Text(text = "Enter all 16 digits.") }
            } else {
                null
            },
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = ImeAction.Next),
            modifier = Modifier
                .fillMaxWidth()
                .testTag("SHP-09-card-number")
                .semantics { contentType = ContentType.CreditCardNumber },
        )

        Spacer(Modifier.height(8.dp))
        // Two halves with 12 dp between them, both starting at the same top.
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.Top) {
            OutlinedTextField(
                state = form.expiry,
                label = { Text(text = "Expiry (MM/YY)") },
                inputTransformation = digits(4),
                outputTransformation = ExpirySlash,
                lineLimits = TextFieldLineLimits.SingleLine,
                isError = showErrors && form.expiry.text.length != 4,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = ImeAction.Next),
                modifier = Modifier
                    .weight(1f)
                    .testTag("SHP-09-card-expiry")
                    .semantics { contentType = ContentType.CreditCardExpirationDate },
            )
            OutlinedSecureTextField(
                state = form.cvv,
                label = { Text(text = "CVV") },
                inputTransformation = digits(4),
                isError = showErrors && form.cvv.text.length < 3,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword, imeAction = ImeAction.Next),
                modifier = Modifier
                    .weight(1f)
                    .testTag("SHP-09-card-cvv")
                    .semantics { contentType = ContentType.CreditCardSecurityCode },
            )
        }

        Spacer(Modifier.height(8.dp))
        OutlinedTextField(
            value = form.name,
            onValueChange = onNameChange,
            label = { Text(text = "Name on card") },
            singleLine = true,
            isError = showErrors && form.name.isBlank(),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Text, imeAction = ImeAction.Done),
            modifier = Modifier
                .fillMaxWidth()
                .testTag("SHP-09-card-name")
                .semantics { contentType = ContentType.PersonFullName },
        )

        Spacer(Modifier.height(12.dp))
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
            Text(text = "Save this card for next time", style = MaterialTheme.typography.bodyLarge, modifier = Modifier.weight(1f))
            Switch(checked = form.save, onCheckedChange = onSaveChange, modifier = Modifier.testTag("SHP-09-card-save"))
        }

        Spacer(Modifier.height(12.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                painter = painterResource(Res.drawable.ic_lock),
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.size(16.dp),
            )
            Spacer(Modifier.width(6.dp))
            Text(
                text = "Demo only: no card is charged and nothing is sent.",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

/** A drawn card that fills in as the user types. Its text is plain text, not input. */
@Composable
private fun CardPreview(form: CardForm, modifier: Modifier = Modifier) {
    val number = form.number.padEnd(16, '•').chunked(4).joinToString(" ")
    Column(
        modifier = modifier
            .aspectRatio(1.586f)
            .clip(MaterialTheme.shapes.large)
            .background(Brush.linearGradient(listOf(Color(0xFF26323F), Color(0xFF4A5F73), Color(0xFF7D6A55))))
            .padding(20.dp)
            .testTag("SHP-09-card-preview"),
    ) {
        Row {
            Text(text = "Shop card", style = MaterialTheme.typography.titleMedium, color = Color.White, modifier = Modifier.weight(1f))
            Icon(painter = painterResource(Res.drawable.ic_credit_card), contentDescription = null, tint = Color.White)
        }
        Spacer(Modifier.weight(1f))
        Text(text = "Card number", style = MaterialTheme.typography.labelSmall, color = Color.White.copy(alpha = 0.7f))
        Text(
            text = number,
            style = MaterialTheme.typography.titleLarge.copy(fontFamily = FontFamily.Monospace),
            color = Color.White,
            modifier = Modifier.testTag("SHP-09-card-preview-number"),
        )
        Spacer(Modifier.height(12.dp))
        Row {
            Column(modifier = Modifier.weight(1f)) {
                Text(text = "Cardholder", style = MaterialTheme.typography.labelSmall, color = Color.White.copy(alpha = 0.7f))
                Text(
                    text = form.name.ifBlank { "Your name" }.uppercase(),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Color.White,
                    maxLines = 1,
                )
            }
            Column {
                Text(text = "Expires", style = MaterialTheme.typography.labelSmall, color = Color.White.copy(alpha = 0.7f))
                Text(text = form.expiryText.ifBlank { "MM/YY" }, style = MaterialTheme.typography.bodyMedium, color = Color.White)
            }
        }
    }
}
