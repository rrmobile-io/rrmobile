package io.rrmobile.demo.kmp.shop.signup

import io.rrmobile.demo.kmp.resources.*
import io.rrmobile.demo.kmp.platform.calendarDay
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.PressInteraction
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.triStateToggleable
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.TextObfuscationMode
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedSecureTextField
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TriStateCheckbox
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.ui.components.AppTopBar
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private const val NOTES_LIMIT = 160

/**
 * SHP-02: sign-up.
 *
 * A demo screen: nothing is sent anywhere. It exercises the outlined text field (INP-02), the
 * secure text field in both obfuscation modes (INP-04), keyboard types (INP-06), an auto-growing
 * field with a counter (INP-07), the date picker dialog (OVL-08), checkboxes in every state
 * (SEL-01) and progress bars (PRG-01).
 */
@Composable
fun SignUpScreen(
    onBack: () -> Unit,
    onSignedUp: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    var name by rememberSaveable { mutableStateOf("") }
    var email by rememberSaveable { mutableStateOf("") }
    val password = rememberTextFieldState()
    val confirm = rememberTextFieldState()
    var showPassword by rememberSaveable { mutableStateOf(false) }
    var birthDateMillis by rememberSaveable { mutableStateOf<Long?>(null) }
    var showDatePicker by rememberSaveable { mutableStateOf(false) }
    var notes by rememberSaveable { mutableStateOf("") }
    var acceptTerms by rememberSaveable { mutableStateOf(false) }
    var news by rememberSaveable { mutableStateOf(false) }
    var showErrors by rememberSaveable { mutableStateOf(false) }
    var loading by remember { mutableStateOf(false) }

    val scope = rememberCoroutineScope()
    val focusManager = LocalFocusManager.current

    val nameError = if (name.isBlank()) "Enter your name" else null
    val emailError = if (email.contains("@")) null else "Enter a valid email address"
    val passwordError = if (password.text.length >= 8) null else "Use at least 8 characters"
    val confirmError = if (confirm.text.toString() == password.text.toString()) null else "The passwords do not match"
    val birthDateError = if (birthDateMillis == null) "Choose your date of birth" else null
    val termsError = if (acceptTerms) null else "Accept the terms to continue"
    val valid = listOf(nameError, emailError, passwordError, confirmError, birthDateError, termsError).all { it == null }

    val submit: () -> Unit = {
        focusManager.clearFocus()
        showErrors = true
        if (valid) {
            loading = true
            scope.launch {
                delay(1200)
                loading = false
                onSignedUp()
            }
        }
    }

    Scaffold(
        topBar = {
            Column {
                AppTopBar(title = "", onOpenSettings = onOpenSettings, onBack = onBack)
                // PRG-01, indeterminate: shown while the account is being "created".
                if (loading) {
                    LinearProgressIndicator(
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("SHP-02-progress"),
                    )
                }
            }
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .consumeWindowInsets(padding)
                .imePadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .testTag("SHP-02"),
        ) {
            Text(text = "Create your\naccount.", style = MaterialTheme.typography.displaySmall)
            Spacer(Modifier.height(8.dp))
            Text(
                text = "Save your sizes, track orders and get early access to new drops.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Spacer(Modifier.height(24.dp))

            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text(text = "Full name") },
                singleLine = true,
                isError = showErrors && nameError != null,
                supportingText = errorText(showErrors, nameError),
                keyboardOptions = KeyboardOptions(
                    capitalization = KeyboardCapitalization.Words,
                    keyboardType = KeyboardType.Text,
                    imeAction = ImeAction.Next,
                ),
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SHP-02-name")
                    .semantics { contentType = ContentType.PersonFullName },
            )
            Spacer(Modifier.height(8.dp))
            OutlinedTextField(
                value = email,
                onValueChange = { email = it },
                label = { Text(text = "Email") },
                placeholder = { Text(text = "you@example.com") },
                singleLine = true,
                isError = showErrors && emailError != null,
                supportingText = errorText(showErrors, emailError),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email, imeAction = ImeAction.Next),
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SHP-02-email")
                    .semantics { contentType = ContentType.EmailAddress },
            )

            Spacer(Modifier.height(8.dp))
            // INP-04: "reveal last typed character", the default, with a show/hide toggle.
            OutlinedSecureTextField(
                state = password,
                label = { Text(text = "Password") },
                textObfuscationMode = if (showPassword) TextObfuscationMode.Visible else TextObfuscationMode.RevealLastTyped,
                isError = showErrors && passwordError != null,
                supportingText = errorText(showErrors, passwordError),
                trailingIcon = {
                    IconButton(
                        onClick = { showPassword = !showPassword },
                        modifier = Modifier.testTag("SHP-02-password-toggle"),
                    ) {
                        Icon(
                            painter = painterResource(if (showPassword) Res.drawable.ic_visibility_off else Res.drawable.ic_visibility),
                            contentDescription = if (showPassword) "Hide password" else "Show password",
                        )
                    }
                },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Next),
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SHP-02-password")
                    .semantics { contentType = ContentType.NewPassword },
            )
            PasswordStrength(password = password)

            Spacer(Modifier.height(8.dp))
            // INP-04: fully hidden, with no reveal of the last character.
            OutlinedSecureTextField(
                state = confirm,
                label = { Text(text = "Confirm password") },
                textObfuscationMode = TextObfuscationMode.Hidden,
                isError = showErrors && confirmError != null,
                supportingText = errorText(showErrors, confirmError),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Next),
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SHP-02-confirm")
                    .semantics { contentType = ContentType.NewPassword },
            )

            Spacer(Modifier.height(8.dp))
            BirthDateField(
                millis = birthDateMillis,
                error = if (showErrors) birthDateError else null,
                onOpenPicker = { showDatePicker = true },
            )

            Spacer(Modifier.height(8.dp))
            // INP-07: grows from two to six lines, with a character counter.
            OutlinedTextField(
                value = notes,
                onValueChange = { notes = it.take(NOTES_LIMIT) },
                label = { Text(text = "Style notes (optional)") },
                placeholder = { Text(text = "Colours you love, fits you avoid…") },
                minLines = 2,
                maxLines = 6,
                supportingText = { Text(text = "${notes.length} / $NOTES_LIMIT") },
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("SHP-02-notes"),
            )

            Spacer(Modifier.height(8.dp))
            Agreements(
                acceptTerms = acceptTerms,
                news = news,
                onAcceptTerms = { acceptTerms = it },
                onNews = { news = it },
                termsError = if (showErrors) termsError else null,
            )

            Spacer(Modifier.height(16.dp))
            Button(
                onClick = submit,
                enabled = !loading,
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(56.dp)
                    .testTag("SHP-02-submit"),
            ) {
                if (loading) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(20.dp),
                        color = LocalContentColor.current,
                        strokeWidth = 2.dp,
                    )
                } else {
                    Text(text = "Create account")
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(
                text = "Demo screen. Nothing is sent anywhere.",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Spacer(Modifier.height(24.dp))
        }
    }

    if (showDatePicker) {
        BirthDatePickerDialog(
            initialMillis = birthDateMillis,
            onDismiss = { showDatePicker = false },
            onConfirm = {
                birthDateMillis = it
                showDatePicker = false
            },
        )
    }
}

