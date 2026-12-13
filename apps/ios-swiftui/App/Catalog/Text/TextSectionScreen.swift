import SwiftUI

private let longText =
    "The court sneaker returns in full-grain leather with a stitched cupsole, "
    + "a padded collar and waxed cotton laces. Made in small batches, numbered by hand."

/// Catalog section TXT: every way SwiftUI shows text.
/// Rows TXT-01 to TXT-13 are shared with Android; TXT-51 to TXT-56 exist in SwiftUI only.
struct TextSectionScreen: View {
    var body: some View {
        SectionPage(title: "Text", code: "TXT") {
            TypeScale()
            Truncation()
            ShrinkToFit()
            Attributed()
            Links()
            InlineContent()
            Selection()
            FontsAndScripts()
            InheritedStyle()
            Decoration()
            DeprecatedText()
            SelfUpdatingText()
            Labels()
            Redaction()
            CustomRenderer()
            ScaledSizes()
            LocalizedText()
        }
    }
}

// MARK: - TXT-01

private struct TypeScale: View {
    private let systemStyles: [(String, Font)] = [
        ("largeTitle", .largeTitle), ("title", .title), ("title2", .title2), ("title3", .title3),
        ("headline", .headline), ("body", .body), ("callout", .callout), ("subheadline", .subheadline),
        ("footnote", .footnote), ("caption", .caption), ("caption2", .caption2),
    ]

