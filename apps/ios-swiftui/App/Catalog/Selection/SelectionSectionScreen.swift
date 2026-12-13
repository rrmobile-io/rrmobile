import SwiftUI

/// Catalog section SEL: the controls that choose a value.
/// Rows SEL-01 to SEL-04 are shared with Android; SEL-51 to SEL-54 exist in SwiftUI only.
struct SelectionSectionScreen: View {
    var body: some View {
        SectionPage(title: "Selection controls", code: "SEL") {
            Checkboxes()
            InlinePicker()
            Toggles()
            Sliders()
            PickerStyles()
            Steppers()
            ColorPickers()
            ToggleForManyItems()
        }
    }
}

// MARK: - SEL-01

private struct Checkboxes: View {
    @State private var terms = true
    @State private var news = false

    var body: some View {
        Element(
            id: "SEL-01",
            title: "A custom ToggleStyle",
            note: "SwiftUI has no checkbox on iOS. This one is a ToggleStyle the app draws: a box, a tick, and the toggle's label."
        ) {
            Toggle("I agree to the terms", isOn: $terms)
                .accessibilityIdentifier("SEL-01-checked")
            Toggle("Send me the newsletter", isOn: $news)
                .accessibilityIdentifier("SEL-01-unchecked")
            Toggle("Disabled, checked", isOn: .constant(true))
                .disabled(true)
                .opacity(0.4)
            Toggle("Disabled, unchecked", isOn: .constant(false))
                .disabled(true)
                .opacity(0.4)
            Caption("With no label: the name is for accessibility only")
            // labelsHidden does not reach the label of a custom style, so the label is empty.
            Toggle(isOn: $news) { EmptyView() }
                .accessibilityLabel("Remember me")
                .accessibilityIdentifier("SEL-01-no-label")
        }
        .toggleStyle(CheckboxToggleStyle())
    }
}

// MARK: - SEL-02

private struct InlinePicker: View {
    @State private var delivery = "Standard"

