package com.example.rrmobile.compose.catalog.input

import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicSecureTextField
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.InputTransformation
import androidx.compose.foundation.text.input.TextFieldDecorator
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.TextObfuscationMode
import androidx.compose.foundation.text.input.insert
import androidx.compose.foundation.text.input.maxLengthTrim
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.text.input.then
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedSecureTextField
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SecureTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldLabelPosition
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.OffsetMapping
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.TransformedText
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage

/**
 * Catalog section INP: every way Compose takes typed text. Rows INP-01 to INP-14.
 * Every value on this screen is fake. Search bars and dropdown fields are in SearchAndDropdowns.kt.
 */
@Composable
fun TextInputSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    SectionPage(title = "Text input", tag = "INP", onBack = onBack, onOpenSettings = onOpenSettings) {
        Element(id = "INP-01", title = "TextField") { FieldVariants(outlined = false, tagPrefix = "INP-01") }
        HorizontalDivider()
        Element(id = "INP-02", title = "OutlinedTextField") { FieldVariants(outlined = true, tagPrefix = "INP-02") }
        HorizontalDivider()
        StateBasedFields()
        HorizontalDivider()
        SecureFields()
        HorizontalDivider()
        BasicFields()
        HorizontalDivider()
        KeyboardTypes()
        HorizontalDivider()
        MultiLine()
        HorizontalDivider()
        VisualTransformations()
        HorizontalDivider()
        AutofillTypes()
        HorizontalDivider()
        KeywordCases()
        HorizontalDivider()
        CursorAndSelection()
        HorizontalDivider()
        CollapsedSearchBars()
        HorizontalDivider()
        ExpandedSearchBars()
        HorizontalDivider()
        ExposedDropdowns()
    }
}

/** One value-based field, filled or outlined, with the same slots either way. */
@Composable
private fun DemoField(
    outlined: Boolean,
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    tag: String,
    placeholder: String? = null,
    leadingIcon: (@Composable () -> Unit)? = null,
    trailingIcon: (@Composable () -> Unit)? = null,
    prefix: String? = null,
    suffix: String? = null,
    supportingText: String? = null,
    isError: Boolean = false,
    enabled: Boolean = true,
    readOnly: Boolean = false,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
) {
    val modifier = Modifier
        .fillMaxWidth()
        .testTag(tag)
    val labelSlot: @Composable () -> Unit = { Text(text = label) }
    val placeholderSlot: (@Composable () -> Unit)? = placeholder?.let { { Text(text = it) } }
    val prefixSlot: (@Composable () -> Unit)? = prefix?.let { { Text(text = it) } }
    val suffixSlot: (@Composable () -> Unit)? = suffix?.let { { Text(text = it) } }
    val supportingSlot: (@Composable () -> Unit)? = supportingText?.let { { Text(text = it) } }
    if (outlined) {
        OutlinedTextField(
            value = value,
            onValueChange = onValueChange,
            modifier = modifier,
            enabled = enabled,
            readOnly = readOnly,
            label = labelSlot,
            placeholder = placeholderSlot,
            leadingIcon = leadingIcon,
            trailingIcon = trailingIcon,
            prefix = prefixSlot,
            suffix = suffixSlot,
            supportingText = supportingSlot,
            isError = isError,
            keyboardOptions = keyboardOptions,
            singleLine = true,
        )
    } else {
        TextField(
            value = value,
            onValueChange = onValueChange,
            modifier = modifier,
            enabled = enabled,
            readOnly = readOnly,
            label = labelSlot,
            placeholder = placeholderSlot,
            leadingIcon = leadingIcon,
            trailingIcon = trailingIcon,
            prefix = prefixSlot,
            suffix = suffixSlot,
            supportingText = supportingSlot,
            isError = isError,
            keyboardOptions = keyboardOptions,
            singleLine = true,
        )
    }
}