private fun errorText(show: Boolean, error: String?): (@Composable () -> Unit)? =
    if (show && error != null) {
        { Text(text = error) }
    } else {
        null
    }

/** PRG-01, determinate: a strength meter under the password. */
@Composable
private fun PasswordStrength(password: TextFieldState) {
    val text = password.text.toString()
    val score = listOf(
        text.length >= 8,
        text.any { it.isDigit() },
        text.any { it.isUpperCase() } && text.any { it.isLowerCase() },
        text.any { !it.isLetterOrDigit() },
    ).count { it }
    val (label, color) = when {
        text.isEmpty() -> "" to Color.Transparent
        score <= 1 -> "Weak" to MaterialTheme.colorScheme.error
        score == 2 -> "Fair" to MaterialTheme.colorScheme.tertiary
        score == 3 -> "Good" to MaterialTheme.colorScheme.primary
        else -> "Strong" to MaterialTheme.colorScheme.primary
    }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        LinearProgressIndicator(
            progress = { if (text.isEmpty()) 0f else score / 4f },
            color = color,
            modifier = Modifier
                .weight(1f)
                .testTag("SHP-02-strength"),
        )
        Spacer(Modifier.width(12.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.width(48.dp),
        )
    }
}

/** A read-only field that opens the date picker when tapped. */
@Composable
private fun BirthDateField(millis: Long?, error: String?, onOpenPicker: () -> Unit) {
    val interactionSource = remember { MutableInteractionSource() }
    LaunchedEffect(interactionSource) {
        interactionSource.interactions.collect {
            if (it is PressInteraction.Release) onOpenPicker()
        }
    }
    OutlinedTextField(
        value = millis?.let { formatDate(it) } ?: "",
        onValueChange = {},
        readOnly = true,
        label = { Text(text = "Date of birth") },
        placeholder = { Text(text = "Choose a date") },
        singleLine = true,
        isError = error != null,
        supportingText = errorText(error != null, error),
        trailingIcon = {
            IconButton(onClick = onOpenPicker) {
                Icon(painter = painterResource(Res.drawable.ic_calendar), contentDescription = "Open calendar")
            }
        },
        interactionSource = interactionSource,
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier
            .fillMaxWidth()
            .testTag("SHP-02-birth-date"),
    )
}

