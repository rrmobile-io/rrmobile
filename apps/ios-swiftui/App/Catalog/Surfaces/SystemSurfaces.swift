import SwiftUI

// Rows SRF-51 to SRF-55 of the Surfaces section: the containers only SwiftUI has.

// MARK: - SRF-51

struct FormsAndSections: View {
    @State private var name = "Robin Ashby"
    @State private var updates = true
    @State private var size = "M"

    var body: some View {
        Element(id: "SRF-51", title: "Form and Section") {
            Caption("formStyle(.grouped): sections with a header and a footer")
            Embedded(height: 330) {
                form.formStyle(.grouped)
                    .accessibilityIdentifier("SRF-51-grouped")
            }
            Caption("formStyle(.columns): labels in one column, values in the next")
            // The columns style is a grid with a width of its own, which no proposal changes.
            // It scrolls sideways when it is wider than the column, as it is at large text sizes.
            ScrollView(.horizontal) {
                Form {
                    TextField("Name", text: $name)
                    Picker("Size", selection: $size) {
                        ForEach(["S", "M", "L"], id: \.self) { size in
                            Text(size).tag(size)
                        }
                    }
                    Toggle("Order updates", isOn: $updates)
                }
                .formStyle(.columns)
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .accessibilityIdentifier("SRF-51-columns")
            Caption("headerProminence(.increased)")
            Embedded(height: 150) {
                Form {
                    Section("A prominent header") {
                        LabeledContent("Language", value: "English")
                    }
                    .headerProminence(.increased)
                }
            }
        }
    }

    private var form: some View {
        Form {
            Section {
                TextField("Name", text: $name)
                Picker("Size", selection: $size) {
                    ForEach(["S", "M", "L"], id: \.self) { size in
                        Text(size).tag(size)
                    }
                }
            } header: {
                Text("Profile")
            } footer: {
                Text("Your size is used to sort the shop.")
            }
            Section("Notifications") {
                Toggle("Order updates", isOn: $updates)
            }
        }
    }
}

// MARK: - SRF-52

struct DisclosureGroups: View {
    private struct Node: Identifiable {
        let name: String
        var children: [Node]?

        var id: String { name }
    }

    @State private var open = true
    @State private var closed = false
    @State private var outer = true
    @State private var inner = false

    private let tree = [
        Node(name: "Women", children: [
            Node(name: "Dresses", children: [Node(name: "Midi"), Node(name: "Maxi")]),
            Node(name: "Knitwear"),
        ]),
        Node(name: "Men", children: [Node(name: "Shirts"), Node(name: "Trousers")]),
        Node(name: "Sale"),
    ]