/** INP-01 and INP-02 show the same set of decorations and states. */
@Composable
private fun FieldVariants(outlined: Boolean, tagPrefix: String) {
    var name by rememberSaveable { mutableStateOf("") }
    Caption(text = "Label and placeholder")
    DemoField(
        outlined = outlined,
        value = name,
        onValueChange = { name = it },
        label = "Full name",
        placeholder = "Robin Ashby",
        tag = "$tagPrefix-label",
    )

    var query by rememberSaveable { mutableStateOf("linen") }
    Caption(text = "Leading and trailing icon")
    DemoField(
        outlined = outlined,
        value = query,
        onValueChange = { query = it },
        label = "Find a product",
        leadingIcon = { Icon(painter = painterResource(R.drawable.ic_search), contentDescription = null) },
        trailingIcon = {
            if (query.isNotEmpty()) {
                IconButton(onClick = { query = "" }) {
                    Icon(painter = painterResource(R.drawable.ic_close), contentDescription = "Clear")
                }
            }
        },
        tag = "$tagPrefix-icons",
    )

    var amount by rememberSaveable { mutableStateOf("25") }
    Caption(text = "Prefix and suffix")
    DemoField(
        outlined = outlined,
        value = amount,
        onValueChange = { typed -> amount = typed.filter(Char::isDigit).take(4) },
        label = "Gift card amount",
        prefix = "$",
        suffix = ".00",
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
        tag = "$tagPrefix-prefix",
    )

    var email by rememberSaveable { mutableStateOf("") }
    Caption(text = "Supporting text")
    DemoField(
        outlined = outlined,
        value = email,
        onValueChange = { email = it },
        label = "Email",
        supportingText = "Used for your receipt only.",
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
        tag = "$tagPrefix-supporting",
    )

    var code by rememberSaveable { mutableStateOf("AB12") }
    val codeIsShort = code.length < 6
    Caption(text = "Error")
    DemoField(
        outlined = outlined,
        value = code,
        onValueChange = { code = it.take(6) },
        label = "Order code",
        supportingText = if (codeIsShort) "Enter all 6 characters" else "Looks right",
        isError = codeIsShort,
        trailingIcon = if (codeIsShort) {
            { Icon(painter = painterResource(R.drawable.ic_error), contentDescription = "Error") }
        } else {
            null
        },
        tag = "$tagPrefix-error",
    )

    Caption(text = "Disabled")
    DemoField(
        outlined = outlined,
        value = "Standard delivery",
        onValueChange = {},
        label = "Delivery",
        enabled = false,
        tag = "$tagPrefix-disabled",
    )

    Caption(text = "Read-only")
    DemoField(
        outlined = outlined,
        value = "RR-10482",
        onValueChange = {},
        label = "Order number",
        readOnly = true,
        tag = "$tagPrefix-readonly",
    )
}

@Composable
private fun StateBasedFields() {
    Element(
        id = "INP-03",
        title = "State-based TextField",
        note = "The field holds a TextFieldState. An input transformation limits what is stored, " +
            "and an output transformation changes only what is shown.",
    ) {
        val phone = rememberTextFieldState(initialText = "5550142")
        Caption(text = "Digits only, at most 10; shown as a phone number")
        TextField(
            state = phone,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-03-phone"),
            label = { Text(text = "Phone number") },
            lineLimits = TextFieldLineLimits.SingleLine,
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
            inputTransformation = InputTransformation.maxLengthTrim(10).then {
                if (!asCharSequence().all(Char::isDigit)) revertAllChanges()
            },
            outputTransformation = {
                if (length > 0) insert(0, "(")
                if (length > 4) insert(4, ") ")
                if (length > 9) insert(9, "-")
            },
        )
        Caption(text = "Stored text: “${phone.text}”")

        val city = rememberTextFieldState()
        Caption(text = "Label above the field")
        OutlinedTextField(
            state = city,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-03-above"),
            labelPosition = TextFieldLabelPosition.Above(),
            label = { Text(text = "City") },
            placeholder = { Text(text = "Brightwater") },
            lineLimits = TextFieldLineLimits.SingleLine,
        )
    }
}

@Composable
private fun SecureFields() {
    Element(
        id = "INP-04",
        title = "SecureTextField, OutlinedSecureTextField",
        note = "Fake passwords. A recorder must mask these fields even when masking is turned off around them.",
    ) {
        val hidden = rememberTextFieldState(initialText = "demo-pass-1")
        Caption(text = "Hidden")
        SecureTextField(
            state = hidden,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-04-hidden"),
            label = { Text(text = "Password") },
            textObfuscationMode = TextObfuscationMode.Hidden,
        )

        val reveal = rememberTextFieldState()
        Caption(text = "Reveal last typed character")
        OutlinedSecureTextField(
            state = reveal,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-04-reveal"),
            label = { Text(text = "New password") },
            textObfuscationMode = TextObfuscationMode.RevealLastTyped,
        )

        val toggled = rememberTextFieldState(initialText = "demo-pass-2")
        var visible by rememberSaveable { mutableStateOf(false) }
        Caption(text = "With a show and hide button")
        OutlinedSecureTextField(
            state = toggled,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-04-toggle"),
            label = { Text(text = "Password") },
            textObfuscationMode = if (visible) TextObfuscationMode.Visible else TextObfuscationMode.Hidden,
            trailingIcon = {
                IconButton(onClick = { visible = !visible }) {
                    Icon(
                        painter = painterResource(if (visible) R.drawable.ic_visibility_off else R.drawable.ic_visibility),
                        contentDescription = if (visible) "Hide password" else "Show password",
                    )
                }
            },
        )
    }
}