    var body: some View {
        Element(id: "TXT-01", title: "Text: type scale, color, alignment") {
            Caption("The system's text styles")
            ForEach(systemStyles, id: \.0) { name, font in
                Text(name).font(font).lineLimit(1)
            }
            Caption("The app's own scale")
            ForEach(AppTextStyle.allCases, id: \.self) { style in
                Text(style.rawValue).appFont(style).lineLimit(1)
            }
            Caption("Colors")
            Text("Primary").foregroundStyle(Theme.primary)
            Text("Accent").foregroundStyle(Theme.accent)
            Text("Muted").foregroundStyle(Theme.onSurfaceVariant)
            Text("Error").foregroundStyle(Theme.error)
            Caption("Alignment")
            Text("Leading").frame(maxWidth: .infinity, alignment: .leading)
            Text("Center").frame(maxWidth: .infinity, alignment: .center)
            Text("Trailing").frame(maxWidth: .infinity, alignment: .trailing)
            Caption("A paragraph aligned to the center, then to the trailing edge")
            Text(longText).multilineTextAlignment(.center)
            Text(longText).multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - TXT-02

private struct Truncation: View {
    var body: some View {
        Element(id: "TXT-02", title: "Text: truncation and wrapping") {
            Caption("One line, cut at the end")
            Text(longText).lineLimit(1).truncationMode(.tail)
            Caption("One line, cut at the start")
            Text(longText).lineLimit(1).truncationMode(.head)
            Caption("One line, cut in the middle")
            Text(longText).lineLimit(1).truncationMode(.middle)
            Caption("Two lines")
            Text(longText).lineLimit(2)
            Caption("Room kept for three lines, with one line of text")
            Text("One line.")
                .lineLimit(3, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .border(Theme.outlineVariant)
            Caption("No wrapping, clipped by its box")
            // minWidth 0 matters: without it the frame is as wide as the unwrapped sentence,
            // and the whole page becomes that wide.
            Text(longText)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .clipped()
            Caption("Full paragraph")
            Text(longText)
        }
    }
}

// MARK: - TXT-03

private struct ShrinkToFit: View {
    var body: some View {
        Element(
            id: "TXT-03",
            title: "Text that shrinks to fit",
            note: "The same sentence at 40 points shrinks to fit a wide box and a narrow box."
        ) {
            Caption("minimumScaleFactor")
            fitted.frame(maxWidth: .infinity, alignment: .leading).frame(height: 56).border(Theme.outlineVariant)
            fitted.frame(width: 120, height: 56, alignment: .leading).border(Theme.outlineVariant)
            Caption("allowsTightening: the letters move closer before the text is cut")
            Text("Tightened to fit the box")
                .lineLimit(1)
                .allowsTightening(true)
                .frame(width: 170, alignment: .leading)
                .border(Theme.outlineVariant)
            Text("Tightened to fit the box")
                .lineLimit(1)
                .allowsTightening(false)
                .frame(width: 170, alignment: .leading)
                .border(Theme.outlineVariant)
        }
    }

    private var fitted: some View {
        Text("Sized to fit")
            .font(.system(size: 40))
            .lineLimit(1)
            .minimumScaleFactor(0.2)
    }
}

// MARK: - TXT-04

private struct Attributed: View {
    var body: some View {
        Element(id: "TXT-04", title: "Text: several styles in one string") {
            Caption("AttributedString")
            Text(attributed)
            Caption("Markdown in a string literal")
            Text("Normal, **bold**, *italic*, ~~struck through~~ and `code`.")
            Caption("Text inside text")
            Text("Total \(Text("129.00").bold().foregroundStyle(Theme.accent)) today, \(Text("was 159.00").strikethrough()).")
        }
    }

    private var attributed: AttributedString {
        var result = AttributedString("Normal, ")
        func add(_ text: String, _ change: (inout AttributedString) -> Void) {
            var part = AttributedString(text)
            change(&part)
            result += part
        }
        add("bold") { $0.font = .body.bold() }
        result += AttributedString(", ")
        add("italic") { $0.font = .body.italic() }
        result += AttributedString(", ")
        add("colored") { $0.foregroundColor = Theme.accent }
        result += AttributedString(", ")
        add("highlighted") { $0.backgroundColor = Theme.accentContainer }
        result += AttributedString(", ")
        add("underlined") { $0.underlineStyle = .single }
        result += AttributedString(", ")
        add("struck through") { $0.strikethroughStyle = .single }
        result += AttributedString(", x")
        add("2") {
            $0.font = .caption2
            $0.baselineOffset = 6
        }
        result += AttributedString(" and H")
        add("2") {
            $0.font = .caption2
            $0.baselineOffset = -4
        }
        result += AttributedString("O.")
        return result
    }
}

// MARK: - TXT-05

private struct Links: View {
    @State private var lastTap = "Nothing tapped yet"

    var body: some View {
        Element(
            id: "TXT-05",
            title: "Text: links",
            note: "Tapping a link updates the line below. Nothing is opened."
        ) {
            Group {
                Caption("Markdown links")
                Text("Read the [size guide](https://example.com/size-guide) or the [returns policy](https://example.com/returns).")
                Caption("A link attribute in an AttributedString")
                Text(attributedLink)
                Caption("Link")
                // The page sets a foreground style, and a Link follows that before the tint.
                Link("Delivery times", destination: URL(string: "https://example.com/delivery")!)
                    .foregroundStyle(Theme.accent)
            }
            .tint(Theme.accent)
            .environment(\.openURL, OpenURLAction { url in
                lastTap = "Tapped the link to \(url.lastPathComponent)"
                return .handled
            })
            Caption(lastTap)
        }
    }

    private var attributedLink: AttributedString {
        var text = AttributedString("Questions? Open the ")
        var link = AttributedString("help center")
        link.link = URL(string: "https://example.com/help")
        link.underlineStyle = .single
        text += link
        text += AttributedString(".")
        return text
    }
}

// MARK: - TXT-06

private struct InlineContent: View {
    var body: some View {
        Element(id: "TXT-06", title: "Text: inline content") {
            Text("Adjust your fit \(Image(systemName: "slider.horizontal.3")) in settings at any time.")
            Text("Rated \(Image(systemName: "star.fill")) 4.8 by 212 people.")
                .foregroundStyle(Theme.accent)
        }
    }
}

// MARK: - TXT-08

private struct Selection: View {
    var body: some View {
        Element(
            id: "TXT-08",
            title: "textSelection",
            note: "Long-press to select. The handles and the edit menu are drawn outside the page."
        ) {
            VStack(alignment: .leading, spacing: 4) {
                Text("This line can be selected.")
                Text("This line cannot be selected.")
                    .textSelection(.disabled)
                Text("This line can be selected again.")
            }
            .textSelection(.enabled)
        }
    }
}

// MARK: - TXT-10

private struct FontsAndScripts: View {
    var body: some View {
        Element(
            id: "TXT-10",
            title: "Fonts and scripts",
            note: "The system's font designs and widths. No font file is bundled yet."
        ) {
            Caption("Font designs")
            Text("Default design").fontDesign(.default)
            Text("Serif design").fontDesign(.serif)
            Text("Rounded design").fontDesign(.rounded)
            Text("Monospaced design").fontDesign(.monospaced)
            Caption("Font widths")
            Text("Compressed width").fontWidth(.compressed)
            Text("Condensed width").fontWidth(.condensed)
            Text("Standard width").fontWidth(.standard)
            Text("Expanded width").fontWidth(.expanded)
            Caption("Emoji")
            Text("New in: 👟 🧢 🧦 🔥 ✅")
            Caption("Right-to-left scripts")
            Text("مرحبا بك في المتجر")
            Text("ברוכים הבאים לחנות")
            Caption("Mixed directions in one line")
            Text("Size 42 מידה and مقاس 42 in stock")
            Caption("Chinese, Japanese, Korean")
            Text("运动鞋 / スニーカー / 운동화")
        }
    }
}

// MARK: - TXT-11

private struct InheritedStyle: View {
    var body: some View {
        Element(
            id: "TXT-11",
            title: "Inherited style",
            note: "The texts below set no font or color. Both come from the stack around them."
        ) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Styled by font and foregroundStyle")
                Text("set on the container")
            }
            .font(.title2.weight(.bold))
            .foregroundStyle(Theme.accent)
        }
    }
}

// MARK: - TXT-12

private struct Decoration: View {
    var body: some View {
        Element(id: "TXT-12", title: "Text decoration") {
            Caption("Shadow")
            Text("Drop shadow")
                .appFont(.headlineMedium)
                .shadow(color: Theme.accent, radius: 3, x: 3, y: 3)
            Caption("Tracking: space added after every letter")
            Text("WIDE TRACKING").tracking(6)
            Caption("Kerning: space added between letters, ligatures kept")
            Text("Wide kerning, office").kerning(4)
            Caption("Line spacing")
            Text(longText).lineSpacing(12)
            Caption("Baseline offset")
            Text("\(Text("Raised").baselineOffset(8)) level \(Text("lowered").baselineOffset(-8))")
            Caption("Underline and strikethrough with a pattern and a color")
            Text("Dashed underline").underline(pattern: .dash, color: Theme.accent)
            Text("Dotted strikethrough").strikethrough(pattern: .dot, color: Theme.error)
            Caption("Text case")
            Text("Made uppercase by textCase").textCase(.uppercase)
            Caption("Monospaced digits: both rows have the same width")
            Text("1111.11").monospacedDigit().border(Theme.outlineVariant)
            Text("9080.56").monospacedDigit().border(Theme.outlineVariant)
            Caption("Gradient")
            Text("Gradient text")
                .appFont(.headlineMedium)
                .foregroundStyle(LinearGradient(colors: [Theme.accent, Theme.onSurface], startPoint: .leading, endPoint: .trailing))
        }
    }
}

// MARK: - TXT-13

private struct DeprecatedText: View {
    var body: some View {
        Element(
            id: "TXT-13",
            title: "Deprecated text APIs",
            note: "Joining texts with + is deprecated since iOS 26, and foregroundColor is on its way out. Older apps still use both."
        ) {
            Caption("Text + Text")
            Text("Joined ") + Text("with a plus sign").bold() + Text(".")
            Caption("foregroundColor")
            Text("Colored with foregroundColor").foregroundColor(Theme.accent)
        }
    }
}

// MARK: - TXT-51

private struct SelfUpdatingText: View {
    private let opened = Date.now
    private let sale = Date.now...Date.now.addingTimeInterval(15 * 60)

    var body: some View {
        Element(
            id: "TXT-51",
            title: "Text that updates by itself",
            note: "The first three lines change every second. No state of the app changes: SwiftUI redraws them."
        ) {
            Caption("A timer since this page opened")
            Text(opened, style: .timer).monospacedDigit()
            Caption("A relative date")
            Text(opened, style: .relative)
            Caption("A countdown over an interval")
            Text(timerInterval: sale, countsDown: true).monospacedDigit()
            Caption("Formatted values")
            Text(1234567.891, format: .number)
            Text(129.5, format: .currency(code: "EUR"))
            Text(0.25, format: .percent)
            Text(Date(timeIntervalSince1970: 1_797_000_000), format: .dateTime.day().month(.wide).year())
            Text(["S", "M", "L"], format: .list(type: .and))
            Text(Measurement(value: 1.2, unit: UnitMass.kilograms), format: .measurement(width: .wide))
        }
    }
}

// MARK: - TXT-52

private struct Labels: View {
    var body: some View {
        Element(id: "TXT-52", title: "Label") {
            Caption("Title and icon")
            Label("Free delivery", systemImage: "shippingbox").labelStyle(.titleAndIcon)
            Caption("Icon only")
            Label("Free delivery", systemImage: "shippingbox").labelStyle(.iconOnly)
            Caption("Title only")
            Label("Free delivery", systemImage: "shippingbox").labelStyle(.titleOnly)
            Caption("A custom label style: the icon above the title")
            Label("Free delivery", systemImage: "shippingbox").labelStyle(StackedLabelStyle())
            Caption("A label with views of its own")
            Label {
                Text("Returns within 30 days").appFont(.titleSmall)
            } icon: {
                Circle().fill(Theme.accent).frame(width: 12, height: 12)
            }
        }
    }
}

private struct StackedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 4) {
            configuration.icon.font(.title2)
            configuration.title.font(.caption)
        }
    }
}

