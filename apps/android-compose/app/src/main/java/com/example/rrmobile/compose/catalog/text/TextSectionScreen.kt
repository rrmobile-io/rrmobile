@file:Suppress("DEPRECATION") // TXT-13 shows the deprecated ClickableText on purpose.

package com.example.rrmobile.compose.catalog.text

import androidx.compose.foundation.basicMarquee
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.ClickableText
import androidx.compose.foundation.text.InlineTextContent
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.text.appendInlineContent
import androidx.compose.foundation.text.selection.DisableSelection
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ProvideTextStyle
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.ParagraphStyle
import androidx.compose.ui.text.Placeholder
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.BaselineShift
import androidx.compose.ui.text.style.Hyphens
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextIndent
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.ui.components.AppTopBar

private const val LongText =
    "The court sneaker returns in full-grain leather with a stitched cupsole, " +
        "a padded collar and waxed cotton laces. Made in small batches, numbered by hand."

/** Catalog section TXT: every way Compose shows text. Rows TXT-01 to TXT-13. */
@Composable
fun TextSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = "Text", onOpenSettings = onOpenSettings, onBack = onBack) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .testTag("TXT"),
        ) {
            TypeScale()
            HorizontalDivider()
            Overflow()
            HorizontalDivider()
            AutoSize()
            HorizontalDivider()
            Annotated()
            HorizontalDivider()
            Links()
            HorizontalDivider()
            InlineContent()
            HorizontalDivider()
            Basic()
            HorizontalDivider()
            Selection()
            HorizontalDivider()
            Marquee()
            HorizontalDivider()
            FontsAndScripts()
            HorizontalDivider()
            InheritedStyle()
            HorizontalDivider()
            Decoration()
            HorizontalDivider()
            DeprecatedClickableText()
        }
    }
}

