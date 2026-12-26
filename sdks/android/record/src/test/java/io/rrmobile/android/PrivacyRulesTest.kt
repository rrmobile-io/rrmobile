package io.rrmobile.android

import io.rrmobile.android.internal.Masker
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.Wireframe
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The privacy rules that need no device: specs/api/privacy.md. */
class PrivacyRulesTest {
    private val errors = ArrayList<Throwable>()

    @Test
    fun identifierIsSplitIntoWords() {
        assertEquals(listOf("card", "number"), PrivacyRules.words("card_number"))
        assertEquals(listOf("card", "number"), PrivacyRules.words("cardNumber"))
        assertEquals(listOf("card", "number", "2"), PrivacyRules.words("card-number-2"))
        assertEquals(listOf("discard", "button"), PrivacyRules.words("discard_button"))
        assertEquals(listOf("shopping", "cart"), PrivacyRules.words("shopping_cart"))
        assertEquals(listOf("iban", "field", "12", "a"), PrivacyRules.words("IBAN.field12a"))
        assertEquals(emptyList<String>(), PrivacyRules.words("--"))
    }

    @Test
    fun keywordsMatchWholeWords() {
        val rules = PrivacyRules(RecordOptions()) { errors += it }
        assertTrue(rules.flags("card_number") and PrivacyRules.KEYWORD != 0)
        assertTrue(rules.flags("userEmail") and PrivacyRules.KEYWORD != 0)
        assertTrue(rules.flags("PIN") and PrivacyRules.KEYWORD != 0)
        assertEquals(0, rules.flags("discard_button"))
        assertEquals(0, rules.flags("shopping_cart"))
        assertEquals(0, rules.flags("spinner"))
        assertEquals(0, rules.flags(null))
        // An empty list turns keywords off.
        assertEquals(0, PrivacyRules(RecordOptions { maskTextKeywords = emptyList() }) { errors += it }.flags("card_number"))
    }

    @Test
    fun selectorsMatchExactStringsAndRegexes() {
        val rules =
            PrivacyRules(
                RecordOptions {
                    blockSelector = listOf("map", Regex("^ad_"))
                    ignoreSelector = listOf("search")
                    maskTextSelector = listOf(Regex("total$"))
                    maskTextKeywords = emptyList()
                },
            ) { errors += it }
        assertEquals(PrivacyRules.BLOCK, rules.flags("map"))
        assertEquals(0, rules.flags("map_view"))
        assertEquals(PrivacyRules.BLOCK, rules.flags("ad_banner"))
        assertEquals(0, rules.flags("bad_banner"))
        assertEquals(PrivacyRules.IGNORE, rules.flags("search"))
        assertEquals(PrivacyRules.MASK, rules.flags("order_total"))
        assertTrue(errors.isEmpty())
    }

    @Test
    fun aMatcherOfTheWrongTypeIsReportedAndLeftOut() {
        val rules = PrivacyRules(RecordOptions { blockSelector = listOf(42, "map") }) { errors += it }
        assertEquals(1, errors.size)
        assertEquals(PrivacyRules.BLOCK, rules.flags("map"))
    }

    @Test
    fun inputsAreMaskedByDefaultAndByKind() {
        assertTrue(PrivacyRules(RecordOptions()) { errors += it }.masksInput(InputKind.Text))
        val some =
            PrivacyRules(
                RecordOptions {
                    maskAllInputs = false
                    maskInputOptions = mapOf(InputKind.Email to true, InputKind.Tel to false)
                },
            ) {
                errors += it
            }
        assertTrue(some.masksInput(InputKind.Email))
        assertFalse(some.masksInput(InputKind.Tel))
        assertFalse(some.masksInput(InputKind.Text))
    }

    @Test
    fun builtInPatternsFindEmailsCardsAndPhones() {
        val masker = Masker(RecordOptions()) { errors += it }

        fun shown(text: String): Any? = masker.node(text(text)).props["text"]
        assertEquals("**** ** ** *************** *****", shown("Mail me at ada@example.com today"))
        assertEquals("**** **** **** ****", shown("4111 1111 1111 1111"))
        assertEquals("**** *** ** **** ****", shown("Call +44 20 7946 0958"))
        assertEquals("3 items", shown("3 items"))
        assertEquals("Total: 42.00", shown("Total: 42.00"))
        // The phone expression also finds other long numbers. The spec says so.
        assertEquals("***** *******", shown("Order 1234567"))
    }

