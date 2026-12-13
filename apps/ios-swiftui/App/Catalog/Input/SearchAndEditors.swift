import SwiftUI

// Rows INP-12, INP-13 and INP-51 to INP-53 of the Text input section, and the screens
// the two search rows open.

// MARK: - INP-12

struct SearchFields: View {
    var body: some View {
        Element(
            id: "INP-12",
            title: "searchable",
            note: "A search field belongs to a navigation bar, so each case opens a screen of its own."
        ) {
            DemoLink("Always shown, with a prompt", id: "INP-12-always")
            DemoLink("Hidden while the list scrolls", id: "INP-12-scroll")
        }
    }
}

// MARK: - INP-13

struct SearchWithSuggestions: View {
    @State private var tabsShown = false

    var body: some View {
        Element(id: "INP-13", title: "Search with suggestions") {
            DemoLink("Suggestions and scopes", id: "INP-13-suggestions")
            DemoLink("Search tokens", id: "INP-13-tokens")
            DemoLink("A search a button opens", id: "INP-13-presented")
            Caption("The search tab of a tab view")
            if #available(iOS 18, *) {
                Button("Open the tab view") {
                    tabsShown = true
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("INP-13-tabs")
                .fullScreenCover(isPresented: $tabsShown) {
                    SearchTabDemo()
                        .catalogTint()
                        .appEnvironment()
                }
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

// MARK: - The search screens

/// What the search screens look through: fabrics, with the family each belongs to.
private struct Fabric: Identifiable, Hashable {
    enum Family: String, CaseIterable, Identifiable {
        case plant = "Plant", animal = "Animal", manMade = "Man-made"

        var id: String { rawValue }
    }

    let name: String
    let family: Family

    var id: String { name }

    static let all: [Fabric] = [
        Fabric(name: "Linen", family: .plant), Fabric(name: "Cotton poplin", family: .plant),
        Fabric(name: "Cotton twill", family: .plant), Fabric(name: "Denim", family: .plant),
        Fabric(name: "Corduroy", family: .plant), Fabric(name: "Hemp", family: .plant),
        Fabric(name: "Merino wool", family: .animal), Fabric(name: "Lambswool", family: .animal),
        Fabric(name: "Cashmere", family: .animal), Fabric(name: "Mohair", family: .animal),
        Fabric(name: "Silk twill", family: .animal), Fabric(name: "Leather", family: .animal),
        Fabric(name: "Suede", family: .animal), Fabric(name: "Viscose", family: .manMade),
        Fabric(name: "Lyocell", family: .manMade), Fabric(name: "Nylon ripstop", family: .manMade),
        Fabric(name: "Polyester fleece", family: .manMade), Fabric(name: "Elastane", family: .manMade),
    ]

    static func matching(_ query: String, in families: Set<Family> = Set(Family.allCases)) -> [Fabric] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return all.filter { fabric in
            families.contains(fabric.family) && (query.isEmpty || fabric.name.localizedCaseInsensitiveContains(query))
        }
    }
}

private struct FabricList: View {
    let fabrics: [Fabric]

    var body: some View {
        if fabrics.isEmpty {
            ContentUnavailableView.search
        } else {
            ForEach(fabrics) { fabric in
                LabeledContent(fabric.name, value: fabric.family.rawValue)
            }
        }
    }
}

struct SearchAlwaysShownDemo: View {
    @State private var text = ""

    var body: some View {
        DemoPage(title: "Always shown", id: "INP-12-always") {
            List {
                FabricList(fabrics: Fabric.matching(text))
            }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search fabrics")
        }
    }
}

struct SearchHiddenWhileScrollingDemo: View {
    @State private var text = ""

    var body: some View {
        DemoPage(title: "Hidden while scrolling", id: "INP-12-scroll") {
            List {
                Section {
                    FabricList(fabrics: Fabric.matching(text))
                } footer: {
                    Text("Scroll the list up: the search field slides under the navigation bar.")
                }
            }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .automatic))
        }
    }
}

struct SearchSuggestionsDemo: View {
    private enum Scope: String, CaseIterable {
        case all = "All", plant = "Plant", animal = "Animal", manMade = "Man-made"

        var families: Set<Fabric.Family> {
            switch self {
            case .all: Set(Fabric.Family.allCases)
            case .plant: [.plant]
            case .animal: [.animal]
            case .manMade: [.manMade]
            }
        }
    }