@Suppress("DEPRECATION") // The value-based BasicTextField is deprecated; it is shown on purpose (decision 2).
@Composable
private fun BasicFields() {
    Element(
        id = "INP-05",
        title = "BasicTextField, BasicSecureTextField",
        note = "Fields with no Material wrapper. The border, icon and hint are drawn by the app.",
    ) {
        val ink = MaterialTheme.colorScheme.onSurface
        val hintColor = MaterialTheme.colorScheme.onSurfaceVariant
        val textStyle = MaterialTheme.typography.bodyLarge.copy(color = ink)
        val cursor = SolidColor(MaterialTheme.colorScheme.tertiary)
        val frame = Modifier
            .fillMaxWidth()
            .border(width = 2.dp, color = MaterialTheme.colorScheme.tertiary, shape = RoundedCornerShape(percent = 50))
            .padding(horizontal = 20.dp, vertical = 14.dp)

        val gift = rememberTextFieldState()
        Caption(text = "BasicTextField with a decorator")
        BasicTextField(
            state = gift,
            modifier = Modifier.testTag("INP-05-basic"),
            textStyle = textStyle,
            cursorBrush = cursor,
            lineLimits = TextFieldLineLimits.SingleLine,
            decorator = TextFieldDecorator { innerTextField ->
                Row(modifier = frame, verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        painter = painterResource(R.drawable.ic_local_offer),
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.tertiary,
                    )
                    Spacer(Modifier.width(12.dp))
                    Box(modifier = Modifier.weight(1f)) {
                        if (gift.text.isEmpty()) Text(text = "Gift message", style = textStyle, color = hintColor)
                        innerTextField()
                    }
                }
            },
        )

        val pin = rememberTextFieldState(initialText = "0000")
        Caption(text = "BasicSecureTextField")
        BasicSecureTextField(
            state = pin,
            modifier = Modifier.testTag("INP-05-secure"),
            textStyle = textStyle,
            cursorBrush = cursor,
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
            textObfuscationMode = TextObfuscationMode.Hidden,
            decorator = TextFieldDecorator { innerTextField ->
                Row(modifier = frame, verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        painter = painterResource(R.drawable.ic_lock),
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.tertiary,
                    )
                    Spacer(Modifier.width(12.dp))
                    Box(modifier = Modifier.weight(1f)) { innerTextField() }
                }
            },
        )

        var legacy by rememberSaveable { mutableStateOf("") }
        Caption(text = "BasicTextField with a value and a decoration box (deprecated)")
        BasicTextField(
            value = legacy,
            onValueChange = { legacy = it },
            modifier = Modifier.testTag("INP-05-legacy"),
            textStyle = textStyle,
            cursorBrush = cursor,
            singleLine = true,
            decorationBox = { innerTextField ->
                Box(modifier = frame) {
                    if (legacy.isEmpty()) Text(text = "Notes for the courier", style = textStyle, color = hintColor)
                    innerTextField()
                }
            },
        )
    }
}

private data class KeyboardCase(val name: String, val type: KeyboardType, val action: ImeAction, val actionName: String)

private val KeyboardCases = listOf(
    KeyboardCase("Text", KeyboardType.Text, ImeAction.Next, "Next"),
    KeyboardCase("Number", KeyboardType.Number, ImeAction.Next, "Next"),
    KeyboardCase("Decimal", KeyboardType.Decimal, ImeAction.Next, "Next"),
    KeyboardCase("Phone", KeyboardType.Phone, ImeAction.Next, "Next"),
    KeyboardCase("Email", KeyboardType.Email, ImeAction.Next, "Next"),
    KeyboardCase("URI", KeyboardType.Uri, ImeAction.Go, "Go"),
    KeyboardCase("Password", KeyboardType.Password, ImeAction.Send, "Send"),
    KeyboardCase("Number password", KeyboardType.NumberPassword, ImeAction.Search, "Search"),
    KeyboardCase("ASCII", KeyboardType.Ascii, ImeAction.Done, "Done"),
)