    var body: some View {
        Element(id: "SRF-52", title: "DisclosureGroup and OutlineGroup") {
            Caption("Open")
            DisclosureGroup("Details and care", isExpanded: $open) {
                Text("100% linen. Wash cold, dry flat.")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            }
            .accessibilityIdentifier("SRF-52-open")
            Caption("Closed")
            DisclosureGroup("Delivery and returns", isExpanded: $closed) {
                Text("Free delivery over $100. Returns within 30 days.")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            }
            .accessibilityIdentifier("SRF-52-closed")
            Caption("One inside another")
            DisclosureGroup("Size guide", isExpanded: $outer) {
                DisclosureGroup("Tops", isExpanded: $inner) {
                    Text("S 36, M 38, L 40")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                }
                .padding(.leading, 16)
            }
            .accessibilityIdentifier("SRF-52-nested")
            Caption("OutlineGroup: a tree, one disclosure group for each branch")
            VStack(alignment: .leading, spacing: 8) {
                OutlineGroup(tree, children: \.children) { node in
                    Label(node.name, systemImage: node.children == nil ? "tag" : "folder")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityIdentifier("SRF-52-outline")
        }
    }
}

// MARK: - SRF-53

struct EmptyStates: View {
    @State private var taps = 0

    var body: some View {
        Element(id: "SRF-53", title: "ContentUnavailableView") {
            Caption("A label, a description and actions")
            ContentUnavailableView {
                Label("No orders yet", systemImage: "shippingbox")
            } description: {
                Text("When you place an order, it shows up here.")
            } actions: {
                Button("Start shopping") {
                    taps += 1
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("SRF-53-action")
                Button("Find a store") {
                    taps += 1
                }
            }
            .emptyStateFrame()
            Readout("taps: \(taps)")
            Caption("A title and a symbol only")
            ContentUnavailableView("Nothing saved", systemImage: "heart")
                .emptyStateFrame()
            Caption("The search variant")
            ContentUnavailableView.search
                .emptyStateFrame()
            Caption("The search variant with the words searched for")
            ContentUnavailableView.search(text: "velvet")
                .emptyStateFrame()
        }
    }
}

extension View {
    fileprivate func emptyStateFrame() -> some View {
        frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}

// MARK: - SRF-54

/// A made-up picture for the materials to blur: stripes, circles and a line of large text.
private struct PictureBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.orange, .pink, .purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 18) {
                ForEach(0..<9, id: \.self) { _ in
                    Rectangle()
                        .fill(.white.opacity(0.35))
                        .frame(width: 10)
                }
            }
            .rotationEffect(.degrees(24))
            .scaleEffect(1.6)
            Circle()
                .fill(.yellow)
                .frame(width: 90)
                .offset(x: -90, y: -30)
            Circle()
                .fill(.black)
                .frame(width: 60)
                .offset(x: 100, y: 40)
            Text("SALE")
                .font(.system(size: 64, weight: .black))
                .foregroundStyle(.white)
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

struct Materials: View {
    private let materials: [(String, Material)] = [
        ("ultraThinMaterial", .ultraThinMaterial), ("thinMaterial", .thinMaterial),
        ("regularMaterial", .regularMaterial), ("thickMaterial", .thickMaterial),
        ("ultraThickMaterial", .ultraThickMaterial), ("bar", .bar),
    ]

    var body: some View {
        Element(
            id: "SRF-54",
            title: "Materials",
            note: "A material blurs whatever is behind it. The picture behind these is drawn by the app."
        ) {
            VStack(spacing: 6) {
                ForEach(materials, id: \.0) { name, material in
                    Text(name)
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(material, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                }
            }
            .padding(12)
            .background { PictureBackdrop() }
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .accessibilityIdentifier("SRF-54-materials")
            Caption("Hierarchical foreground styles on a material")
            HStack(spacing: 16) {
                Text("primary").foregroundStyle(.primary)
                Text("secondary").foregroundStyle(.secondary)
                Text("tertiary").foregroundStyle(.tertiary)
                Text("quaternary").foregroundStyle(.quaternary)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(.regularMaterial)
            .padding(12)
            .background { PictureBackdrop() }
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
        }
    }
}

// MARK: - SRF-55

struct LiquidGlass: View {
    var body: some View {
        Element(
            id: "SRF-55",
            title: "Liquid Glass",
            note: "Glass bends and tints what is behind it, and reacts to a touch when it is interactive."
        ) {
            if #available(iOS 26, *) {
                GlassSamples()
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

@available(iOS 26, *)
private struct GlassSamples: View {
    @Namespace private var namespace
    @State private var split = false

    var body: some View {
        Caption("glassEffect: regular, in a rounded rectangle, clear, tinted, interactive")
        VStack(spacing: 10) {
            Text("Regular")
                .glassLabel()
                .glassEffect()
            Text("In a rounded rectangle")
                .glassLabel()
                .glassEffect(.regular, in: .rect(cornerRadius: 12))
            Text("Clear")
                .glassLabel()
                .glassEffect(.clear)
            Text("Tinted")
                .glassLabel()
                .glassEffect(.regular.tint(Theme.accent))
            Text("Interactive: press it")
                .glassLabel()
                .glassEffect(.regular.interactive())
                .accessibilityIdentifier("SRF-55-interactive")
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background { PictureBackdrop() }
        .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
        .accessibilityIdentifier("SRF-55-glass")

        Caption("GlassEffectContainer and glassEffectID: one shape splits into three and merges again")
        GlassEffectContainer(spacing: 24) {
            HStack(spacing: 24) {
                Image(systemName: "pencil")
                    .glassIcon()
                    .glassEffect()
                    .glassEffectID("pencil", in: namespace)
                if split {
                    Image(systemName: "eraser")
                        .glassIcon()
                        .glassEffect()
                        .glassEffectID("eraser", in: namespace)
                    Image(systemName: "scissors")
                        .glassIcon()
                        .glassEffect()
                        .glassEffectID("scissors", in: namespace)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 110)
        .background { PictureBackdrop() }
        .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
        Button(split ? "Merge" : "Split") {
            withAnimation(.bouncy) {
                split.toggle()
            }
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("SRF-55-morph")
    }
}

extension View {
    fileprivate func glassLabel() -> some View {
        font(.subheadline.weight(.semibold))
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
    }

    fileprivate func glassIcon() -> some View {
        font(.title2)
            .frame(width: 56, height: 56)
    }
}
