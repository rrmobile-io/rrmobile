import Kingfisher
import SwiftUI

// The screens that rows of section SCR open: lists that need the whole screen, a navigation
// bar above them, or more rows than a box in the section's column can show.

// MARK: - The 1,000 mixed rows

/// One of 1,000 rows. The kind changes with the number, so a reused row is rarely given the
/// same kind of content twice in a row.
private struct MixedRow: View {
    let number: Int

    var body: some View {
        Group {
            switch number % 4 {
            case 1:
                Text("Row \(number): one line of text")
            case 2:
                VStack(alignment: .leading, spacing: 2) {
                    Text("Row \(number): two lines")
                    Text("The second line is smaller and quieter")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            case 3:
                LabeledContent("Row \(number): a value", value: "$\(number * 3).00")
            default:
                HStack(spacing: 12) {
                    KFImage(DemoImages.product((number / 4) % 24 + 1))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                        .recordingImageURL(DemoImages.product((number / 4) % 24 + 1))
                        .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.extraSmall))
                    Text("Row \(number): a photo")
                }
            }
        }
        .accessibilityIdentifier("row-\(number)")
    }
}

private func sectionTitle(_ section: Int) -> String {
    "Rows \(section * 50 + 1) to \(section * 50 + 50)"
}

// MARK: - SCR-01-list

struct ThousandRowListDemo: View {
    var body: some View {
        DemoPage(title: "1,000 rows in a List", id: "SCR-01-list") {
            List {
                ForEach(0..<20, id: \.self) { section in
                    Section {
                        ForEach(1...50, id: \.self) { row in
                            MixedRow(number: section * 50 + row)
                        }
                    } header: {
                        // A pinned header has no background of its own: rows would show through it.
                        Text(sectionTitle(section))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.bar)
                            .listRowInsets(EdgeInsets())
                    }
                }
            }
            // The plain style keeps the header of the section on screen.
            .listStyle(.plain)
        }
    }
}

// MARK: - SCR-01-lazy

struct ThousandRowLazyStackDemo: View {
    @State private var alive = 0

    var body: some View {
        DemoPage(title: "1,000 rows in a LazyVStack", id: "SCR-01-lazy") {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(0..<20, id: \.self) { section in
                        Section {
                            ForEach(1...50, id: \.self) { row in
                                MixedRow(number: section * 50 + row)
                                    .foregroundStyle(Theme.onSurface)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 6)
                                    .onAppear { alive += 1 }
                                    .onDisappear { alive -= 1 }
                                Divider()
                            }
                        } header: {
                            Text(sectionTitle(section))
                                .appFont(.labelLarge)
                                .foregroundStyle(Theme.onSurface)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                                .background(.bar)
                        }
                    }
                }
            }
            .background(Theme.background)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Text("rows that exist now: \(alive) of 1,000")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(Theme.onSurface)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.bar)
                    .accessibilityIdentifier("SCR-01-lazy-count")
            }
        }
    }
}

// MARK: - SCR-07-title

struct LargeTitleDemo: View {
    var body: some View {
        DemoPage(title: "Orders", id: "SCR-07-title", displayMode: .large) {
            List {
                Section {
                    Text("Scroll up: the large title shrinks into the bar while the list moves under it.")
                        .foregroundStyle(.secondary)
                }
                Section {
                    ForEach(1...40, id: \.self) { number in
                        LabeledContent("Order RR-\(String(10500 - number * 7))", value: "$\(40 + number * 3).00")
                    }
                }
            }
        }
    }
}

// MARK: - SCR-10-refresh

struct RefreshDemo: View {
    @State private var orders = ["Order RR-10482", "Order RR-10377", "Order RR-10251"]
    @State private var refreshes = 0

    var body: some View {
        DemoPage(title: "Pull to refresh", id: "SCR-10-refresh") {
            List {
                Section {
                    LabeledContent("Refreshed", value: refreshes == 1 ? "once" : "\(refreshes) times")
                        .accessibilityIdentifier("SCR-10-count")
                } footer: {
                    Text("Pull the list down. The indicator turns for a second and a half, then a new order comes in at the top.")
                }
                Section("Orders") {
                    ForEach(orders, id: \.self) { order in
                        Text(order)
                    }
                }
            }
            .refreshable {
                try? await Task.sleep(for: .milliseconds(1500))
                refreshes += 1
                orders.insert("Order RR-\(10482 + refreshes * 11)", at: 0)
            }
        }
    }
}

// MARK: - SCR-51-styles

struct ListStylesDemo: View {
    private enum Style: String, CaseIterable {
        case plain = "Plain", inset = "Inset", grouped = "Grouped", insetGrouped = "Inset grouped", sidebar = "Sidebar"
    }

    @State private var style = Style.insetGrouped
    @State private var separators = true
    @State private var spacing = false
    @State private var backgrounds = false