@Composable
private fun KeyboardTypes() {
    Element(
        id = "INP-06",
        title = "Keyboard types and actions",
        note = "Each field asks for a different keyboard and a different action key. " +
            "The two password types are plain fields here: only the keyboard type says they are sensitive.",
    ) {
        var lastAction by rememberSaveable { mutableStateOf("None yet") }
        KeyboardCases.forEach { case ->
            OutlinedTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp)
                    .testTag("INP-06-${case.name.lowercase().replace(' ', '-')}"),
                label = { Text(text = "${case.name} · ${case.actionName}") },
                lineLimits = TextFieldLineLimits.SingleLine,
                keyboardOptions = KeyboardOptions(keyboardType = case.type, imeAction = case.action),
                onKeyboardAction = { performDefaultAction ->
                    lastAction = "${case.actionName} on the ${case.name} field"
                    performDefaultAction()
                },
            )
        }
        Caption(text = "Last action key pressed: $lastAction")
    }
}

private const val NoteLimit = 200

@Composable
private fun MultiLine() {
    Element(
        id = "INP-07",
        title = "Multi-line input",
        note = "The field starts two lines tall and grows to six while you type.",
    ) {
        var note by rememberSaveable { mutableStateOf("") }
        OutlinedTextField(
            value = note,
            onValueChange = { typed -> note = typed.take(NoteLimit) },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-07-note"),
            label = { Text(text = "Delivery note") },
            placeholder = { Text(text = "Leave it with the neighbour at number 29") },
            supportingText = {
                Text(
                    text = "${note.length} / $NoteLimit",
                    modifier = Modifier.fillMaxWidth(),
                    textAlign = TextAlign.End,
                )
            },
            minLines = 2,
            maxLines = 6,
        )
    }
}

/** Shows 16 digits as four groups of four. The stored value has no spaces. */
@Suppress("DEPRECATION") // VisualTransformation is deprecated; INP-08 shows it on purpose (decision 2).
private object CardGrouping : VisualTransformation {
    override fun filter(text: AnnotatedString): TransformedText {
        val raw = text.text
        val grouped = raw.chunked(4).joinToString(separator = " ")
        val mapping = object : OffsetMapping {
            override fun originalToTransformed(offset: Int): Int =
                (offset + (offset - 1).coerceAtLeast(0) / 4).coerceAtMost(grouped.length)

            override fun transformedToOriginal(offset: Int): Int =
                (offset - offset / 5).coerceIn(0, raw.length)
        }
        return TransformedText(AnnotatedString(grouped), mapping)
    }
}

@Suppress("DEPRECATION") // See CardGrouping.
@Composable
private fun VisualTransformations() {
    Element(
        id = "INP-08",
        title = "VisualTransformation (deprecated)",
        note = "The older way to show text differently from what is stored; many apps still use it. " +
            "A recorder must never record the stored value.",
    ) {
        var password by rememberSaveable { mutableStateOf("demo-pass-3") }
        Caption(text = "Password dots")
        TextField(
            value = password,
            onValueChange = { password = it },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-08-password"),
            label = { Text(text = "Password") },
            visualTransformation = PasswordVisualTransformation(),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
            singleLine = true,
        )

        var card by rememberSaveable { mutableStateOf("4242424242424242") }
        Caption(text = "Card number grouping")
        TextField(
            value = card,
            onValueChange = { typed -> card = typed.filter(Char::isDigit).take(16) },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("INP-08-card"),
            label = { Text(text = "Card number") },
            visualTransformation = CardGrouping,
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
            singleLine = true,
        )
        Caption(text = "Stored value has ${card.length} digits and no spaces")
    }
}