    var body: some View {
        Element(
            id: "SEL-02",
            title: "Picker, inline style",
            note: "The inline picker is the iOS radio group: its options are rows of a list, and one has the tick."
        ) {
            Embedded(height: 216) {
                List {
                    Picker("Delivery", selection: $delivery) {
                        ForEach(["Standard", "Express", "Pick up in store"], id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                }
                .accessibilityIdentifier("SEL-02-picker")
            }
            Readout("selected: \(delivery)")
        }
    }
}

// MARK: - SEL-03

private struct Toggles: View {
    @State private var on = true
    @State private var off = false
    @State private var tinted = true
    @State private var inForm = true

    var body: some View {
        Element(id: "SEL-03", title: "Toggle") {
            Toggle("On", isOn: $on)
                .accessibilityIdentifier("SEL-03-on")
            Toggle("Off", isOn: $off)
                .accessibilityIdentifier("SEL-03-off")
            Toggle("Disabled, on", isOn: .constant(true))
                .disabled(true)
            Toggle("Disabled, off", isOn: .constant(false))
                .disabled(true)
            Toggle("Tinted", isOn: $tinted)
                .tint(Theme.accent)
                .accessibilityIdentifier("SEL-03-tinted")
            Toggle(isOn: $on) {
                Label("With an icon and a second line", systemImage: "bell")
                Text("The second line is the toggle's description.")
            }
            Caption("With no label")
            Toggle("Hidden label", isOn: $off)
                .labelsHidden()
            Caption("In a Form row")
            Embedded(height: 124) {
                Form {
                    Toggle("Order updates", isOn: $inForm)
                    Toggle("Offers by email", isOn: $off)
                }
            }
        }
    }
}

// MARK: - SEL-04

private struct Sliders: View {
    @State private var continuous = 0.35
    @State private var stepped = 40.0
    @State private var volume = 0.6
    @State private var tinted = 0.5
    @State private var editing = false

    var body: some View {
        Element(id: "SEL-04", title: "Slider") {
            Caption("Continuous")
            Slider(value: $continuous) {
                Text("Opacity")
            } onEditingChanged: {
                editing = $0
            }
            .accessibilityIdentifier("SEL-04-continuous")
            Readout("value: \(continuous.formatted(.number.precision(.fractionLength(2))))\(editing ? ", dragging" : "")")
            Caption("In steps of 10")
            Slider(value: $stepped, in: 0...100, step: 10) {
                Text("Discount")
            }
            .accessibilityIdentifier("SEL-04-stepped")
            Readout("value: \(Int(stepped))")
            Caption("With a label at each end")
            Slider(value: $volume) {
                Text("Volume")
            } minimumValueLabel: {
                Image(systemName: "speaker")
            } maximumValueLabel: {
                Image(systemName: "speaker.wave.3")
            }
            Caption("Tinted")
            Slider(value: $tinted)
                .tint(Theme.accent)
            Caption("Disabled")
            Slider(value: .constant(0.5))
                .disabled(true)
            Caption("With tick marks")
            if #available(iOS 26, *) {
                TickedSlider()
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

@available(iOS 26, *)
private struct TickedSlider: View {
    @State private var size = 40.0

    var body: some View {
        Slider(value: $size, in: 36...44) {
            Text("Shoe size")
        } ticks: {
            SliderTick(36.0)
            SliderTick(38.0)
            SliderTick(40.0)
            SliderTick(42.0)
            SliderTick(44.0)
        }
        .accessibilityIdentifier("SEL-04-ticks")
        Readout("value: \(size.formatted(.number.precision(.fractionLength(1))))")
    }
}

// MARK: - SEL-51

private struct PickerStyles: View {
    private enum Category: String, CaseIterable, Identifiable {
        case shirts = "Shirts", knitwear = "Knitwear", trousers = "Trousers", skirts = "Skirts", sneakers = "Sneakers", boots = "Boots"

        var id: String { rawValue }
    }

    @State private var menu = "M"
    @State private var wheel = "M"
    @State private var link = "M"
    @State private var tag = "orange"
    @State private var category = Category.shirts

    private let sizes = ["XS", "S", "M", "L", "XL"]
    private let tags: [(String, Color)] = [("red", .red), ("orange", .orange), ("green", .green), ("blue", .blue), ("purple", .purple)]

    var body: some View {
        Element(id: "SEL-51", title: "Picker") {
            Caption("menu: the options open in a popup")
            Picker("Size", selection: $menu) {
                sizeOptions
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("SEL-51-menu")
            Readout("selected: \(menu)")
            Caption("wheel")
            Picker("Size", selection: $wheel) {
                sizeOptions
            }
            .pickerStyle(.wheel)
            .frame(height: 120)
            .accessibilityIdentifier("SEL-51-wheel")
            Readout("selected: \(wheel)")
            Caption("navigationLink: the options are a screen of their own")
            Embedded(height: 68) {
                List {
                    Picker("Size", selection: $link) {
                        sizeOptions
                    }
                    .pickerStyle(.navigationLink)
                    .accessibilityIdentifier("SEL-51-link")
                }
            }
            Caption("palette, inside a menu")
            Menu {
                Picker("Tag", selection: $tag) {
                    ForEach(tags, id: \.0) { name, color in
                        Image(systemName: "circle.fill")
                            .tint(color)
                            .tag(name)
                    }
                }
                .pickerStyle(.palette)
            } label: {
                Label("Colour tag", systemImage: "tag")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("SEL-51-palette")
            Readout("selected: \(tag)")
            Caption("With sections")
            Picker("Category", selection: $category) {
                Section("Tops") {
                    Text(Category.shirts.rawValue).tag(Category.shirts)
                    Text(Category.knitwear.rawValue).tag(Category.knitwear)
                }
                Section("Bottoms") {
                    Text(Category.trousers.rawValue).tag(Category.trousers)
                    Text(Category.skirts.rawValue).tag(Category.skirts)
                }
                Section("Shoes") {
                    Text(Category.sneakers.rawValue).tag(Category.sneakers)
                    Text(Category.boots.rawValue).tag(Category.boots)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("SEL-51-sections")
            Readout("selected: \(category.rawValue)")
        }
    }

    private var sizeOptions: some View {
        ForEach(sizes, id: \.self) { size in
            Text(size).tag(size)
        }
    }
}

// MARK: - SEL-52

private struct Steppers: View {
    @State private var quantity = 1
    @State private var ranged = 4
    @State private var sizeIndex = 2

    private let sizes = ["XS", "S", "M", "L", "XL"]

    var body: some View {
        Element(id: "SEL-52", title: "Stepper") {
            Caption("With a value")
            Stepper("Quantity: \(quantity)", value: $quantity)
                .accessibilityIdentifier("SEL-52-value")
            Caption("With a range of 0 to 10 and a step of 2")
            Stepper("Pairs: \(ranged)", value: $ranged, in: 0...10, step: 2)
                .accessibilityIdentifier("SEL-52-range")
            Caption("With its own increment and decrement")
            Stepper("Size: \(sizes[sizeIndex])") {
                sizeIndex = min(sizeIndex + 1, sizes.count - 1)
            } onDecrement: {
                sizeIndex = max(sizeIndex - 1, 0)
            }
            .accessibilityIdentifier("SEL-52-custom")
            Caption("Disabled")
            Stepper("Quantity: 1", value: .constant(1))
                .disabled(true)
        }
    }
}

// MARK: - SEL-53

private struct ColorPickers: View {
    @State private var opaque = Color(red: 1, green: 0.29, blue: 0.12)
    @State private var clear = Color(red: 0.1, green: 0.4, blue: 0.9).opacity(0.6)

    var body: some View {
        Element(
            id: "SEL-53",
            title: "ColorPicker",
            note: "The well is the app's. The panel it opens is the system's."
        ) {
            ColorPicker("With opacity", selection: $clear, supportsOpacity: true)
                .accessibilityIdentifier("SEL-53-opacity")
            ColorPicker("Without opacity", selection: $opaque, supportsOpacity: false)
                .accessibilityIdentifier("SEL-53-opaque")
            Caption("The two colors chosen")
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .fill(clear)
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .fill(opaque)
            }
            .frame(height: 44)
        }
    }
}

// MARK: - SEL-54

private struct ToggleForManyItems: View {
    private struct Alert: Identifiable {
        let id: String
        var isOn: Bool
    }

    @State private var alerts = [
        Alert(id: "Order updates", isOn: true),
        Alert(id: "New arrivals", isOn: false),
        Alert(id: "Price drops", isOn: true),
    ]

    private var state: String {
        let on = alerts.filter(\.isOn).count
        return on == 0 ? "off" : on == alerts.count ? "on" : "mixed"
    }

    var body: some View {
        Element(
            id: "SEL-54",
            title: "Toggle for many items",
            note: "One toggle stands for all three. When they do not agree it is mixed: the checkbox shows a dash. The system's switch has no drawing for mixed, so it looks on."
        ) {
            Caption("Toggle(sources:isOn:) as a checkbox")
            Toggle("All notifications", sources: $alerts, isOn: \.isOn)
                .toggleStyle(CheckboxToggleStyle())
                .accessibilityIdentifier("SEL-54-all-checkbox")
            Caption("The same toggle as the system's switch")
            Toggle("All notifications", sources: $alerts, isOn: \.isOn)
                .accessibilityIdentifier("SEL-54-all-switch")
            Readout("state: \(state)")
            Caption("The three it stands for")
            ForEach($alerts) { $alert in
                Toggle(alert.id, isOn: $alert.isOn)
                    .accessibilityIdentifier("SEL-54-\(alert.id)")
            }
        }
    }
}