@Composable
private fun TypeScale() {
    Element(id = "TXT-01", title = "Text: type scale, color, alignment") {
        val type = MaterialTheme.typography
        val styles = listOf(
            "displayLarge" to type.displayLarge,
            "displayMedium" to type.displayMedium,
            "displaySmall" to type.displaySmall,
            "headlineLarge" to type.headlineLarge,
            "headlineMedium" to type.headlineMedium,
            "headlineSmall" to type.headlineSmall,
            "titleLarge" to type.titleLarge,
            "titleMedium" to type.titleMedium,
            "titleSmall" to type.titleSmall,
            "bodyLarge" to type.bodyLarge,
            "bodyMedium" to type.bodyMedium,
            "bodySmall" to type.bodySmall,
            "labelLarge" to type.labelLarge,
            "labelMedium" to type.labelMedium,
            "labelSmall" to type.labelSmall,
        )
        styles.forEach { (name, style) ->
            Text(text = name, style = style, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }

        Caption(text = "Colors")
        Text(text = "Primary", color = MaterialTheme.colorScheme.primary)
        Text(text = "Accent", color = MaterialTheme.colorScheme.tertiary)
        Text(text = "Muted", color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(text = "Error", color = MaterialTheme.colorScheme.error)

        Caption(text = "Alignment")
        Text(text = "Start", modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Start)
        Text(text = "Center", modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
        Text(text = "End", modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.End)
        Text(text = LongText, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Justify)
    }
}

@Composable
private fun Overflow() {
    Element(id = "TXT-02", title = "Text: overflow and wrapping") {
        Caption(text = "One line, ellipsis at the end")
        Text(text = LongText, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Caption(text = "One line, ellipsis at the start")
        Text(text = LongText, maxLines = 1, overflow = TextOverflow.StartEllipsis)
        Caption(text = "One line, ellipsis in the middle")
        Text(text = LongText, maxLines = 1, overflow = TextOverflow.MiddleEllipsis)
        Caption(text = "Two lines, ellipsis")
        Text(text = LongText, maxLines = 2, overflow = TextOverflow.Ellipsis)
        Caption(text = "No soft wrap, clipped")
        Text(text = LongText, softWrap = false, overflow = TextOverflow.Clip)
        Caption(text = "Full paragraph")
        Text(text = LongText)
    }
}

@Composable
private fun AutoSize() {
    Element(
        id = "TXT-03",
        title = "Text: auto size",
        note = "The same sentence shrinks to fit a wide box and a narrow box.",
    ) {
        val autoSize = TextAutoSize.StepBased(minFontSize = 8.sp, maxFontSize = 40.sp, stepSize = 1.sp)
        val outline = MaterialTheme.colorScheme.outlineVariant
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(56.dp)
                .border(width = 1.dp, color = outline),
        ) {
            Text(text = "Sized to fit", maxLines = 1, autoSize = autoSize)
        }
        Box(
            modifier = Modifier
                .padding(top = 8.dp)
                .width(120.dp)
                .height(56.dp)
                .border(width = 1.dp, color = outline),
        ) {
            Text(text = "Sized to fit", maxLines = 1, autoSize = autoSize)
        }
    }
}

@Composable
private fun Annotated() {
    Element(id = "TXT-04", title = "Text: several styles in one string") {
        val accent = MaterialTheme.colorScheme.tertiary
        val highlight = MaterialTheme.colorScheme.tertiaryContainer
        val text = buildAnnotatedString {
            append("Normal, ")
            withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("bold") }
            append(", ")
            withStyle(SpanStyle(fontStyle = FontStyle.Italic)) { append("italic") }
            append(", ")
            withStyle(SpanStyle(color = accent)) { append("colored") }
            append(", ")
            withStyle(SpanStyle(background = highlight)) { append("highlighted") }
            append(", ")
            withStyle(SpanStyle(textDecoration = TextDecoration.Underline)) { append("underlined") }
            append(", ")
            withStyle(SpanStyle(textDecoration = TextDecoration.LineThrough)) { append("struck through") }
            append(", x")
            withStyle(SpanStyle(baselineShift = BaselineShift.Superscript, fontSize = 10.sp)) { append("2") }
            append(" and H")
            withStyle(SpanStyle(baselineShift = BaselineShift.Subscript, fontSize = 10.sp)) { append("2") }
            append("O.")
            withStyle(ParagraphStyle(textAlign = TextAlign.End, lineHeight = 28.sp)) {
                append("A second paragraph, aligned to the end with its own line height.")
            }
        }
        Text(text = text)
    }
}

@Composable
private fun Links() {
    Element(
        id = "TXT-05",
        title = "Text: links",
        note = "Tapping a link updates the line below. Nothing is opened.",
    ) {
        var lastTap by remember { mutableStateOf("Nothing tapped yet") }
        val linkStyles = TextLinkStyles(
            style = SpanStyle(
                color = MaterialTheme.colorScheme.tertiary,
                textDecoration = TextDecoration.Underline,
            ),
        )
        val text = buildAnnotatedString {
            append("Read the ")
            withLink(
                LinkAnnotation.Url(
                    url = "https://example.com/size-guide",
                    styles = linkStyles,
                    linkInteractionListener = { lastTap = "Tapped the URL link: size guide" },
                ),
            ) {
                append("size guide")
            }
            append(" or the ")
            withLink(
                LinkAnnotation.Clickable(
                    tag = "returns",
                    styles = linkStyles,
                    linkInteractionListener = { lastTap = "Tapped the clickable link: returns policy" },
                ),
            ) {
                append("returns policy")
            }
            append(".")
        }
        Text(text = text)
        Caption(text = lastTap)
    }
}

@Composable
private fun InlineContent() {
    Element(id = "TXT-06", title = "Text: inline content") {
        val inlineId = "icon"
        val text = buildAnnotatedString {
            append("Adjust your fit ")
            appendInlineContent(inlineId, "[icon]")
            append(" in settings at any time.")
        }
        val tint = MaterialTheme.colorScheme.tertiary
        val inlineContent = mapOf(
            inlineId to InlineTextContent(
                placeholder = Placeholder(
                    width = 20.sp,
                    height = 20.sp,
                    placeholderVerticalAlign = PlaceholderVerticalAlign.Center,
                ),
            ) {
                Icon(
                    painter = painterResource(R.drawable.ic_tune),
                    contentDescription = null,
                    tint = tint,
                )
            },
        )
        Text(text = text, inlineContent = inlineContent)
    }
}

@Composable
private fun Basic() {
    Element(
        id = "TXT-07",
        title = "BasicText",
        note = "Text from the foundation library, with no Material wrapper.",
    ) {
        BasicText(
            text = "Plain BasicText",
            style = TextStyle(color = MaterialTheme.colorScheme.onSurface, fontSize = 16.sp),
        )
        BasicText(
            text = "Styled BasicText",
            style = TextStyle(
                color = MaterialTheme.colorScheme.tertiary,
                fontSize = 22.sp,
                fontWeight = FontWeight.Bold,
            ),
        )
    }
}

@Composable
private fun Selection() {
    Element(
        id = "TXT-08",
        title = "SelectionContainer, DisableSelection",
        note = "Long-press to select. The handles and the copy toolbar are separate windows.",
    ) {
        SelectionContainer {
            Column {
                Text(text = "This line can be selected.")
                DisableSelection {
                    Text(text = "This line cannot be selected.")
                }
                Text(text = "This line can be selected again.")
            }
        }
    }
}

@Composable
private fun Marquee() {
    Element(id = "TXT-09", title = "Modifier.basicMarquee") {
        Text(
            text = "Free delivery over 80. Free returns within 30 days. New drops every Friday. $LongText",
            maxLines = 1,
            modifier = Modifier
                .fillMaxWidth()
                .basicMarquee(iterations = Int.MAX_VALUE),
        )
    }
}

@Composable
private fun FontsAndScripts() {
    Element(
        id = "TXT-10",
        title = "Fonts and scripts",
        note = "System font families for now. A bundled custom font and a variable font need font files " +
            "and arrive in a later batch.",
    ) {
        Caption(text = "Font families")
        Text(text = "Default family", fontFamily = FontFamily.Default)
        Text(text = "Sans-serif family", fontFamily = FontFamily.SansSerif)
        Text(text = "Serif family", fontFamily = FontFamily.Serif)
        Text(text = "Monospace family", fontFamily = FontFamily.Monospace)
        Text(text = "Cursive family", fontFamily = FontFamily.Cursive)

        Caption(text = "Emoji")
        Text(text = "New in: 👟 🧢 🧦 🔥 ✅")

        Caption(text = "Right-to-left scripts")
        Text(text = "مرحبا بك في المتجر")
        Text(text = "ברוכים הבאים לחנות")
        Caption(text = "Mixed directions in one line")
        Text(text = "Size 42 מידה and مقاس 42 in stock")

        Caption(text = "Chinese, Japanese, Korean")
        Text(text = "运动鞋 / スニーカー / 운동화")
    }
}

@Composable
private fun InheritedStyle() {
    Element(
        id = "TXT-11",
        title = "Inherited style",
        note = "The text below sets no style or color. Both come from its parents.",
    ) {
        ProvideTextStyle(value = MaterialTheme.typography.titleLarge) {
            CompositionLocalProvider(LocalContentColor provides MaterialTheme.colorScheme.tertiary) {
                Text(text = "Styled by ProvideTextStyle and LocalContentColor")
            }
        }
    }
}

@Composable
private fun Decoration() {
    Element(id = "TXT-12", title = "Text decoration") {
        val headline = MaterialTheme.typography.headlineMedium
        val body = MaterialTheme.typography.bodyLarge
        val accent = MaterialTheme.colorScheme.tertiary
        val ink = MaterialTheme.colorScheme.onSurface

        Caption(text = "Shadow")
        Text(
            text = "Drop shadow",
            style = headline.copy(
                shadow = Shadow(color = accent, offset = Offset(4f, 4f), blurRadius = 8f),
            ),
        )
        Caption(text = "Letter spacing")
        Text(text = "WIDE TRACKING", style = body.copy(letterSpacing = 6.sp))
        Caption(text = "Line height")
        Text(text = LongText, style = body.copy(lineHeight = 34.sp))
        Caption(text = "First-line indent")
        Text(text = LongText, style = body.copy(textIndent = TextIndent(firstLine = 28.sp)))
        Caption(text = "Hyphenation in a narrow column")
        Text(
            text = "Internationally manufactured lightweight weatherproof outerwear",
            modifier = Modifier.width(160.dp),
            style = body.copy(hyphens = Hyphens.Auto, lineBreak = LineBreak.Paragraph),
        )
        Caption(text = "Gradient brush")
        Text(
            text = "Gradient text",
            style = headline.copy(brush = Brush.linearGradient(colors = listOf(accent, ink))),
        )
    }
}

@Composable
private fun DeprecatedClickableText() {
    Element(
        id = "TXT-13",
        title = "ClickableText (deprecated)",
        note = "Replaced by links in text (TXT-05), but older apps still use it.",
    ) {
        var lastOffset by remember { mutableStateOf(-1) }
        ClickableText(
            text = AnnotatedString("Tap anywhere on this sentence."),
            style = TextStyle(color = MaterialTheme.colorScheme.onSurface, fontSize = 16.sp),
            onClick = { offset -> lastOffset = offset },
        )
        Caption(text = if (lastOffset < 0) "Not tapped yet" else "Tapped at character $lastOffset")
    }
}
