package io.rrmobile.android

import io.rrmobile.android.internal.recorder.KeyboardWatcher
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** What counts as the language of a keyboard (feature spec 017, rules 27 and 30). */
class KeyboardLanguageTest {
    @Test
    fun aLanguageTagIsTheLanguage() {
        for (tag in listOf("ar", "fr-FR", "en-US", "zh-Hans-CN", "fil", "es-419")) {
            assertEquals(tag, KeyboardWatcher.languageOf(tag))
        }
    }

    @Test
    fun theOlderLocaleStandsInForATagThatIsMissing() {
        assertEquals("ar-EG", KeyboardWatcher.languageOf("", "ar_EG"))
        assertEquals("sr", KeyboardWatcher.languageOf(null, "sr"))
        assertEquals("fr-FR", KeyboardWatcher.languageOf("fr-FR", "en_US"))
        for (locale in listOf(null, "", "zz", "emoji")) assertNull("$locale", KeyboardWatcher.languageOf("", locale))
    }

    @Test
    fun anythingElseIsNoLanguage() {
        for (tag in listOf(null, "", "emoji", "en_US", "my keyboard", "zz", "und", "mul", "zz-Latn", "en-")) {
            assertNull("$tag", KeyboardWatcher.languageOf(tag))
        }
    }
}