/** OVL-08: the date picker in a dialog. It opens on the year 2000; the mode toggle switches to typing. */
@Composable
private fun BirthDatePickerDialog(initialMillis: Long?, onDismiss: () -> Unit, onConfirm: (Long) -> Unit) {
    val state = rememberDatePickerState(
        initialSelectedDateMillis = initialMillis,
        initialDisplayedMonthMillis = initialMillis ?: 946_684_800_000L, // 1 January 2000, UTC
        yearRange = 1926..2012,
    )
    DatePickerDialog(
        onDismissRequest = onDismiss,
        confirmButton = {
            TextButton(
                onClick = { state.selectedDateMillis?.let(onConfirm) },
                enabled = state.selectedDateMillis != null,
            ) {
                Text(text = "OK")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(text = "Cancel") }
        },
        modifier = Modifier.testTag("SHP-02-date-picker"),
    ) {
        DatePicker(state = state)
    }
}

/** SEL-01: a tri-state "agree to all" over two checkboxes, and one disabled checkbox. */
@Composable
private fun Agreements(
    acceptTerms: Boolean,
    news: Boolean,
    onAcceptTerms: (Boolean) -> Unit,
    onNews: (Boolean) -> Unit,
    termsError: String?,
) {
    val all = when {
        acceptTerms && news -> ToggleableState.On
        acceptTerms || news -> ToggleableState.Indeterminate
        else -> ToggleableState.Off
    }
    Column {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .triStateToggleable(
                    state = all,
                    role = Role.Checkbox,
                    onClick = {
                        val turnOn = all != ToggleableState.On
                        onAcceptTerms(turnOn)
                        onNews(turnOn)
                    },
                )
                .padding(vertical = 4.dp)
                .testTag("SHP-02-agree-all"),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            TriStateCheckbox(state = all, onClick = null)
            Spacer(Modifier.width(12.dp))
            Text(text = "Agree to all", style = MaterialTheme.typography.titleSmall)
        }
        CheckRow(
            label = "I accept the terms and privacy notice",
            checked = acceptTerms,
            onCheckedChange = onAcceptTerms,
            tag = "SHP-02-terms",
        )
        if (termsError != null) {
            Text(
                text = termsError,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
                modifier = Modifier.padding(start = 64.dp),
            )
        }
        CheckRow(
            label = "Email me about new drops",
            checked = news,
            onCheckedChange = onNews,
            tag = "SHP-02-news",
        )
        CheckRow(
            label = "Join the members' club (opens soon)",
            checked = false,
            onCheckedChange = {},
            enabled = false,
            tag = "SHP-02-club",
        )
    }
}

@Composable
private fun CheckRow(
    label: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    tag: String,
    enabled: Boolean = true,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .toggleable(value = checked, enabled = enabled, role = Role.Checkbox, onValueChange = onCheckedChange)
            .padding(start = 28.dp, top = 4.dp, bottom = 4.dp)
            .testTag(tag),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Checkbox(checked = checked, onCheckedChange = null, enabled = enabled)
        Spacer(Modifier.width(12.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.bodyMedium,
            color = if (enabled) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/** Date picker values are midnight UTC, so they are formatted in UTC too. */
private fun formatDate(millis: Long): String {
    val day = calendarDay(millis)
    return "${day.day} ${MonthNames[day.month - 1]} ${day.year}"
}

private val MonthNames = listOf(
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
)
