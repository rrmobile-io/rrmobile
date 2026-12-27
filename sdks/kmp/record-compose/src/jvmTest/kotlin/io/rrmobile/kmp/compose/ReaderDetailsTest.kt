package io.rrmobile.kmp.compose

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.GenericShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.InlineTextContent
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.text.appendInlineContent
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RangeSlider
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.Placeholder
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.compose.internal.ReaderClock
import io.rrmobile.kmp.compose.internal.text.InlineText
import io.rrmobile.kmp.compose.internal.text.TextCut
import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNotSame
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue

/**
 * What the reader records of an input's kind, a text's details, an image's address, a shape, a
 * drawing made in code and a control, by the rules of specs/platforms/android.md for Compose,
 * which feature spec 013 (rule 9) gives this reader.
 */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class ReaderDetailsTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        val readings = ArrayList<Reading>()
        val errors = ArrayList<Throwable>()

        override fun onReading(reading: Reading) {
            readings.add(reading)
        }

        override fun onReaderError(error: Throwable) {
            errors.add(error)
        }
    }

    private fun reading(
        options: RecordOptions = RecordOptions(),
        check: ComposeUiTest.(Host) -> Unit,
    ) = runComposeUiTest {
        val host = Host(options)
        RecorderBridge.setHost(host)
        try {
            check(host)
            assertEquals(emptyList(), host.errors.map { it.toString() })
        } finally {
            RecorderBridge.setHost(null)
        }
    }

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.readings.last().root
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    private fun json(root: Wireframe): String = Event(2, root.toMap(isRoot = true), 0L).toJson()

    private fun Wireframe.drawing(): Map<*, *> = props["vector"] as Map<*, *>

    private fun Map<*, *>.parts(): List<Map<*, *>> = (this["children"] as List<*>).map { it as Map<*, *> }

    private val long = "The quick brown fox jumps over the lazy dog and runs far away from here"

    // ---- Inputs ----

    @Test
    fun anInputHasTheKindOfItsKeyboard() =
        reading(RecordOptions { maskAllInputs = false }) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField(
                            "a@b.c",
                            {},
                            Modifier.testTag("email"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                        )
                        BasicTextField(
                            "12",
                            {},
                            Modifier.testTag("number"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        )
                        BasicTextField(
                            "1.5",
                            {},
                            Modifier.testTag("decimal"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                        )
                        BasicTextField(
                            "555",
                            {},
                            Modifier.testTag("tel"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        )
                        BasicTextField(
                            "x.io",
                            {},
                            Modifier.testTag("url"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri),
                        )
                        BasicTextField("plain", {}, Modifier.testTag("text"))
                        // A field made from a state keeps its keyboard in another place than one made from a value.
                        BasicTextField(
                            rememberTextFieldState("c@d.e"),
                            Modifier.testTag("stateEmail"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                        )
                        BasicTextField(
                            rememberTextFieldState("777"),
                            Modifier.testTag("stateTel"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        )
                    }
                }
            }
            val root = read(host)
            val kinds =
                listOf("email", "number", "decimal", "tel", "url", "text", "stateEmail", "stateTel").map {
                    root.find(it).props["inputType"]
                }
            assertEquals(listOf<Any?>("email", "number", "number", "tel", "url", "text", "email", "tel"), kinds)
            assertEquals("a@b.c", root.find("email").props["value"])
        }

    @Test
    fun aFieldWithTheDropdownRoleIsASelectAndAMaterialFieldSaysItsKeyboardToo() =
        reading(RecordOptions { maskAllInputs = false }) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField("Second", {}, Modifier.testTag("choice").semantics { role = Role.DropdownList }, readOnly = true)
                        TextField(
                            "555",
                            {},
                            Modifier.testTag("material"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        )
                    }
                }
            }
            val root = read(host)
            assertEquals("select", root.find("choice").props["inputType"])
            assertEquals("Second", root.find("choice").props["value"])
            val material = root.find("material")
            assertEquals("tel", all(material).single { it.type == "input" }.props["inputType"])
            // Material draws the field's container in code, in a node with no children: it is a drawing inside the field.
            assertTrue(all(material).any { it.type == "image" && it.props["vector"] != null })
            assertFalse(json(root).contains("\\u0000"))
        }

    @Test
    fun aPasswordKeyboardMakesAPasswordInput() =
        reading(RecordOptions { maskAllInputs = false }) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField(
                            "hunter2",
                            {},
                            Modifier.testTag("word"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                        )
                        BasicTextField(
                            rememberTextFieldState("4321"),
                            Modifier.testTag("pin"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
                        )
                    }
                }
            }
            val root = read(host)
            assertEquals("password", root.find("word").props["inputType"])
            assertEquals("*******", root.find("word").props["value"])
            assertEquals("password", root.find("pin").props["inputType"])
            assertEquals("****", root.find("pin").props["value"])
            assertFalse(json(root).contains("hunter2") || json(root).contains("4321"))
        }

    @Test
    fun anInputIsMaskedByTheKindThatWasFound() =
        reading(
            RecordOptions {
                maskAllInputs = false
                maskInputOptions = mapOf(InputKind.Email to true)
            },
        ) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField(
                            "a@b.c",
                            {},
                            Modifier.testTag("email"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                        )
                        BasicTextField(
                            "555",
                            {},
                            Modifier.testTag("tel"),
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        )
                    }
                }
            }
            val root = read(host)
            assertEquals("*****", root.find("email").props["value"])
            assertEquals(true, root.find("email").props["masked"])
            assertEquals("555", root.find("tel").props["value"])
            assertFalse(json(root).contains("a@b.c"))
        }

    // ---- Texts ----

    private fun richText() =
        buildAnnotatedString {
            append("Plain ")
            withStyle(
                SpanStyle(
                    fontWeight = FontWeight.Bold,
                    color = Color.Red,
                    background = Color.Yellow,
                    textDecoration = TextDecoration.Underline,
                ),
            ) { append("bold") }
            append(" and ")
            withLink(LinkAnnotation.Url("https://example.com/secret")) { append("a link") }
            append(" ")
            appendInlineContent("icon", "[icon]")
            append(" end")
        }

    private val inlineIcon =
        mapOf(
            "icon" to
                InlineTextContent(Placeholder(20.sp, 20.sp, PlaceholderVerticalAlign.Center)) {
                    Box(Modifier.size(20.dp).background(Color.Green).testTag("inlineBox"))
                },
        )

    @Test
    fun aTextHasItsSpansItsShadowAndItsInlineBoxes() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    BasicText(
                        richText(),
                        Modifier.testTag("rich"),
                        style = TextStyle(shadow = Shadow(Color.Blue, Offset(2f, 4f), 3f)),
                        inlineContent = inlineIcon,
                    )
                }
            }
            val root = read(host)
            val density = host.readings.last().density
            val rich = root.find("rich")
            // One U+FFFC stands for the text Compose keeps for the inline view and does not show.
            assertEquals("Plain bold and a link ￼ end", rich.props["text"])
            val spans = (rich.props["spans"] as List<*>).map { it as Map<*, *> }
            assertEquals(2, spans.size)
            assertEquals(6, spans[0]["start"])
            assertEquals(10, spans[0]["end"])
            assertEquals(
                mapOf<String, Any?>(
                    "color" to "#ff0000",
                    "fontWeight" to 700,
                    "textDecoration" to "underline",
                    "backgroundColor" to "#ffff00",
                ),
                spans[0]["style"],
            )
            assertEquals(15, spans[1]["start"])
            assertEquals(21, spans[1]["end"])
            assertEquals(true, spans[1]["link"])
            // A link's address is not recorded.
            assertFalse(json(root).contains("example.com"))
            val shadow = rich.style["textShadow"] as Map<*, *>
            assertEquals("#0000ff", shadow["color"])
            assertEquals(2 / density, shadow["offsetX"])
            assertEquals(4 / density, shadow["offsetY"])
            // Skia blurs with the radius as the standard deviation, and the format's blur is twice that.
            assertEquals(6 / density, shadow["blur"])
            val box = (rich.props["inline"] as List<*>).single() as Map<*, *>
            assertEquals(22, box["offset"])
            assertEquals(20.0, box["width"])
            assertEquals(20.0, box["height"])
            assertEquals("center", box["verticalAlign"])
            val held = (box["children"] as List<*>).single() as Map<*, *>
            assertEquals("inlineBox", held["identifier"])
            assertEquals("#00ff00", (held["style"] as Map<*, *>)["backgroundColor"])
            // The view is in its box, and a text holds no other wireframe.
            assertTrue((held["x"] as Double) < 1.0 && (held["y"] as Double) < 1.0)
            assertTrue(rich.children.isEmpty())
        }

    @Test
    fun aMaskedTextKeepsItsOffsetsOnlyWhileItKeepsItsLength() =
        reading(
            RecordOptions {
                maskTextFn = { text, _ -> if (text.startsWith("Plain")) "hidden" else "#".repeat(text.length) }
            },
        ) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicText(richText(), Modifier.testTag("shorter").rrMask(), inlineContent = inlineIcon)
                        BasicText(
                            buildAnnotatedString {
                                append("ab ")
                                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("cd") }
                            },
                            Modifier.testTag("same").rrMask(),
                        )
                    }
                }
            }
            val root = read(host)
            val shorter = root.find("shorter")
            assertEquals("hidden", shorter.props["text"])
            assertEquals(true, shorter.props["masked"])
            assertNull(shorter.props["lineBreaks"])
            assertNull(shorter.props["spans"])
            assertNull(shorter.props["inline"])
            assertFalse(json(root).contains("inlineBox"))
            val same = root.find("same")
            assertEquals("#####", same.props["text"])
            assertEquals(emptyList<Int>(), same.props["lineBreaks"])
            assertEquals(3, ((same.props["spans"] as List<*>).single() as Map<*, *>)["start"])
        }

    @Test
    fun theBuiltInMaskLeavesAnInlineBoxInPlace() =
        reading { host ->
            setContent {
                RRMobileRoot { BasicText(richText(), Modifier.testTag("rich").rrMask(), inlineContent = inlineIcon) }
            }
            val rich = read(host).find("rich")
            assertEquals("***** **** *** * **** ￼ ***", rich.props["text"])
            assertEquals(22, ((rich.props["inline"] as List<*>).single() as Map<*, *>)["offset"])
            assertEquals(2, (rich.props["spans"] as List<*>).size)
        }

    @Test
    fun aTextThatWasCutShortIsRecordedAsTheScreenShowedIt() =
        reading(RecordOptions { maskTextPatterns = listOf(Regex("lazy dog")) }) { host ->
            val styled =
                buildAnnotatedString {
                    append("The quick ")
                    withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("brown fox jumps over") }
                    append(" the ")
                    withStyle(SpanStyle(color = Color.Red)) { append("hazy cat") }
                }
            setContent {
                RRMobileRoot {
                    Column(Modifier.width(120.dp)) {
                        BasicText(
                            "The quick brown fox jumps over a fence and runs far away from here",
                            Modifier.testTag("end"),
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        BasicText(
                            "The quick brown fox jumps over a fence and runs far away from here",
                            Modifier.testTag("two"),
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                        )
                        BasicText(
                            "The quick brown fox jumps over a fence and runs far away from here",
                            Modifier.testTag("lines"),
                            maxLines = 2,
                        )
                        BasicText(styled, Modifier.testTag("styled"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                        BasicText("one\ntwo\nthree", Modifier.testTag("noWrap"), softWrap = false, maxLines = 2)
                        BasicText("Short", Modifier.testTag("whole"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                        // The words a pattern looks for are in the part the screen left out.
                        BasicText(long, Modifier.testTag("pattern"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }
            }
            val root = read(host)
            val end = root.find("end").props["text"] as String
            assertTrue(end.endsWith("…") && end.length < 30 && "The quick brown fox".startsWith(end.dropLast(1).take(8)), end)
            assertEquals(emptyList<Int>(), root.find("end").props["lineBreaks"])
            val two = root.find("two")
            assertTrue((two.props["text"] as String).endsWith("…"))
            assertEquals(1, (two.props["lineBreaks"] as List<*>).size)
            // With no ellipsis the text stops at the end of its last line.
            val lines = root.find("lines").props["text"] as String
            assertTrue(lines.length < 40 && "The quick brown fox jumps over a fence and runs far away from here".startsWith(lines), lines)
            // A span that reaches into what was left out ends at the ellipsis, and one that lies in it is dropped.
            val styledText = root.find("styled").props["text"] as String
            val spans = (root.find("styled").props["spans"] as List<*>).map { it as Map<*, *> }
            assertEquals(1, spans.size)
            assertEquals(10, spans[0]["start"])
            assertEquals(styledText.length - 1, spans[0]["end"])
            // A text that does not wrap breaks only at its newline characters.
            assertEquals("one\ntwo", root.find("noWrap").props["text"])
            assertEquals(listOf(4), root.find("noWrap").props["lineBreaks"])
            assertEquals("Short", root.find("whole").props["text"])
            val pattern = root.find("pattern")
            assertEquals(true, pattern.props["masked"])
            assertFalse((pattern.props["text"] as String).contains("quick"))
        }

    @Test
    fun aTextSizedToFitHasTheSizeItWasDrawnAt() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Box(Modifier.size(60.dp, 30.dp)) {
                            BasicText(
                                "Fit this text",
                                Modifier.testTag("fit"),
                                maxLines = 1,
                                autoSize = TextAutoSize.StepBased(minFontSize = 4.sp, maxFontSize = 40.sp),
                                style = TextStyle(fontSize = 30.sp),
                            )
                        }
                        BasicText("As written", Modifier.testTag("written"), style = TextStyle(fontSize = 30.sp))
                    }
                }
            }
            val root = read(host)
            val fitted = root.find("fit").style["fontSize"] as Double
            assertTrue(fitted > 4.0 && fitted < 20.0, "$fitted")
            assertEquals(30.0, root.find("written").style["fontSize"])
        }

    @Test
    fun aCutTextAndAnInlineViewMoveOffsets() {
        val cut = assertNotNull(TextCut.between("The quick brown fox", "The qui…"))
        assertEquals(7, cut.from)
        assertEquals(19, cut.to)
        assertEquals(3, cut.start(3))
        assertEquals(8, cut.start(10))
        assertEquals(7, cut.end(10))
        assertNull(TextCut.between("same", "same"))
        val middle = assertNotNull(TextCut.between("abcdefgh", "ab…gh"))
        assertEquals(5, middle.end(8))
        assertEquals(3, middle.start(6))
        val inline = InlineText(listOf(2 to 8))
        assertEquals("a ￼ b", inline.text("a [icon] b"))
        assertEquals(2, inline.start(2))
        assertEquals(3, inline.end(8))
        assertEquals(4, inline.start(9))
    }

    // ---- Images ----

    @Test
    fun anImageWithTheMarkerIsRecordedByItsAddress() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Image(
                            ColorPainter(Color.Red),
                            null,
                            Modifier.size(40.dp).testTag("photo").rrImageUrl("https://cdn.example.com/a.png?size=2"),
                        )
                        // An image library draws in a node of its own, which says nothing: the marker makes it an image.
                        Box(Modifier.size(40.dp).testTag("library").rrImageUrl("http://cdn.example.com/b.png"))
                        // Only an http or https address is recorded.
                        Image(ColorPainter(Color.Red), null, Modifier.size(40.dp).testTag("data").rrImageUrl("data:image/png;base64,AAAA"))
                        Box(Modifier.size(40.dp).testTag("file").rrImageUrl("file:///tmp/c.png"))
                        Image(ColorPainter(Color.Red), null, Modifier.size(40.dp).testTag("none").rrImageUrl(null))
                        Box(Modifier.size(40.dp).testTag("holder").rrImageUrl("https://cdn.example.com/d.png")) { Text("Over") }
                    }
                }
            }
            val root = read(host)
            val photo = root.find("photo")
            assertEquals("image", photo.type)
            assertEquals("https://cdn.example.com/a.png?size=2", photo.props["src"])
            assertEquals("image", root.find("library").type)
            assertEquals("http://cdn.example.com/b.png", root.find("library").props["src"])
            assertEquals("image", root.find("data").type)
            assertNull(root.find("data").props["src"])
            assertNull(root.find("none").props["src"])
            assertFalse(json(root).contains("base64") || json(root).contains("/tmp/"))
            // With children it is a view, with the image before them.
            val holder = root.find("holder")
            assertEquals("view", holder.type)
            assertEquals("image", holder.children[0].type)
            assertEquals("https://cdn.example.com/d.png", holder.children[0].props["src"])
            assertEquals(40.0, holder.children[0].width)
            assertEquals("Over", all(holder).single { it.type == "text" }.props["text"])
        }

    @Test
    fun theFunctionOfTheAppDecidesWhatAddressIsRecorded() {
        val asked = ArrayList<String>()
        val options =
            RecordOptions {
                transformImageUrlFn = { url, view ->
                    asked.add(url)
                    assertEquals(io.rrmobile.kmp.ViewKind.Image, view.kind)
                    if (url.contains("private")) null else url.substringBefore('?')
                }
            }
        reading(options) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Image(
                            ColorPainter(Color.Red),
                            null,
                            Modifier.size(40.dp).testTag("photo").rrImageUrl("https://cdn.example.com/a.png?token=abc"),
                        )
                        Image(
                            ColorPainter(Color.Red),
                            null,
                            Modifier.size(40.dp).testTag("private").rrImageUrl("https://cdn.example.com/private/b.png"),
                        )
                        Box(Modifier.rrBlock()) {
                            Image(ColorPainter(Color.Red), null, Modifier.size(40.dp).rrImageUrl("https://cdn.example.com/blocked.png"))
                        }
                    }
                }
            }
            val root = read(host)
            assertEquals("https://cdn.example.com/a.png", root.find("photo").props["src"])
            // The function kept the address back: a placeholder, and nothing about the image.
            val kept = root.find("private")
            assertEquals("placeholder", kept.type)
            assertEquals("image", kept.props["label"])
            assertNull(kept.props["src"])
            assertNull(kept.props["fit"])
            assertFalse(json(root).contains("token") || json(root).contains("private/b.png") || json(root).contains("blocked.png"))
            // An image inside a blocked node is never read, and the function is not asked about it.
            assertFalse(asked.any { it.contains("blocked") })
            assertTrue(asked.any { it.contains("token=abc") })
        }
    }

    // ---- Shapes ----

    @Test
    fun aShapeWhoseCornersDifferHasFourRadii() =
        reading { host ->
            val corners = RoundedCornerShape(topStart = 8.dp, bottomEnd = 4.dp)
            setContent {
                RRMobileRoot {
                    Column {
                        Box(Modifier.testTag("background").size(40.dp).background(Color.Red, corners))
                        Box(
                            Modifier
                                .testTag("gradient")
                                .size(40.dp)
                                .background(Brush.horizontalGradient(listOf(Color.Blue, Color.White)), corners),
                        )
                        Box(Modifier.testTag("border").size(40.dp).border(2.dp, Color.Blue, corners))
                        Box(
                            Modifier
                                .testTag("evenBorder")
                                .size(40.dp)
                                .border(1.dp, Brush.verticalGradient(listOf(Color.Green, Color.Black)), RoundedCornerShape(6.dp)),
                        )
                        Box(
                            Modifier
                                .testTag("clip")
                                .size(40.dp)
                                .clip(corners)
                                .background(Color.Red),
                        )
                    }
                }
            }
            val root = read(host)
            val radii = listOf(8.0, 0.0, 4.0, 0.0)
            assertEquals(radii, root.find("background").style["borderRadius"])
            assertEquals("#ff0000", root.find("background").style["backgroundColor"])
            assertEquals(radii, root.find("gradient").style["borderRadius"])
            assertEquals("linear", (root.find("gradient").style["backgroundGradient"] as Map<*, *>)["type"])
            val border = root.find("border")
            assertEquals(radii, border.style["borderRadius"])
            assertEquals(2.0, border.style["borderWidth"])
            assertEquals("#0000ff", border.style["borderColor"])
            val even = root.find("evenBorder")
            assertEquals(6.0, even.style["borderRadius"])
            assertEquals(1.0, even.style["borderWidth"])
            assertEquals("#00ff00", even.style["borderColor"])
            assertEquals(radii, root.find("clip").style["borderRadius"])
            assertEquals(true, root.find("clip").style["clip"])
        }

    @Test
    fun aShapeThatIsAPathIsARoundedRectangleWhenThePathIsOneAndARectangleOtherwise() =
        reading { host ->
            val triangle =
                GenericShape { size, _ ->
                    moveTo(0f, 0f)
                    lineTo(size.width, 0f)
                    lineTo(0f, size.height)
                    close()
                }
            val rounded = GenericShape { size, _ -> addRoundRect(RoundRect(0f, 0f, size.width, size.height, 6f, 6f)) }
            setContent {
                RRMobileRoot {
                    Column {
                        Box(Modifier.testTag("triangle").size(40.dp).background(Color.Red, triangle))
                        Box(Modifier.testTag("triangleBorder").size(40.dp).border(2.dp, Color.Blue, triangle))
                        Box(
                            Modifier
                                .testTag("triangleClip")
                                .size(40.dp)
                                .clip(triangle)
                                .background(Color.Red),
                        )
                        Box(Modifier.testTag("rounded").size(40.dp).background(Color.Red, rounded))
                        Box(
                            Modifier
                                .testTag("roundedClip")
                                .size(40.dp)
                                .clip(rounded)
                                .background(Color.Red),
                        )
                    }
                }
            }
            val root = read(host)
            val density = host.readings.last().density
            val triangleBox = root.find("triangle")
            assertEquals("view", triangleBox.type)
            assertEquals("#ff0000", triangleBox.style["backgroundColor"])
            assertNull(triangleBox.style["borderRadius"])
            assertEquals(40.0, triangleBox.width)
            assertEquals(2.0, root.find("triangleBorder").style["borderWidth"])
            assertNull(root.find("triangleBorder").style["borderRadius"])
            assertEquals(true, root.find("triangleClip").style["clip"])
            assertNull(root.find("triangleClip").style["borderRadius"])
            assertEquals(6 / density, root.find("rounded").style["borderRadius"])
            assertEquals(6 / density, root.find("roundedClip").style["borderRadius"])
        }

    // ---- Drawings made in code ----

    @Test
    fun aCanvasIsADrawingWithEveryShapeItDrew() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Canvas(Modifier.testTag("canvas").size(40.dp)) {
                        drawLine(Color.Black, Offset(0f, 0f), Offset(40f, 40f), strokeWidth = 2f)
                        drawLine(Color.Black, Offset(0f, 20f), Offset(40f, 20f))
                        drawLine(Brush.horizontalGradient(listOf(Color.Red, Color.Blue)), Offset(20f, 0f), Offset(20f, 40f))
                        drawOval(Color.Red, Offset(5f, 5f), Size(20f, 10f))
                        drawArc(Color.Blue, 0f, 90f, true, Offset(0f, 0f), Size(30f, 30f))
                        drawPath(
                            Path().apply {
                                moveTo(1f, 1f)
                                lineTo(9f, 1f)
                                lineTo(5f, 9f)
                                close()
                            },
                            Color.Magenta,
                            alpha = 0.5f,
                        )
                        drawCircle(Color.Black, 4f, style = Stroke(3f))
                    }
                }
            }
            val root = read(host)
            val scale = 1 / host.readings.last().density
            val canvas = root.find("canvas")
            assertEquals("image", canvas.type)
            assertEquals(40.0, canvas.drawing()["width"])
            assertEquals(40.0, canvas.drawing()["height"])
            val parts = canvas.drawing().parts()
            assertEquals(7, parts.size)
            assertTrue(parts.all { it["type"] == "path" })
            if (scale == 1.0) {
                // A slanted line is a line, as one along an axis is.
                assertEquals(
                    mapOf<String, Any?>("type" to "path", "d" to "M0 0L40 40", "stroke" to "#000000", "strokeWidth" to 2.0),
                    parts[0],
                )
                assertEquals(mapOf<String, Any?>("type" to "path", "d" to "M0 20L40 20", "stroke" to "#000000"), parts[1])
                // A gradient is recorded with its first color.
                assertEquals("#ff0000", parts[2]["stroke"])
                assertEquals("M5 10A10 5 0 1 0 25 10A10 5 0 1 0 5 10Z", parts[3]["d"])
                assertEquals("M15 15L30 15A15 15 0 0 1 15 30Z", parts[4]["d"])
                assertEquals("M1 1L9 1L5 9L1 1Z", parts[5]["d"])
                assertEquals("#ff00ff80", parts[5]["fill"])
                assertEquals(3.0, parts[6]["strokeWidth"])
                assertNull(parts[6]["fill"])
            }
            assertFalse(json(root).contains("\\u0000"))
        }

    @Test
    fun aDrawingThatWasTurnedResizedOrCutKeepsThat() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Canvas(Modifier.testTag("canvas").size(40.dp)) {
                        rotate(90f) {
                            drawRect(Color.Green, Offset(10f, 10f), Size(10f, 10f))
                            drawRect(Color.Red, Offset(0f, 0f), Size(5f, 5f))
                        }
                        scale(2f, pivot = Offset.Zero) { drawRect(Color.Blue, Offset(1f, 1f), Size(2f, 2f)) }
                        clipRect(0f, 0f, 20f, 20f) { drawCircle(Color.Black, 30f) }
                    }
                }
            }
            val root = read(host)
            val scale = 1 / host.readings.last().density
            val parts = root.find("canvas").drawing().parts()
            assertEquals(3, parts.size)
            // Shapes drawn under the same transform share its group.
            assertEquals("group", parts[0]["type"])
            assertEquals(listOf(0.0, 1.0, -1.0, 0.0, 40 * scale, 0.0), parts[0]["transform"])
            assertEquals(2, parts[0].parts().size)
            assertEquals(listOf(2.0, 0.0, 0.0, 2.0, 0.0, 0.0), parts[1]["transform"])
            assertEquals("#0000ff", parts[1].parts().single()["fill"])
            assertEquals("group", parts[2]["type"])
            if (scale == 1.0) assertEquals("M0 0L20 0L20 20L0 20Z", parts[2]["clip"])
            assertEquals("#000000", parts[2].parts().single()["fill"])
        }

    @Test
    fun whatIsDrawnBeforeTheContentIsBehindItAndWhatIsDrawnAfterIsOverIt() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Box(
                        Modifier.testTag("box").size(40.dp).drawWithContent {
                            drawRect(Color.Yellow)
                            drawContent()
                            drawCircle(Color.Black, 4f)
                        },
                    ) { Text("in") }
                }
            }
            val box = read(host).find("box")
            assertEquals("view", box.type)
            assertEquals(listOf("image", "text", "image"), box.children.map { it.type })
            assertEquals(
                "#ffff00",
                box.children[0]
                    .drawing()
                    .parts()
                    .single()["fill"],
            )
            assertEquals(
                "#000000",
                box.children[2]
                    .drawing()
                    .parts()
                    .single()["fill"],
            )
            assertEquals(40.0, box.children[2].width)
        }

    @Test
    fun aDrawingBuiltWithACacheIsRecordedAndOneOfOnlyATextOrABitmapIsAPlaceholder() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Box(
                            Modifier.testTag("cached").size(40.dp).drawWithCache {
                                val path =
                                    Path().apply {
                                        addOval(
                                            Rect(0f, 0f, size.width, size.height),
                                        )
                                    }
                                onDrawBehind { drawPath(path, Color.Red) }
                            },
                        )
                        val measurer = rememberTextMeasurer()
                        Canvas(Modifier.testTag("label").size(40.dp)) { drawText(measurer, "Hi") }
                        val bitmap = ImageBitmap(4, 4)
                        Canvas(Modifier.testTag("bitmap").size(40.dp)) { drawImage(bitmap) }
                        Canvas(Modifier.testTag("both").size(40.dp)) {
                            drawRect(Color.Red)
                            drawText(measurer, "Hi")
                            drawRect(Color.Blue)
                        }
                        Canvas(Modifier.testTag("nothing").size(40.dp)) {}
                    }
                }
            }
            val root = read(host)
            val cached = root.find("cached")
            assertEquals("image", cached.type)
            assertEquals("#ff0000", cached.drawing().parts().single()["fill"])
            // Nothing of it can be recorded: a placeholder says that something is drawn there.
            for (tag in listOf("label", "bitmap")) {
                assertEquals("placeholder", root.find(tag).type, tag)
                assertEquals("drawing", root.find(tag).props["label"], tag)
                assertEquals(40.0, root.find(tag).width)
            }
            // Drawing code that draws a text stops there in the reader's canvas: what it drew before is kept.
            assertEquals("image", root.find("both").type)
            assertEquals(
                "#ff0000",
                root
                    .find("both")
                    .drawing()
                    .parts()
                    .single()["fill"],
            )
            assertEquals("view", root.find("nothing").type)
            assertFalse(json(root).contains("\"Hi\""))
        }

    // ---- Controls ----

    @Test
    fun aCheckBoxAndARadioButtonHoldWhatTheyDraw() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Checkbox(true, {}, Modifier.testTag("check"))
                        RadioButton(true, {}, Modifier.testTag("radio"))
                        // With no callback Material says nothing about being a control: it is its drawing.
                        Checkbox(true, null, Modifier.testTag("mark"))
                    }
                }
            }
            val root = read(host)
            val check = root.find("check")
            assertEquals("checkbox", check.type)
            assertEquals(true, check.props["checked"])
            val look = check.children.single()
            assertEquals("image", look.type)
            assertEquals(0.0, look.x)
            assertEquals(check.width, look.width)
            assertNull(look.props["identifier"])
            // The box and the mark in it.
            assertTrue(look.drawing().parts().size >= 2)
            assertNull(check.props["vector"])
            val radio = root.find("radio")
            assertEquals("radio", radio.type)
            assertEquals("image", radio.children.single().type)
            assertEquals("image", root.find("mark").type)
            assertNotNull(root.find("mark").props["vector"])
        }

    @Test
    fun aRowThatIsAControlWithItsLabelKeepsTheRowAndMakesThePartThatDrawsTheControl() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Row(Modifier.testTag("row").toggleable(true, role = Role.Checkbox, onValueChange = {})) {
                            Checkbox(true, null)
                            Text("Remember me")
                        }
                        // Only its own box shows it: the control holds that box, so the replay draws it.
                        Box(
                            Modifier
                                .testTag("swatch")
                                .size(24.dp)
                                .background(Color.Red)
                                .toggleable(false, role = Role.Checkbox, onValueChange = {}),
                        )
                    }
                }
            }
            val root = read(host)
            val row = root.find("row")
            assertEquals("view", row.type)
            val control = all(row).single { it.type == "checkbox" }
            assertEquals(true, control.props["checked"])
            assertEquals("image", control.children.single().type)
            assertEquals("Remember me", all(row).single { it.type == "text" }.props["text"])
            val swatch = root.find("swatch")
            assertEquals("checkbox", swatch.type)
            assertEquals(false, swatch.props["checked"])
            assertNull(swatch.style["backgroundColor"])
            assertEquals("#ff0000", swatch.children.single().style["backgroundColor"])
            assertEquals(24.0, swatch.children.single().width)
        }

    @Test
    fun aRangeSliderIsTwoSlidersAndItsTrackADrawing() =
        reading { host ->
            setContent {
                RRMobileRoot { RangeSlider(0.2f..0.8f, {}, Modifier.testTag("range").width(300.dp)) }
            }
            val range = read(host).find("range")
            assertEquals("view", range.type)
            val sliders = all(range).filter { it.type == "slider" }
            assertEquals(listOf<Any?>(0.2, 0.8), sliders.map { it.props["value"] })
            // Each holds its thumb, which is a background.
            for (slider in sliders) assertTrue(all(slider).any { it !== slider && it.style["backgroundColor"] != null })
            // The track is a drawing of the view around them, before them.
            val track = range.children[0]
            assertEquals("image", track.type)
            assertTrue(track.drawing().parts().size >= 3)
            assertTrue(sliders[0].x < sliders[1].x)
        }

    @Test
    fun aProgressIndicatorHoldsWhatItDrawsAndKeepsItWhileOnlyItsAnimationMoves() {
        var now = 0L
        ReaderClock.now = { now }
        try {
            reading { host ->
                var amount by mutableStateOf(0.4f)
                // Something else on the screen changes, so the screen is read again.
                var tick by mutableStateOf(0)
                setContent {
                    RRMobileRoot {
                        Column {
                            Text("Tick $tick", Modifier.testTag("tick"))
                            CircularProgressIndicator(Modifier.testTag("spinner"))
                            LinearProgressIndicator({ amount }, Modifier.testTag("bar").width(200.dp))
                        }
                    }
                }

                fun Wireframe.look(): Wireframe = find("spinner").children.single()
                val first = read(host)
                val spinner = first.find("spinner")
                assertEquals("progress", spinner.type)
                assertEquals("circular", spinner.props["shape"])
                assertNull(spinner.props["value"])
                assertEquals("image", first.look().type)
                assertTrue(
                    first
                        .look()
                        .drawing()
                        .parts()
                        .isNotEmpty(),
                )
                assertEquals(0.4, first.find("bar").props["value"])
                assertEquals("linear", first.find("bar").props["shape"])
                assertTrue(
                    first
                        .find("bar")
                        .children
                        .single()
                        .drawing()
                        .parts()
                        .size >= 2,
                )

                // Its animation moved, and half a second passed: the frame is kept, and nothing changed.
                now = 500
                tick = 1
                val second = read(host)
                assertEquals("Tick 1", second.find("tick").props["text"])
                assertSame(first.look(), second.look())
                // Only the text changed.
                val changes = Differ.diff(first, second)
                assertTrue(changes.adds.isEmpty() && changes.removes.isEmpty())
                assertTrue(changes.attributes.all { it["id"] == second.find("tick").id }, "${changes.attributes}")

                // A second after it appeared it is read once more.
                now = 1100
                tick = 2
                val third = read(host)
                assertEquals("Tick 2", third.find("tick").props["text"])
                assertNotSame(first.look(), third.look())
                assertEquals(first.find("spinner").id, third.find("spinner").id)
                assertEquals(first.look().id, third.look().id)
                now = 60_000
                tick = 3
                val fourth = read(host)
                assertEquals("Tick 3", fourth.find("tick").props["text"])
                assertSame(third.look(), fourth.look())
                assertSame(third.find("bar").children.single(), fourth.find("bar").children.single())

                // A new value is read at once.
                amount = 0.9f
                val fifth = read(host)
                assertEquals(0.9, fifth.find("bar").props["value"])
                assertNotSame(fourth.find("bar").children.single(), fifth.find("bar").children.single())
                assertSame(fourth.look(), fifth.look())
                assertEquals(fourth.find("bar").id, fifth.find("bar").id)
            }
        } finally {
            ReaderClock.reset()
        }
    }
}