    @Test
    fun maskedTextKeepsItsShapeAndSaysItIsMasked() {
        val masker = Masker(RecordOptions()) { errors += it }
        val wireframe =
            text("Ada Lovelace\nLondon").apply {
                mask = Wireframe.MASK_ALWAYS
                lineBreaks = listOf(13)
            }
        val node = masker.node(wireframe)
        assertEquals("*** ********\n******", node.props["text"])
        assertEquals(true, node.props["masked"])
        assertEquals(listOf(13), node.props["lineBreaks"])

        val kept = masker.node(text("ada@example.com").apply { mask = Wireframe.MASK_NEVER })
        assertEquals("ada@example.com", kept.props["text"])
        assertNull(kept.props["masked"])
    }

    @Test
    fun aTextOnOneLineSaysSoWithAnEmptyListOfLineBreaks() {
        val masker =
            Masker(RecordOptions { maskTextFn = { text, _ -> if (text == "secret") "[6]" else "*".repeat(text.length) } }) { errors += it }
        // The lines were read and there is one.
        assertEquals(
            emptyList<Int>(),
            masker
                .node(
                    text("One line.").apply {
                        mask = Wireframe.MASK_NEVER
                        lineBreaks = emptyList()
                    },
                ).props["lineBreaks"],
        )
        assertEquals(
            emptyList<Int>(),
            masker
                .node(
                    text("One line.").apply {
                        mask = Wireframe.MASK_ALWAYS
                        lineBreaks = emptyList()
                    },
                ).props["lineBreaks"],
        )
        // The lines were not read: nothing is written.
        assertFalse(masker.node(text("One line.").apply { mask = Wireframe.MASK_NEVER }).props.containsKey("lineBreaks"))
        // A mask that changes the length of the text leaves the list out.
        assertFalse(
            masker
                .node(
                    text("secret").apply {
                        mask = Wireframe.MASK_ALWAYS
                        lineBreaks = emptyList()
                    },
                ).props
                .containsKey("lineBreaks"),
        )
    }

    @Test
    fun theAppsFunctionsMaskAndAFailingOneStillMasks() {
        val seen = ArrayList<ViewInfo>()
        val masker =
            Masker(
                RecordOptions {
                    maskTextFn = { text, view ->
                        seen += view
                        "[${text.length}]"
                    }
                    maskInputFn = { _, _ -> throw IllegalStateException("boom") }
                },
            ) { errors += it }
        val text =
            masker.node(
                text("secret").apply {
                    mask = Wireframe.MASK_ALWAYS
                    identifier = "note"
                    lineBreaks = listOf(3)
                },
            )
        assertEquals("[6]", text.props["text"])
        // The offsets no longer fit the masked text.
        assertNull(text.props["lineBreaks"])
        assertEquals(ViewKind.Text, seen[0].kind)
        assertEquals("note", seen[0].identifier)

        val input =
            Wireframe(3, Wireframe.TYPE_INPUT, 0f, 0f, 10f, 10f).apply {
                value = "hunter2"
                mask = Wireframe.MASK_ALWAYS
                put("inputType", "text")
            }
        val node = masker.node(input)
        assertEquals("*******", node.props["value"])
        assertEquals(true, node.props["masked"])
        assertEquals(1, errors.size)
    }

    @Test
    fun imageAddressesGoThroughTheAppsFunction() {
        val masker =
            Masker(
                RecordOptions { transformImageUrlFn = { url, _ -> if (url.contains("private")) null else url.substringBefore('?') } },
            ) { errors += it }

        fun image(url: String) =
            masker.node(
                Wireframe(4, Wireframe.TYPE_IMAGE, 0f, 0f, 10f, 10f).apply {
                    src = url
                    put("fit", "cover")
                },
            )
        val open = image("https://example.com/a.png?token=1")
        assertEquals("image", open.type)
        assertEquals("https://example.com/a.png", open.props["src"])
        assertEquals("cover", open.props["fit"])
        val hidden = image("https://example.com/private/b.png")
        assertEquals("placeholder", hidden.type)
        assertNull(hidden.props["src"])
        assertNull(hidden.props["fit"])
        assertEquals("image", hidden.props["label"])
    }

    private fun text(text: String) = Wireframe(2, Wireframe.TYPE_TEXT, 0f, 0f, 10f, 10f).apply { this.text = text }
}
