package io.rrmobile.android

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicSecureTextField
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.Text
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.isSensitiveData
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrBlock
import io.rrmobile.android.compose.rrMask
import io.rrmobile.android.compose.rrUnmask
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Batch 5: block, mask, unmask, selectors, keywords, patterns and passwords, on real Compose views. */
@RunWith(AndroidJUnit4::class)
class PrivacyTest : RecorderTest() {
    @Test
    fun defaults() {
        val all =
            snapshot("defaults") {
                Text("Hello", Modifier.testTag("greeting"))
                Text("1234 5678", Modifier.testTag("card_number"))
                Text("ada@example.com", Modifier.testTag("contact"))
                BasicTextField(rememberTextFieldState("typed"), Modifier.testTag("note"))
                BasicSecureTextField(rememberTextFieldState("hunter2"), Modifier.testTag("pass"))
            }
        // Ordinary text is recorded as it is.
        assertEquals("Hello", all.tagged("greeting")["text"])
        assertNull(all.tagged("greeting")["masked"])
        // A keyword in the test tag, and a pattern in the text itself, mask the text.
        assertEquals("**** ****", all.tagged("card_number")["text"])
        assertEquals(true, all.tagged("card_number")["masked"])
        assertEquals("***************", all.tagged("contact")["text"])
        // Every input is masked unless an option says otherwise.
        assertEquals("*****", all.tagged("note")["value"])
        assertEquals(true, all.tagged("note")["masked"])
        assertEquals("password", all.tagged("pass")["inputType"])
        assertEquals("*******", all.tagged("pass")["value"])
        val json = events[1].toJson()
        for (secret in listOf("1234 5678", "ada@example.com", "typed", "hunter2")) assertFalse(secret, json.contains(secret))
    }

    @Test
    fun markers() {
        val all =
            snapshot("markers", RecordOptions(maskAllInputs = false)) {
                Box(Modifier.testTag("blocked").size(40.dp, 30.dp).rrBlock()) { Text("Hidden entirely") }
                Column(Modifier.testTag("masked").rrMask()) {
                    Text("Ada Lovelace", Modifier.testTag("name"))
                    BasicTextField(rememberTextFieldState("London"), Modifier.testTag("city"))
                    Text("Shown", Modifier.testTag("shown").rrUnmask())
                }
                Column(Modifier.testTag("unmasked").rrUnmask()) {
                    Text("ada@example.com", Modifier.testTag("email"))
                    BasicSecureTextField(rememberTextFieldState("hunter2"), Modifier.testTag("outer_pass"))
                }
                BasicSecureTextField(rememberTextFieldState("opensesame"), Modifier.testTag("own_pass").rrUnmask())
                Text("Private note", Modifier.testTag("sensitive").semantics { isSensitiveData = true })
                Text("Public note", Modifier.testTag("sensitive_shown").semantics { isSensitiveData = true }.rrUnmask())
            }
        // A blocked view is a placeholder of the same size, with nothing else about it.
        val blocked = all.single { it["label"] == "blocked" }
        assertEquals("placeholder", blocked["type"])
        assertEquals(40f, blocked["width"] as Float, 0.3f)
        assertEquals(30f, blocked["height"] as Float, 0.3f)
        assertNull(blocked["identifier"])
        assertNull(blocked["children"])
        assertFalse(events[1].toJson().contains("Hidden entirely"))

        // A mask marker masks everything inside it, until an unmask marker further in.
        assertEquals("*** ********", all.tagged("name")["text"])
        assertEquals("******", all.tagged("city")["value"])
        assertEquals(true, all.tagged("city")["masked"])
        assertEquals("Shown", all.tagged("shown")["text"])

        // An unmask marker beats keywords and patterns, but never unmasks a password inside it.
        assertEquals("ada@example.com", all.tagged("email")["text"])
        assertEquals("*******", all.tagged("outer_pass")["value"])
        // Only an unmask marker on the password input itself does.
        assertEquals("opensesame", all.tagged("own_pass")["value"])
        assertNull(all.tagged("own_pass")["masked"])

        // Compose's own mark for sensitive data masks like the mask marker.
        assertEquals("******* ****", all.tagged("sensitive")["text"])
        assertEquals("Public note", all.tagged("sensitive_shown")["text"])
    }

    @Test
    fun selectorsAndOptions() {
        val seen = ArrayList<String>()
        val options =
            RecordOptions(
                blockSelector = listOf("ad"),
                maskTextSelector = listOf(Regex("^order_")),
                maskAllInputs = false,
                maskInputOptions = mapOf(InputKind.Tel to true),
                maskTextKeywords = listOf("nickname"),
                maskTextPatterns = emptyList(),
                maskTextFn = { text, view ->
                    seen += "${view.kind}:${view.identifier}"
                    "#".repeat(text.length)
                },
                maskInputFn = { text, view ->
                    seen += "${view.kind}:${view.inputKind}"
                    text.take(1) + "…"
                },
            )
        val all =
            snapshot("selectors", options) {
                Box(Modifier.testTag("ad").size(20.dp)) { Text("Buy now") }
                Column(Modifier.testTag("order_summary")) { Text("Total 42", Modifier.testTag("total")) }
                Text("Zed", Modifier.testTag("nickname"))
                Text("ada@example.com", Modifier.testTag("contact"))
                Text("1234", Modifier.testTag("card_number"))
                BasicTextField(
                    rememberTextFieldState("5550100"),
                    Modifier.testTag("tel"),
                    lineLimits = TextFieldLineLimits.SingleLine,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                )
                BasicTextField(rememberTextFieldState("free"), Modifier.testTag("free"), lineLimits = TextFieldLineLimits.SingleLine)
            }
        assertEquals("blocked", all.single { it["type"] == "placeholder" }["label"])
        assertEquals("########", all.tagged("total")["text"])
        assertEquals("###", all.tagged("nickname")["text"])
        // The built-in keywords and patterns were replaced, so these are no longer masked.
        assertEquals("ada@example.com", all.tagged("contact")["text"])
        assertEquals("1234", all.tagged("card_number")["text"])
        // Only the kinds named in maskInputOptions are masked.
        assertEquals("5…", all.tagged("tel")["value"])
        assertEquals(true, all.tagged("tel")["masked"])
        assertEquals("free", all.tagged("free")["value"])
        assertNull(all.tagged("free")["masked"])
        assertTrue(seen.toString(), seen.containsAll(listOf("Text:total", "Text:nickname", "Input:Tel")))
    }
}
