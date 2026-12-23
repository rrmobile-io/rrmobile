package io.rrmobile.demo.kmp.shop.forgot

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.InputTransformation
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.maxLengthTrim
import androidx.compose.foundation.text.input.then
import androidx.compose.foundation.text.input.TextObfuscationMode
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.text.BasicSecureTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.ui.components.AppTopBar
import kotlinx.coroutines.delay

private const val CODE_LENGTH = 6

private enum class Step(val number: Int) { Email(1), Code(2), NewPassword(3), Done(4) }

/**
 * SHP-03: forgot password, in three steps and a success state, swapped with AnimatedContent (ANI-02).
 *
 * A demo screen: no email is sent, and any six digits are accepted as the code.
 * The one-time code uses a custom-decorated BasicTextField with a number keyboard and an input
 * filter (INP-05, INP-06).
 * The new password uses BasicSecureTextField with its own decoration (INP-05).
 */
@Composable
fun ForgotPasswordScreen(
    onBack: () -> Unit,
    onDone: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    var step by rememberSaveable { mutableStateOf(Step.Email) }
    var email by rememberSaveable { mutableStateOf("") }
    val code = rememberTextFieldState()
    val newPassword = rememberTextFieldState()

    Scaffold(
        topBar = {
            Column {
                AppTopBar(title = "", onOpenSettings = onOpenSettings, onBack = onBack)
                if (step != Step.Done) {
                    LinearProgressIndicator(
                        progress = { step.number / 3f },
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 24.dp)
                            .testTag("SHP-03-progress"),
                    )
                }
            }
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        AnimatedContent(
            targetState = step,
            transitionSpec = {
                if (targetState == Step.Done) {
                    fadeIn() + scaleIn(initialScale = 0.9f) togetherWith fadeOut()
                } else {
                    val forward = targetState.number > initialState.number
                    (slideInHorizontally { if (forward) it else -it } + fadeIn()) togetherWith
                        (slideOutHorizontally { if (forward) -it / 3 else it / 3 } + fadeOut())
                }
            },
            label = "forgot-password-step",
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .consumeWindowInsets(padding)
                .imePadding()
                .testTag("SHP-03"),
        ) { current ->
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 24.dp),
            ) {
                when (current) {
                    Step.Email -> EmailStep(
                        email = email,
                        onEmailChange = { email = it },
                        onNext = { step = Step.Code },
                    )
                    Step.Code -> CodeStep(
                        email = email,
                        code = code,
                        onChangeEmail = { step = Step.Email },
                        onNext = { step = Step.NewPassword },
                    )
                    Step.NewPassword -> NewPasswordStep(
                        state = newPassword,
                        onNext = { step = Step.Done },
                    )
                    Step.Done -> DoneStep(onDone = onDone)
                }
            }
        }
    }
}

@Composable
private fun StepHeader(title: String, body: String) {
    Spacer(Modifier.height(24.dp))
    Text(text = title, style = MaterialTheme.typography.displaySmall)
    Spacer(Modifier.height(8.dp))
    Text(
        text = body,
        style = MaterialTheme.typography.bodyLarge,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
    Spacer(Modifier.height(28.dp))
}

@Composable
private fun EmailStep(email: String, onEmailChange: (String) -> Unit, onNext: () -> Unit) {
    var error by rememberSaveable { mutableStateOf<String?>(null) }
    StepHeader(
        title = "Forgot your\npassword?",
        body = "Enter the email you signed up with and we'll send you a six-digit code.",
    )
    val errorText = error
    OutlinedTextField(
        value = email,
        onValueChange = {
            onEmailChange(it)
            error = null
        },
        label = { Text(text = "Email") },
        singleLine = true,
        isError = errorText != null,
        supportingText = if (errorText != null) {
            { Text(text = errorText) }
        } else {
            null
        },
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email, imeAction = ImeAction.Done),
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier
            .fillMaxWidth()
            .testTag("SHP-03-email")
            .semantics { contentType = ContentType.EmailAddress },
    )
    Spacer(Modifier.height(16.dp))
    Button(
        onClick = { if (email.contains("@")) onNext() else error = "Enter a valid email address" },
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier
            .fillMaxWidth()
            .height(56.dp)
            .testTag("SHP-03-send"),
    ) {
        Text(text = "Send code")
    }
}

@Composable
private fun CodeStep(
    email: String,
    code: TextFieldState,
    onChangeEmail: () -> Unit,
    onNext: () -> Unit,
) {
    var secondsLeft by rememberSaveable { mutableIntStateOf(30) }
    LaunchedEffect(secondsLeft) {
        if (secondsLeft > 0) {
            delay(1000)
            secondsLeft -= 1
        }
    }

    StepHeader(
        title = "Check your\ninbox.",
        body = "We sent a code to $email. Demo screen: any six digits work.",
    )
    CodeField(state = code)
    Spacer(Modifier.height(16.dp))
    Row(verticalAlignment = Alignment.CenterVertically) {
        TextButton(
            onClick = { secondsLeft = 30 },
            enabled = secondsLeft == 0,
            modifier = Modifier.testTag("SHP-03-resend"),
        ) {
            Text(text = if (secondsLeft == 0) "Resend code" else "Resend in 0:" + secondsLeft.toString().padStart(2, '0'))
        }
        Spacer(Modifier.weight(1f))
        TextButton(onClick = onChangeEmail) { Text(text = "Change email") }
    }
    Spacer(Modifier.height(8.dp))
    Button(
        onClick = onNext,
        enabled = code.text.length == CODE_LENGTH,
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier
            .fillMaxWidth()
            .height(56.dp)
            .testTag("SHP-03-verify"),
    ) {
        Text(text = "Verify")
    }
}