@Composable
private fun AutofillTypes() {
    Element(
        id = "INP-09",
        title = "Autofill content types",
        note = "Each field says what it holds, so a password manager can fill it. " +
            "A recorder can use the same hint to decide what to mask.",
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .semantics { contentType = ContentType.Username }
                    .testTag("INP-09-username"),
                label = { Text(text = "Username") },
                lineLimits = TextFieldLineLimits.SingleLine,
            )
            OutlinedSecureTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .semantics { contentType = ContentType.Password }
                    .testTag("INP-09-password"),
                label = { Text(text = "Current password") },
            )
            OutlinedSecureTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .semantics { contentType = ContentType.NewPassword }
                    .testTag("INP-09-new-password"),
                label = { Text(text = "New password") },
            )
            OutlinedTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .semantics { contentType = ContentType.CreditCardNumber }
                    .testTag("INP-09-card"),
                label = { Text(text = "Card number") },
                lineLimits = TextFieldLineLimits.SingleLine,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
            )
            OutlinedTextField(
                state = rememberTextFieldState(),
                modifier = Modifier
                    .fillMaxWidth()
                    .semantics { contentType = ContentType.PostalAddress }
                    .testTag("INP-09-address"),
                label = { Text(text = "Postal address") },
                lineLimits = TextFieldLineLimits.MultiLine(minHeightInLines = 2, maxHeightInLines = 4),
            )
        }
    }
}

private val KeywordValues = listOf(
    "Password" to "demo-pass-4",
    "Card number" to "4242 4242 4242 4242",
    "CVV" to "123",
    "SSN" to "000-12-3456",
)

@Composable
private fun KeywordCases() {
    Element(
        id = "INP-10",
        title = "Keyword masking cases",
        note = "Nothing here is a secure field. Only the words “password”, “card number”, " +
            "“CVV” and “SSN” say the values are sensitive. All values are fake.",
    ) {
        Caption(text = "Plain fields with a keyword in the label")
        KeywordValues.forEach { (keyword, value) ->
            var text by rememberSaveable { mutableStateOf(value) }
            OutlinedTextField(
                value = text,
                onValueChange = { text = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp)
                    .testTag("INP-10-field-${keyword.lowercase().replace(' ', '-')}"),
                label = { Text(text = keyword) },
                singleLine = true,
            )
        }

        Caption(text = "One text node holding the keyword and the value")
        KeywordValues.forEach { (keyword, value) ->
            Text(
                text = "$keyword: $value",
                modifier = Modifier.testTag("INP-10-text-${keyword.lowercase().replace(' ', '-')}"),
            )
        }

        Caption(text = "The keyword and the value in two text nodes")
        KeywordValues.forEach { (keyword, value) ->
            Row(modifier = Modifier.padding(vertical = 2.dp)) {
                Text(
                    text = keyword,
                    modifier = Modifier.width(120.dp),
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Text(
                    text = value,
                    modifier = Modifier.testTag("INP-10-value-${keyword.lowercase().replace(' ', '-')}"),
                )
            }
        }
    }
}

@Composable
private fun CursorAndSelection() {
    Element(
        id = "INP-11",
        title = "Cursor and selection in a field",
        note = "The cursor, the selection handles and the copy and paste toolbar. " +
            "The handles and the toolbar are drawn in their own windows.",
    ) {
        val state = rememberTextFieldState(initialText = "Select part of this text")
        val focusRequester = remember { FocusRequester() }
        val focusManager = LocalFocusManager.current
        var focused by remember { mutableStateOf(false) }

        OutlinedTextField(
            state = state,
            modifier = Modifier
                .fillMaxWidth()
                .focusRequester(focusRequester)
                .onFocusChanged { focused = it.isFocused }
                .testTag("INP-11-field"),
            label = { Text(text = "Selectable text") },
            lineLimits = TextFieldLineLimits.SingleLine,
        )
        Spacer(Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Button(
                onClick = {
                    focusRequester.requestFocus()
                    state.edit { selection = TextRange(0, length) }
                },
                modifier = Modifier.testTag("INP-11-select-all"),
            ) { Text(text = "Focus and select all") }
            OutlinedButton(
                onClick = { focusManager.clearFocus() },
                modifier = Modifier.testTag("INP-11-clear-focus"),
            ) { Text(text = "Clear focus") }
        }
        val selection = state.selection
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(8.dp)
                    .border(
                        width = 4.dp,
                        color = if (focused) MaterialTheme.colorScheme.tertiary else MaterialTheme.colorScheme.outline,
                        shape = CircleShape,
                    ),
            )
            Spacer(Modifier.width(8.dp))
            Caption(
                text = (if (focused) "Focused" else "Not focused") +
                    if (selection.collapsed) " · cursor at ${selection.start}" else " · selected ${selection.min} to ${selection.max}",
            )
        }
    }
}