    @State private var text = ""
    @State private var scope = Scope.all

    var body: some View {
        DemoPage(title: "Suggestions and scopes", id: "INP-13-suggestions") {
            List {
                FabricList(fabrics: Fabric.matching(text, in: scope.families))
            }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search fabrics")
            .searchSuggestions {
                if text.isEmpty {
                    Section("Try") {
                        Text("Cotton").searchCompletion("Cotton")
                        Text("Wool").searchCompletion("wool")
                        Text("Twill").searchCompletion("twill")
                    }
                } else {
                    ForEach(Fabric.matching(text, in: scope.families).prefix(4)) { fabric in
                        Label(fabric.name, systemImage: "magnifyingglass")
                            .searchCompletion(fabric.name)
                    }
                }
            }
            .searchScopes($scope) {
                ForEach(Scope.allCases, id: \.self) { scope in
                    Text(scope.rawValue).tag(scope)
                }
            }
        }
    }
}

struct SearchTokensDemo: View {
    @State private var text = ""
    @State private var tokens: [Fabric.Family] = [.plant]

    var body: some View {
        DemoPage(title: "Search tokens", id: "INP-13-tokens") {
            List {
                Section {
                    ForEach(Fabric.Family.allCases) { family in
                        Button {
                            if tokens.contains(family) {
                                tokens.removeAll { $0 == family }
                            } else {
                                tokens.append(family)
                            }
                        } label: {
                            Label(family.rawValue, systemImage: tokens.contains(family) ? "checkmark.circle.fill" : "circle")
                        }
                        .accessibilityIdentifier("INP-13-token-\(family.rawValue)")
                    }
                } header: {
                    Text("Tokens in the field")
                } footer: {
                    Text("A token is a filter drawn inside the search field. Delete one with the keyboard, or tap its row here.")
                }
                Section("Fabrics") {
                    FabricList(fabrics: Fabric.matching(text, in: tokens.isEmpty ? Set(Fabric.Family.allCases) : Set(tokens)))
                }
            }
            .searchable(text: $text, tokens: $tokens, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Search fabrics")) { family in
                Text(family.rawValue)
            }
        }
    }
}

struct SearchPresentedDemo: View {
    @State private var text = ""
    @State private var presented = false

    var body: some View {
        DemoPage(title: "Opened by a button", id: "INP-13-presented") {
            List {
                Section {
                    Button(presented ? "Close the search" : "Open the search") {
                        presented.toggle()
                    }
                    .accessibilityIdentifier("INP-13-present")
                    LabeledContent("isPresented", value: presented ? "true" : "false")
                }
                Section("Fabrics") {
                    FabricList(fabrics: Fabric.matching(text))
                }
            }
            .searchable(text: $text, isPresented: $presented, prompt: "Search fabrics")
        }
    }
}

/// A tab view whose last tab is the search tab. From iOS 26 the system draws that tab apart
/// from the others and turns it into the search field when it is chosen.
@available(iOS 18, *)
private struct SearchTabDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        TabView {
            Tab("Fabrics", systemImage: "square.grid.2x2") {
                page("Fabrics") {
                    FabricList(fabrics: Fabric.all)
                }
            }
            Tab("Plant", systemImage: "leaf") {
                page("Plant") {
                    FabricList(fabrics: Fabric.matching("", in: [.plant]))
                }
            }
            Tab(role: .search) {
                page("Search") {
                    FabricList(fabrics: Fabric.matching(text))
                }
                .searchable(text: $text, prompt: "Search fabrics")
            }
        }
        .accessibilityIdentifier("INP-13-tabs-screen")
        .screenName("catalog/INP/INP-13-tabs")
    }

    private func page(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
        NavigationStack {
            List {
                rows()
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                    .accessibilityIdentifier("INP-13-tabs-close")
                }
            }
        }
    }
}

// MARK: - INP-51

struct TextEditors: View {
    @State private var plain = "Hand wash cold with like colours. Do not tumble dry. Dry flat in the shade and iron on the reverse while the cloth is still damp."
    @State private var finding = false