/** Digits only. A longer paste is cut to six. */
private val CodeInput = InputTransformation.maxLengthTrim(CODE_LENGTH).then {
    if (!asCharSequence().all { it.isDigit() }) revertAllChanges()
}

/**
 * Six boxes drawn by the decorator of one state-based BasicTextField. The field's own text is
 * laid out but invisible; each box shows one digit.
 */
@Composable
private fun CodeField(state: TextFieldState) {
    val code = state.text
    BasicTextField(
        state = state,
        inputTransformation = CodeInput,
        lineLimits = TextFieldLineLimits.SingleLine,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword, imeAction = ImeAction.Done),
        cursorBrush = SolidColor(MaterialTheme.colorScheme.tertiary),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("SHP-03-code")
            .semantics { contentType = ContentType.SmsOtpCode },
        decorator = { innerTextField ->
            Box {
                Box(
                    modifier = Modifier
                        .size(1.dp)
                        .alpha(0f),
                ) {
                    innerTextField()
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    repeat(CODE_LENGTH) { index ->
                        val digit = code.getOrNull(index)?.toString() ?: ""
                        val active = index == code.length
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .aspectRatio(0.85f)
                                .border(
                                    width = if (active) 2.dp else 1.dp,
                                    color = if (active) MaterialTheme.colorScheme.tertiary else MaterialTheme.colorScheme.outline,
                                    shape = MaterialTheme.shapes.small,
                                ),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(
                                text = digit,
                                style = MaterialTheme.typography.headlineMedium,
                                textAlign = TextAlign.Center,
                            )
                        }
                    }
                }
            }
        },
    )
}

@Composable
private fun NewPasswordStep(state: TextFieldState, onNext: () -> Unit) {
    var visible by rememberSaveable { mutableStateOf(false) }
    val tooShort = state.text.length < 8
    StepHeader(
        title = "Set a new\npassword.",
        body = "Use at least 8 characters. You'll use it next time you log in.",
    )
    Text(
        text = "NEW PASSWORD",
        style = MaterialTheme.typography.labelMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
    BasicSecureTextField(
        state = state,
        textObfuscationMode = if (visible) TextObfuscationMode.Visible else TextObfuscationMode.RevealLastTyped,
        textStyle = MaterialTheme.typography.headlineSmall.copy(color = MaterialTheme.colorScheme.onSurface),
        cursorBrush = SolidColor(MaterialTheme.colorScheme.tertiary),
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Done),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("SHP-03-new-password")
            .semantics { contentType = ContentType.NewPassword },
        decorator = { innerTextField ->
            Column {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .padding(vertical = 12.dp),
                    ) {
                        innerTextField()
                    }
                    IconButton(
                        onClick = { visible = !visible },
                        modifier = Modifier.testTag("SHP-03-password-toggle"),
                    ) {
                        Icon(
                            painter = painterResource(if (visible) Res.drawable.ic_visibility_off else Res.drawable.ic_visibility),
                            contentDescription = if (visible) "Hide password" else "Show password",
                        )
                    }
                }
                HorizontalDivider(
                    thickness = 2.dp,
                    color = if (tooShort) MaterialTheme.colorScheme.outline else MaterialTheme.colorScheme.tertiary,
                )
            }
        },
    )
    Spacer(Modifier.height(8.dp))
    Text(
        text = "${state.text.length} characters",
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
    Spacer(Modifier.height(24.dp))
    Button(
        onClick = onNext,
        enabled = !tooShort,
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier
            .fillMaxWidth()
            .height(56.dp)
            .testTag("SHP-03-save"),
    ) {
        Text(text = "Save password")
    }
}

@Composable
private fun DoneStep(onDone: () -> Unit) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 64.dp)
            .testTag("SHP-03-done"),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Icon(
            painter = painterResource(Res.drawable.ic_check_circle),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.tertiary,
            modifier = Modifier.size(88.dp),
        )
        Spacer(Modifier.height(24.dp))
        Text(text = "Password changed.", style = MaterialTheme.typography.headlineMedium)
        Spacer(Modifier.height(8.dp))
        Text(
            text = "You can log in with your new password now.",
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(32.dp))
        Button(
            onClick = onDone,
            shape = MaterialTheme.shapes.medium,
            modifier = Modifier
                .width(220.dp)
                .height(56.dp)
                .testTag("SHP-03-back-to-login"),
        ) {
            Text(text = "Back to log in")
        }
    }
}