// MARK: - TXT-53

private struct Redaction: View {
    @State private var hidden = true

    var body: some View {
        Element(
            id: "TXT-53",
            title: "redacted and privacySensitive",
            note: "SwiftUI draws the text as bars. The text is still in the view."
        ) {
            Toggle("Redact", isOn: $hidden)
                .accessibilityIdentifier("TXT-53-toggle")
            Caption("redacted(reason: .placeholder)")
            VStack(alignment: .leading, spacing: 4) {
                Text("Wool overshirt").appFont(.titleMedium)
                Text("Brushed wool, two chest pockets, horn buttons.")
                Text("Shown anyway: unredacted").unredacted()
            }
            .redacted(reason: hidden ? .placeholder : [])
            Caption("privacySensitive, with redacted(reason: .privacy)")
            VStack(alignment: .leading, spacing: 4) {
                Text("Card ending in")
                Text("4242").privacySensitive()
            }
            .redacted(reason: hidden ? .privacy : [])
        }
    }
}

// MARK: - TXT-54

private struct CustomRenderer: View {
    var body: some View {
        Element(
            id: "TXT-54",
            title: "TextRenderer",
            note: "The app draws each line itself: every other line is faded and moved to the side."
        ) {
            if #available(iOS 18.0, *) {
                Text(longText).textRenderer(SteppedLinesRenderer())
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

@available(iOS 18.0, *)
private nonisolated struct SteppedLinesRenderer: TextRenderer {
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for (index, line) in layout.enumerated() {
            var copy = context
            if !index.isMultiple(of: 2) {
                copy.opacity = 0.45
                copy.translateBy(x: 12, y: 0)
            }
            copy.draw(line)
        }
    }
}

// MARK: - TXT-55

private struct ScaledSizes: View {
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 24

    var body: some View {
        Element(
            id: "TXT-55",
            title: "Sizes that follow the text size",
            note: "Change the text size in the settings panel and watch these rows."
        ) {
            Caption("@ScaledMetric: the square grows with the body text")
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.accent)
                    .frame(width: iconSize, height: iconSize)
                Text("Body text beside a scaled square")
            }
            Caption("dynamicTypeSize with a limit: never larger than extra large")
            Text("Limited text").dynamicTypeSize(...DynamicTypeSize.xLarge)
            Caption("textScale: a secondary text inside a line")
            Text("129.00 \(Text("EUR").textScale(.secondary))")
        }
    }
}

// MARK: - TXT-56

private struct LocalizedText: View {
    @State private var count = 1

    var body: some View {
        Element(
            id: "TXT-56",
            title: "Localized text",
            note: "The view names a key; the string comes from the app's string catalog."
        ) {
            Caption("One key in three languages")
            Text("txt56.welcome")
            Text("txt56.welcome").environment(\.locale, Locale(identifier: "es"))
            Text("txt56.welcome")
                .environment(\.locale, Locale(identifier: "ar"))
                .frame(maxWidth: .infinity, alignment: .leading)
            Caption("Grammar agreement: the noun follows the number")
            Stepper(value: $count, in: 0...5) {
                Text("^[\(count) item](inflect: true) in your bag")
            }
            .accessibilityIdentifier("TXT-56-stepper")
            Caption("typesettingLanguage: line height made for Thai")
            Text("ยินดีต้อนรับสู่ร้านค้า").typesettingLanguage(.init(languageCode: .thai))
        }
    }
}