    var body: some View {
        Element(id: "INP-51", title: "TextEditor") {
            Caption("A plain string, with findNavigator")
            TextEditor(text: $plain)
                .findNavigator(isPresented: $finding)
                .editorFrame()
                .accessibilityIdentifier("INP-51-plain")
            Button(finding ? "Close the find bar" : "Find in the text") {
                finding.toggle()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("INP-51-find")
            Caption("Rich text: an AttributedString and its selection")
            if #available(iOS 26, *) {
                RichTextEditor()
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

@available(iOS 26, *)
private struct RichTextEditor: View {
    @State private var text = RichTextEditor.sample
    @State private var selection = AttributedTextSelection()

    private static var sample: AttributedString {
        var text = AttributedString("Care notes. ")
        text.font = .headline
        var body = AttributedString("Wash cold. ")
        body.font = .body
        var warning = AttributedString("Do not bleach.")
        warning.font = .body.italic()
        warning.foregroundColor = .red
        return text + body + warning
    }

    private var report: String {
        switch selection.indices(in: text) {
        case .insertionPoint:
            return "a cursor"
        case .ranges(let ranges):
            let count = ranges.ranges.reduce(0) { $0 + text.characters.distance(from: $1.lowerBound, to: $1.upperBound) }
            return "\(count) characters"
        }
    }

    var body: some View {
        TextEditor(text: $text, selection: $selection)
            .editorFrame()
            .accessibilityIdentifier("INP-51-rich")
        HStack {
            Button("Bold", systemImage: "bold") {
                text.transformAttributes(in: &selection) { $0.font = .body.bold() }
            }
            .accessibilityIdentifier("INP-51-bold")
            Button("Accent", systemImage: "paintbrush") {
                text.transformAttributes(in: &selection) { $0.foregroundColor = Theme.accent }
            }
            .accessibilityIdentifier("INP-51-accent")
        }
        .buttonStyle(.bordered)
        Readout("selection: \(report)")
    }
}

extension View {
    /// The box the catalog draws around a `TextEditor`, which has no frame of its own.
    fileprivate func editorFrame() -> some View {
        frame(height: 120)
            .scrollContentBackground(.hidden)
            .padding(8)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(Theme.outlineVariant)
            }
    }
}

// MARK: - INP-52

struct KeyboardToolbar: View {
    @State private var amount = ""
    @FocusState private var focused: Bool

    var body: some View {
        Element(
            id: "INP-52",
            title: "The keyboard's toolbar",
            note: "The buttons are the app's, drawn in the keyboard's window. The page also has scrollDismissesKeyboard: drag the page down to put the keyboard away."
        ) {
            TextField("Amount", text: $amount, prompt: Text(verbatim: "0.00"))
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)
                .focused($focused)
                .accessibilityIdentifier("INP-52-field")
                .toolbar {
                    // A keyboard toolbar shows for every field of the screen, so the
                    // buttons are there only while this field has the focus.
                    if focused {
                        ToolbarItemGroup(placement: .keyboard) {
                            Button("Clear") {
                                amount = ""
                            }
                            .accessibilityIdentifier("INP-52-clear")
                            Spacer()
                            Button("Done") {
                                focused = false
                            }
                            .accessibilityIdentifier("INP-52-done")
                        }
                    }
                }
        }
    }
}

// MARK: - INP-53

struct SystemTextServices: View {
    @State private var pasted = "nothing yet"

    var body: some View {
        Element(
            id: "INP-53",
            title: "System text services",
            note: "SwiftUI's textInputSuggestions is for the Mac only and is not shown."
        ) {
            Caption("PasteButton: the system draws it and reads the clipboard with no question")
            PasteButton(payloadType: String.self) { strings in
                pasted = strings.first.map { String($0.prefix(40)) } ?? "nothing"
            }
            .accessibilityIdentifier("INP-53-paste")
            Readout("pasted: \(pasted)")
            Caption("writingToolsBehavior")
            if #available(iOS 18, *) {
                WritingToolsFields()
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

@available(iOS 18, *)
private struct WritingToolsFields: View {
    @State private var complete = "Select this text: Writing Tools are offered in full."
    @State private var limited = "Select this text: Writing Tools stay in a panel."
    @State private var disabled = "Select this text: Writing Tools are not offered."

    var body: some View {
        Group {
            TextField("complete", text: $complete, axis: .vertical)
                .writingToolsBehavior(.complete)
            TextField("limited", text: $limited, axis: .vertical)
                .writingToolsBehavior(.limited)
            TextField("disabled", text: $disabled, axis: .vertical)
                .writingToolsBehavior(.disabled)
        }
        .textFieldStyle(.roundedBorder)
    }
}