    var body: some View {
        DemoPage(title: "List styles", id: "SCR-51-styles") {
            styled(
                List {
                    Section {
                        Picker("listStyle", selection: $style) {
                            ForEach(Style.allCases, id: \.self) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        .accessibilityIdentifier("SCR-51-style")
                        Toggle("Row separators", isOn: $separators)
                            .accessibilityIdentifier("SCR-51-separators")
                        Toggle("listRowSpacing of 12", isOn: $spacing)
                            .accessibilityIdentifier("SCR-51-spacing")
                        Toggle("A background on the rows below", isOn: $backgrounds)
                            .accessibilityIdentifier("SCR-51-backgrounds")
                    }
                    Section {
                        rows(["Wool coat", "Rain jacket", "Quilted vest"])
                    } header: {
                        Text("Outerwear")
                    } footer: {
                        Text("A footer under the first section.")
                    }
                    Section("Shirts") {
                        rows(["Linen shirt", "Oxford shirt", "Flannel shirt", "Polo shirt"])
                    }
                }
                .listRowSpacing(spacing ? 12 : nil)
            )
        }
    }

    private func rows(_ names: [String]) -> some View {
        ForEach(names, id: \.self) { name in
            Label(name, systemImage: "tag")
                // Automatic, not visible: "visible" also draws a line above the first row and
                // below the last one, outside the rounded group.
                .listRowSeparator(separators ? .automatic : .hidden)
                .listRowSeparatorTint(Theme.accent)
                .listRowBackground(backgrounds ? Theme.accentContainer : nil)
        }
    }

    @ViewBuilder
    private func styled(_ list: some View) -> some View {
        switch style {
        case .plain: list.listStyle(.plain)
        case .inset: list.listStyle(.inset)
        case .grouped: list.listStyle(.grouped)
        case .insetGrouped: list.listStyle(.insetGrouped)
        case .sidebar: list.listStyle(.sidebar)
        }
    }
}

// MARK: - SCR-53-index

/// A list with one section for each letter, and the letters along the trailing edge.
@available(iOS 26, *)
struct SectionIndexDemo: View {
    private static let words = [
        "Anorak", "Apron", "Ascot", "Beanie", "Belt", "Blazer", "Blouse", "Boots", "Cap", "Cape", "Cardigan",
        "Chinos", "Coat", "Dress", "Duffle coat", "Dungarees", "Espadrilles", "Fedora", "Fleece", "Gilet",
        "Gloves", "Gown", "Hat", "Hoodie", "Jacket", "Jeans", "Jumper", "Kaftan", "Kilt", "Kimono", "Leggings",
        "Loafers", "Mittens", "Moccasins", "Nightgown", "Overalls", "Overcoat", "Parka", "Polo shirt", "Poncho",
        "Pyjamas", "Raincoat", "Robe", "Sandals", "Sari", "Scarf", "Shirt", "Shorts", "Skirt", "Slippers",
        "Sneakers", "Socks", "Suit", "Sweater", "Tie", "Trousers", "Tunic", "Turtleneck", "Umbrella", "Vest",
        "Waistcoat", "Wellies", "Windbreaker",
    ]

    private let sections = Dictionary(grouping: SectionIndexDemo.words) { String($0.prefix(1)) }
        .sorted { $0.key < $1.key }

    var body: some View {
        DemoPage(title: "Section index", id: "SCR-53-index") {
            List {
                ForEach(sections, id: \.key) { letter, words in
                    Section(letter) {
                        ForEach(words, id: \.self) { word in
                            Text(word)
                        }
                    }
                    .sectionIndexLabel(letter)
                }
            }
            .listSectionIndexVisibility(.visible)
        }
    }
}

// MARK: - SCR-54-edge

/// A list under a bar, with the style of the effect the system draws where they meet.
@available(iOS 26, *)
struct ScrollEdgeEffectDemo: View {
    private enum Style: String, CaseIterable {
        case automatic = "Automatic", soft = "Soft", hard = "Hard"

        var value: ScrollEdgeEffectStyle {
            switch self {
            case .automatic: .automatic
            case .soft: .soft
            case .hard: .hard
            }
        }
    }

    @State private var style = Style.automatic

    var body: some View {
        DemoPage(title: "Scroll edge effect", id: "SCR-54-edge") {
            List(1...60, id: \.self) { number in
                Label("Row \(number)", systemImage: number.isMultiple(of: 2) ? "shippingbox.fill" : "tag.fill")
            }
            .scrollEdgeEffectStyle(style.value, for: .all)
            .safeAreaBar(edge: .top) {
                Picker("Style", selection: $style) {
                    ForEach(Style.allCases, id: \.self) { style in
                        Text(style.rawValue).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .accessibilityIdentifier("SCR-54-edge-style")
            }
        }
    }
}
